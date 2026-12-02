"""Songtext für den Medien-Tab (LRCLIB, kein API-Key).

Spotify selbst liefert keine Lyrics. Wenn der Titel über Spotify läuft, werden
Titel/Interpret/Album/Dauer aus der Spotify-Web-API genutzt, sonst die GSMTC-Metadaten.
"""
import json
import re
import threading
import urllib.error
import urllib.parse
import urllib.request

from PySide6.QtCore import QObject, Property, Signal, Slot

from .net import urlopen

LRCLIB = "https://lrclib.net"
UA = {"User-Agent": "dynamic-island-windows/1.0", "Accept": "application/json"}
LRC_RE = re.compile(r"\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]\s*(.*)")


def _lrc_seconds(m):
    sec = int(m.group(1)) * 60 + int(m.group(2))
    frac = m.group(3) or "0"
    if len(frac) == 1:
        frac += "0"
    elif len(frac) > 3:
        frac = frac[:3]
    sec += int(frac) / (1000.0 if len(frac) == 3 else 100.0)
    return sec


def parse_lrc(text):
    lines = []
    for raw in (text or "").splitlines():
        m = LRC_RE.match(raw.strip())
        if not m:
            continue
        lines.append({"t": _lrc_seconds(m), "text": (m.group(4) or "").strip()})
    lines.sort(key=lambda x: x["t"])
    return lines[:500]


class Lyrics(QObject):
    stateChanged = Signal()
    _incoming = Signal(object)

    def __init__(self, media, spotify=None, settings=None, parent=None):
        super().__init__(parent)
        self.media = media
        self.spotify = spotify
        self.settings = settings
        self._state = {"available": False, "loading": False}
        self._key = None
        self._cache = {}
        self._incoming.connect(self._on_update)
        media.stateChanged.connect(self._on_media)
        if spotify is not None:
            spotify.stateChanged.connect(self._on_spotify)
        if settings is not None:
            settings.changed.connect(self._on_media)

    # ---------------------------------------------------------------- state
    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    def _set(self, st):
        self._state = dict(st)
        self.stateChanged.emit()

    @Slot(object)
    def _on_update(self, st):
        self._set(st)

    def _enabled(self):
        try:
            return self.settings.get("showLyrics", True) if self.settings else True
        except Exception:
            return True

    # ---------------------------------------------------------------- media
    def _on_spotify(self):
        self._on_media()

    def _on_media(self):
        st = self.media.state
        if not self._enabled() or not st.get("available") or not st.get("title"):
            self._clear()
            return
        info = self._track_info(st)
        if not info.get("track_name"):
            self._clear()
            return
        key = "|".join(str(info.get(k, "")) for k in ("track_name", "artist_name", "album_name", "duration", "uri"))
        if key == self._key:
            return
        self._key = key
        if key in self._cache:
            self._set(self._cache[key])
            return
        self._set({"available": False, "loading": True, "title": info["track_name"], "artist": info["artist_name"]})
        threading.Thread(target=self._worker, args=(dict(info), key), daemon=True).start()

    def _clear(self):
        self._key = None
        self._set({"available": False, "loading": False})

    def _track_info(self, st):
        player_blob = " ".join(str(st.get(k, "")) for k in ("player", "appId", "url", "trackId")).lower()
        sp_track = None
        if self.spotify is not None and "spotify" in player_blob:
            try:
                sp_track = (self.spotify.state or {}).get("track")
            except Exception:
                sp_track = None
        if sp_track and sp_track.get("duration"):
            return {
                "track_name": sp_track.get("name") or st.get("title") or "",
                "artist_name": sp_track.get("artist") or st.get("artist") or "",
                "album_name": sp_track.get("album") or st.get("album") or "",
                "duration": float(sp_track.get("duration") or 0),
                "uri": sp_track.get("uri") or "",
            }
        try:
            dur = float(st.get("length") or 0)
        except Exception:
            dur = 0.0
        return {
            "track_name": st.get("title") or "",
            "artist_name": st.get("artist") or "",
            "album_name": st.get("album") or "",
            "duration": dur,
            "uri": st.get("trackId") or st.get("url") or "",
        }

    # ---------------------------------------------------------------- LRCLIB
    @staticmethod
    def _http(path, params):
        url = LRCLIB + path + "?" + urllib.parse.urlencode(params)
        req = urllib.request.Request(url, headers=UA)
        try:
            with urlopen(req, timeout=12) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            raise
        except Exception:
            return None

    @staticmethod
    def _params(info):
        p = {"track_name": info.get("track_name") or "", "artist_name": info.get("artist_name") or ""}
        if info.get("album_name"):
            p["album_name"] = info["album_name"]
        try:
            dur = float(info.get("duration") or 0)
        except Exception:
            dur = 0.0
        if dur > 5:
            p["duration"] = str(int(round(dur)))
        return p, dur

    @staticmethod
    def _pick(records, duration):
        recs = [r for r in (records or []) if isinstance(r, dict) and (r.get("syncedLyrics") or r.get("plainLyrics"))]
        if not recs:
            return None
        def score(r):
            try:
                d = abs(float(r.get("duration") or 0) - duration)
            except Exception:
                d = 999.0
            return (0 if r.get("syncedLyrics") else 1, d)
        return sorted(recs, key=score)[0]

    @staticmethod
    def _parse_record(rec):
        if not rec or rec.get("instrumental"):
            return {"available": False, "loading": False}
        synced = rec.get("syncedLyrics") or ""
        plain = rec.get("plainLyrics") or ""
        lines = parse_lrc(synced) if synced else []
        base = {
            "available": True,
            "loading": False,
            "title": rec.get("trackName") or rec.get("name") or "",
            "artist": rec.get("artistName") or "",
            "album": rec.get("albumName") or "",
            "instrumental": False,
        }
        if lines:
            base.update({"synced": True, "lines": lines, "plain": plain,
                         "plainLines": [l.strip() for l in plain.splitlines() if l.strip()][:80]})
            return base
        plain_lines = [l.strip() for l in plain.splitlines() if l.strip()][:80]
        if plain_lines:
            base.update({"synced": False, "lines": [], "plain": plain, "plainLines": plain_lines})
            return base
        return {"available": False, "loading": False}

    def _worker(self, info, key):
        data = {"available": False, "loading": False}
        try:
            params, dur = self._params(info)
            rec = self._http("/api/get", params)
            if rec is None:
                rec = self._pick(self._http("/api/search", params), dur)
            if rec is not None:
                data = self._parse_record(rec)
        except Exception as e:
            print("[lyrics]", e)
        if key != self._key:
            return
        if len(self._cache) > 40:
            self._cache.clear()
        self._cache[key] = data
        self._incoming.emit(data)
