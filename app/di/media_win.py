"""Musik unter Windows über die System Media Transport Controls (GSMTC).

Funktioniert mit allem, was im Windows-Medien-Overlay erscheint: Spotify, Browser
(YouTube, Spotify Web …), Apple Music, VLC, Windows Media Player usw.
Paket: winrt-Windows.Media.Control (pywinrt).
"""
import asyncio
import datetime
import hashlib
import os
import queue
import threading
import time

from PySide6.QtCore import QObject, Property, QStandardPaths, QUrl, Signal, Slot

from .accent import accent_from_image, palette_from_image

PLAYING, PAUSED = 4, 5


def _seconds(td):
    try:
        return td.total_seconds()
    except Exception:
        try:
            return float(td) / 1e7
        except Exception:
            return 0.0


class _Worker(threading.Thread):
    def __init__(self, on_state, cache_dir):
        super().__init__(daemon=True)
        self.on_state = on_state
        self.cache_dir = cache_dir
        self.cmds = queue.Queue()
        self.last_key = None
        self.art_path = ""
        self.mgr = None

    def run(self):
        try:
            asyncio.run(self.main())
        except Exception as e:
            print("[media] GSMTC nicht verfügbar:", e)
            self.on_state({"available": False, "status": "Stopped"})

    async def main(self):
        from winrt.windows.media.control import GlobalSystemMediaTransportControlsSessionManager as Manager
        self.mgr = await Manager.request_async()
        while True:
            try:
                await self.handle_commands()
                await self.poll()
            except Exception as e:
                print("[media]", e)
            await asyncio.sleep(0.5)

    async def handle_commands(self):
        while True:
            try:
                cmd, arg = self.cmds.get_nowait()
            except queue.Empty:
                return
            s = self.mgr.get_current_session() if self.mgr else None
            if s is None:
                continue
            if cmd == "PlayPause":
                await s.try_toggle_play_pause_async()
            elif cmd == "Next":
                await s.try_skip_next_async()
            elif cmd == "Previous":
                await s.try_skip_previous_async()
            elif cmd == "seek":
                tl = s.get_timeline_properties()
                end = _seconds(tl.end_time)
                if end > 0:
                    await s.try_change_playback_position_async(int(max(0.0, min(1.0, arg)) * end * 1e7))

    async def read_thumbnail(self, ref, key):
        if ref is None:
            return ""
        path = os.path.join(self.cache_dir, hashlib.sha1(key.encode("utf-8", "replace")).hexdigest() + ".img")
        if os.path.exists(path):
            return path
        from winrt.windows.storage.streams import DataReader
        stream = await ref.open_read_async()
        size = int(stream.size)
        if size <= 0:
            return ""
        reader = DataReader(stream)
        await reader.load_async(size)
        data = None
        try:
            buf = bytearray(size)
            reader.read_bytes(buf)
            data = bytes(buf)
        except Exception:
            data = bytes(memoryview(reader.read_buffer(size)))
        with open(path, "wb") as f:
            f.write(data)
        return path

    async def poll(self):
        s = self.mgr.get_current_session()
        if s is None:
            self.on_state({"available": False, "status": "Stopped"})
            return
        props = await s.try_get_media_properties_async()
        info = s.get_playback_info()
        tl = s.get_timeline_properties()
        status = int(info.playback_status)
        title = props.title or ""
        artist = props.artist or ""
        key = f"{s.source_app_user_model_id}|{title}|{artist}|{props.album_title or ''}"
        if key != self.last_key:
            self.last_key = key
            try:
                self.art_path = await self.read_thumbnail(props.thumbnail, key)
            except Exception as e:
                print("[media] Cover:", e)
                self.art_path = ""
        pos = _seconds(tl.position)
        length = _seconds(tl.end_time) - _seconds(tl.start_time)
        try:
            # Position seit dem letzten Update weiterrechnen
            updated = tl.last_updated_time
            if status == PLAYING and updated is not None:
                now = datetime.datetime.now(datetime.timezone.utc)
                pos += max(0.0, (now - updated).total_seconds())
        except Exception:
            pass
        app = s.source_app_user_model_id or ""
        player = app.split("!")[-1].split("\\")[-1].replace(".exe", "")
        if "spotify" in app.lower():
            player = "Spotify"
        self.on_state({
            "available": True,
            "status": "Playing" if status == PLAYING else ("Paused" if status == PAUSED else "Stopped"),
            "title": title or "Unbekannter Titel",
            "artist": artist,
            "album": props.album_title or "",
            "artPath": self.art_path,
            "length": max(0.0, length),
            "position": max(0.0, min(pos, length)) if length > 0 else pos,
            "positionTs": time.time() * 1000.0,
            "rate": 1.0,
            "canSeek": bool(info.controls.is_playback_position_enabled) if info.controls else False,
            "player": player,
            "appId": app,
            "trackId": "",
            "url": "",
        })


class Media(QObject):
    stateChanged = Signal()
    _incoming = Signal(object)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = {"available": False, "status": "Stopped"}
        self._art_src = None
        self._art_url = ""
        self._accent = ""
        self._palette = []
        cache = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.CacheLocation)
        cache_dir = os.path.join(cache or os.environ.get("TEMP", "."), "dynamic-island-art")
        os.makedirs(cache_dir, exist_ok=True)
        self._incoming.connect(self._on_state)
        self.worker = _Worker(lambda st: self._incoming.emit(st), cache_dir)
        self.worker.start()

    def shutdown(self):
        pass

    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    @Slot(object)
    def _on_state(self, st):
        st = dict(st)
        path = st.get("artPath", "") if st.get("available") else ""
        if path != self._art_src:
            self._art_src = path
            if path and os.path.exists(path):
                self._art_url = QUrl.fromLocalFile(path).toString()
                self._accent = accent_from_image(path)
                self._palette = palette_from_image(path)
            else:
                self._art_url = ""
                self._accent = ""
                self._palette = []
        st["art"] = self._art_url
        st["accent"] = self._accent
        st["palette"] = list(self._palette)
        self._state = st
        self.stateChanged.emit()

    @Slot()
    def playPause(self):
        self.worker.cmds.put(("PlayPause", 0.0))

    @Slot()
    def next(self):
        self.worker.cmds.put(("Next", 0.0))

    @Slot()
    def previous(self):
        self.worker.cmds.put(("Previous", 0.0))

    @Slot(float)
    def seek(self, fraction):
        self.worker.cmds.put(("seek", float(fraction)))
