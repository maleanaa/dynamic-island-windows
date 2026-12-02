#!/usr/bin/env python3
"""Dynamic Island für Windows 10/11 – Nothing-OS-Design."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if getattr(sys, "frozen", False):      # PyInstaller-Bundle: Daten liegen in sys._MEIPASS
    HERE = getattr(sys, "_MEIPASS", HERE)
sys.path.insert(0, HERE)

os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")

from PySide6.QtCore import QDir, QLockFile, QUrl  # noqa: E402
from PySide6.QtGui import QFontDatabase, QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402

from di.audio_level import AudioLevel  # noqa: E402
from di.hotkey import Hotkey  # noqa: E402
from di.lyrics import Lyrics  # noqa: E402
from di.media_win import Media  # noqa: E402
from di.notify_win import Notifications  # noqa: E402
from di.settings import Settings  # noqa: E402
from di.spotify import Spotify  # noqa: E402
from di.system_win import SystemInfo  # noqa: E402
from di.timer import IslandTimer  # noqa: E402
from di.untis import Untis  # noqa: E402
from di.updater import Updater  # noqa: E402
from di.weather import Weather  # noqa: E402
from di.wm_win import WindowWatcher  # noqa: E402


def main():
    app = QGuiApplication(sys.argv)
    app.setApplicationName("dynamic-island")
    app.setApplicationDisplayName("Dynamic Island")
    app.setQuitOnLastWindowClosed(False)

    # nur eine Instanz
    lock = QLockFile(os.path.join(QDir.tempPath(), "dynamic-island-win.lock"))
    if not lock.tryLock(100):
        print("Dynamic Island läuft bereits.")
        return 0

    # mitgelieferte Schriften (vom Installer geladen)
    fonts = os.path.join(HERE, "fonts")
    if os.path.isdir(fonts):
        for f in os.listdir(fonts):
            if f.lower().endswith((".ttf", ".otf")):
                QFontDatabase.addApplicationFont(os.path.join(fonts, f))

    settings = Settings()
    weather = Weather(settings)
    media = Media()
    notes = Notifications()
    untis = Untis()
    sysinfo = SystemInfo()
    spotify = Spotify(media)
    lyrics = Lyrics(media, spotify, settings)
    updater = Updater(settings)
    updater.quitRequested.connect(app.quit)
    timer = IslandTimer()
    hotkey = Hotkey(settings)
    audio = AudioLevel()
    wm = WindowWatcher()
    wm.media = media
    media.stateChanged.connect(
        lambda: audio.set_playing((media.state or {}).get("status") == "Playing"))
    if app.screens():
        wm.setScreens(app.screens())
    app.screenAdded.connect(lambda _s: wm.setScreens(app.screens()))
    app.screenRemoved.connect(lambda _s: wm.setScreens(app.screens()))
    app.primaryScreenChanged.connect(lambda _s: wm.setScreens(app.screens()))

    engine = QQmlApplicationEngine()
    ctx = engine.rootContext()
    ctx.setContextProperty("islandSettings", settings)
    ctx.setContextProperty("weather", weather)
    ctx.setContextProperty("media", media)
    ctx.setContextProperty("notes", notes)
    ctx.setContextProperty("untis", untis)
    ctx.setContextProperty("sysinfo", sysinfo)
    ctx.setContextProperty("spotify", spotify)
    ctx.setContextProperty("lyrics", lyrics)
    ctx.setContextProperty("updater", updater)
    ctx.setContextProperty("timer", timer)
    ctx.setContextProperty("hotkey", hotkey)
    ctx.setContextProperty("audio", audio)
    ctx.setContextProperty("wm", wm)
    engine.load(QUrl.fromLocalFile(os.path.join(HERE, "qml", "Main.qml")))
    if not engine.rootObjects():
        print("QML konnte nicht geladen werden.")
        return 1
    root = engine.rootObjects()[0]
    try:
        wm.own.add(int(root.winId()))
    except Exception:
        pass

    # Überlappungsbereich je nach Größe/Form
    def sync_zone():
        d = settings.data
        s = float(d.get("scale", 1.0) or 1.0)
        notch = d.get("shape") == "notch"
        wide = 496 if d.get("idleView") == "schooltime" else 396   # breiteste kompakte Ansicht
        wm.setZone((wide + 32) * s + 10, ((38 if notch else 48) + 6) * s)

    settings.changed.connect(sync_zone)
    sync_zone()

    code = app.exec()
    del engine
    return code


if __name__ == "__main__":
    sys.exit(main())
