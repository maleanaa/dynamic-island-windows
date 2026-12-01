"""Fensterlage unter Windows (Win32 über ctypes).

- overlapped: ein sichtbares Fenster liegt im Bereich der Island -> Auto-Hide
- fullscreen: das Vordergrundfenster füllt den Monitor der Island
- fullscreenKind: "game" / "video" (Island komplett weg) oder "window" (per Hover erreichbar)
- cursorTop: Maus ist oben in der Mitte des Monitors, auf dem die Maus gerade ist
- Multi-Monitor: die Island springt auf den Bildschirm, auf dem sie ausgelöst wird
  (oberer Rand oder globaler Hotkey -> focusCursor)
"""
import ctypes
import os
from ctypes import wintypes

from PySide6.QtCore import QObject, Property, QRect, QTimer, Signal, Slot
from PySide6.QtGui import QCursor, QGuiApplication

IS_WIN = os.name == "nt"

if IS_WIN:
    user32 = ctypes.windll.user32
    dwmapi = ctypes.windll.dwmapi
    shell32 = ctypes.windll.shell32
    kernel32 = ctypes.windll.kernel32
    WNDENUMPROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    MONITORENUMPROC = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HANDLE, wintypes.HDC,
                                       ctypes.c_void_p, wintypes.LPARAM)

    class MONITORINFO(ctypes.Structure):
        _fields_ = [("cbSize", wintypes.DWORD), ("rcMonitor", wintypes.RECT),
                    ("rcWork", wintypes.RECT), ("dwFlags", wintypes.DWORD)]

    # Prototypen (64-Bit-Handles korrekt übergeben)
    user32.GetForegroundWindow.restype = wintypes.HWND
    user32.MonitorFromPoint.argtypes = [wintypes.POINT, wintypes.DWORD]
    user32.MonitorFromPoint.restype = wintypes.HANDLE
    user32.GetMonitorInfoW.argtypes = [wintypes.HANDLE, ctypes.c_void_p]
    user32.IsWindowVisible.argtypes = [wintypes.HWND]
    user32.IsIconic.argtypes = [wintypes.HWND]
    user32.GetWindowLongW.argtypes = [wintypes.HWND, ctypes.c_int]
    user32.GetClassNameW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
    user32.GetWindowRect.argtypes = [wintypes.HWND, ctypes.c_void_p]
    user32.GetWindowThreadProcessId.argtypes = [wintypes.HWND, ctypes.c_void_p]
    user32.EnumWindows.argtypes = [WNDENUMPROC, wintypes.LPARAM]
    user32.GetWindowTextW.argtypes = [wintypes.HWND, wintypes.LPWSTR, ctypes.c_int]
    user32.GetCursorPos.argtypes = [ctypes.c_void_p]
    user32.EnumDisplayMonitors.argtypes = [wintypes.HANDLE, wintypes.HDC, MONITORENUMPROC, wintypes.LPARAM]
    dwmapi.DwmGetWindowAttribute.argtypes = [wintypes.HWND, wintypes.DWORD, ctypes.c_void_p, wintypes.DWORD]
    kernel32.OpenProcess.restype = wintypes.HANDLE
    kernel32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
    kernel32.QueryFullProcessImageNameW.argtypes = [wintypes.HANDLE, wintypes.DWORD, wintypes.LPWSTR, ctypes.c_void_p]
    kernel32.CloseHandle.argtypes = [wintypes.HANDLE]
    shell32.SHQueryUserNotificationState.argtypes = [ctypes.c_void_p]

GWL_STYLE, GWL_EXSTYLE = -16, -20
WS_CAPTION = 0x00C00000
WS_EX_TOOLWINDOW = 0x00000080
WS_EX_NOACTIVATE = 0x08000000
DWMWA_EXTENDED_FRAME_BOUNDS, DWMWA_CLOAKED = 9, 14
QUNS_BUSY, QUNS_D3D_FULLSCREEN, QUNS_PRESENTATION = 2, 3, 4
SKIP_CLASSES = {"Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd", "NotifyIconOverflowWindow",
                "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow", "TopLevelWindowForOverflowXamlIsland"}

GAME_PATH_HINTS = ("\\steamapps\\common\\", "\\epic games\\", "\\gog galaxy\\games\\", "\\xboxgames\\",
                   "\\riot games\\", "\\battle.net\\", "\\ubisoft game launcher\\games\\", "\\ea games\\")
GAME_EXES = {"minecraft.exe", "javaw.exe", "osu!.exe", "retroarch.exe", "dolphin.exe", "pcsx2.exe",
             "rpcs3.exe", "yuzu.exe", "ryujinx.exe", "cemu.exe", "duckstation-qt-x64-releaseltcg.exe"}
VIDEO_EXES = {"vlc.exe", "mpv.exe", "mpc-hc64.exe", "mpc-hc.exe", "mpc-be64.exe", "potplayermini64.exe",
              "potplayer64.exe", "wmplayer.exe", "video.ui.exe", "kodi.exe", "plex.exe", "stremio.exe",
              "jellyfin media player.exe", "mediaplayer.exe"}
BROWSERS = {"chrome.exe": "chrome", "msedge.exe": "msedge", "firefox.exe": "firefox", "brave.exe": "brave",
            "opera.exe": "opera", "vivaldi.exe": "vivaldi", "zen.exe": "zen", "arc.exe": "arc"}


def _rect(hwnd):
    r = wintypes.RECT()
    if dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS, ctypes.byref(r), ctypes.sizeof(r)) != 0:
        user32.GetWindowRect(hwnd, ctypes.byref(r))
    return r


def _cloaked(hwnd):
    v = ctypes.c_int(0)
    dwmapi.DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, ctypes.byref(v), ctypes.sizeof(v))
    return v.value != 0


def _class(hwnd):
    buf = ctypes.create_unicode_buffer(128)
    user32.GetClassNameW(hwnd, buf, 128)
    return buf.value


def _title(hwnd):
    buf = ctypes.create_unicode_buffer(256)
    user32.GetWindowTextW(hwnd, buf, 256)
    return buf.value


def _exe(hwnd):
    pid = wintypes.DWORD()
    user32.GetWindowThreadProcessId(hwnd, ctypes.byref(pid))
    h = kernel32.OpenProcess(0x1000, False, pid.value)  # PROCESS_QUERY_LIMITED_INFORMATION
    if not h:
        return ""
    try:
        buf = ctypes.create_unicode_buffer(1024)
        size = wintypes.DWORD(1024)
        if kernel32.QueryFullProcessImageNameW(h, 0, buf, ctypes.byref(size)):
            return buf.value
        return ""
    finally:
        kernel32.CloseHandle(h)


def _intersects(r, z):
    return r.left < z[2] and r.right > z[0] and r.top < z[3] and r.bottom > z[1]


class WindowWatcher(QObject):
    stateChanged = Signal()
    cursorChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self.own = set()            # eigene Fenster-Handles
        self.media = None           # für Browser-Video-Erkennung
        self.zone_logical = (440, 50)
        self.dpr = 1.0
        self._over = False
        self._full = False
        self._kind = "none"
        self._cursor = False
        self._edge_hits = 0
        self._info = ""
        self._island = None          # QScreen, auf dem die Island gerade liegt
        self._mons = {}              # QScreen -> physisches Monitor-Rechteck (Cache)
        self._screen = QRect(0, 0, 1920, 1080)
        if IS_WIN:
            self.timer = QTimer(self)
            self.timer.timeout.connect(self.poll)
            self.timer.start(250)
            self.ctimer = QTimer(self)
            self.ctimer.timeout.connect(self.poll_cursor)
            self.ctimer.start(60)

    # ------------------------------------------------------------ Properties
    def _g_over(self):
        return self._over

    def _g_full(self):
        return self._full

    def _g_kind(self):
        return self._kind

    def _g_cursor(self):
        return self._cursor

    def _g_screen(self):
        return self._screen

    overlapped = Property(bool, _g_over, notify=stateChanged)
    fullscreen = Property(bool, _g_full, notify=stateChanged)
    fullscreenKind = Property(str, _g_kind, notify=stateChanged)
    cursorTop = Property(bool, _g_cursor, notify=cursorChanged)
    screenRect = Property(QRect, _g_screen, notify=stateChanged)

    @Slot(float, float)
    def setZone(self, w, h):
        self.zone_logical = (w, h)

    def set_screen(self, screen):
        self.setScreens([screen] if screen is not None else [])

    @Slot(object)
    def setScreens(self, screens):
        """Alle Monitoreknown; die Island bleibt auf ihrem aktuellen Bildschirm."""
        screens = [s for s in (screens or []) if s is not None]
        if not screens:
            return
        names = [s.name() for s in screens]
        if self._island is None or self._island.name() not in names:
            self._island = QGuiApplication.primaryScreen() or screens[0]
            if self._island.name() not in names:
                self._island = screens[0]
        self._mons = {}
        self._screen = self._island.geometry()
        self.dpr = self._island.devicePixelRatio()
        self.stateChanged.emit()

    # ------------------------------------------------------------ Monitore
    def _all_monitors(self):
        out = []

        def cb(hmon, _hdc, _rect, _lp):
            mi = MONITORINFO()
            mi.cbSize = ctypes.sizeof(mi)
            user32.GetMonitorInfoW(hmon, ctypes.byref(mi))
            r = mi.rcMonitor
            out.append((r.left, r.top, r.right, r.bottom))
            return True

        user32.EnumDisplayMonitors(None, None, MONITORENUMPROC(cb), 0)
        return out

    def _monitor_for(self, screen):
        """Physisches Win32-Rechteck des Qt-Bildschirms (per Größe zuordnen)."""
        key = screen.name()
        if key in self._mons:
            return self._mons[key]
        g = screen.geometry()
        dpr = screen.devicePixelRatio() or 1.0
        want_w, want_h = g.width() * dpr, g.height() * dpr
        best, bd = None, 1e18
        for m in self._all_monitors():
            d = abs((m[2] - m[0]) - want_w) + abs((m[3] - m[1]) - want_h)
            if d < bd:
                best, bd = m, d
        if best is None:
            g = QGuiApplication.primaryScreen().geometry()
            best = (g.x(), g.y(), g.x() + g.width(), g.y() + g.height())
        self._mons[key] = best
        return best

    def _monitor(self):
        return self._monitor_for(self._island) if self._island else self._monitor_for(QGuiApplication.primaryScreen())

    def _zone(self, m):
        """Zone im physischen Koordinatenraum von m (für Fenster-Überlappung)."""
        zw = self.zone_logical[0] * self.dpr
        zh = self.zone_logical[1] * self.dpr
        cx = (m[0] + m[2]) / 2
        return (cx - zw / 2, m[1], cx + zw / 2, m[1] + zh)

    def _relevant(self, hwnd):
        if hwnd in self.own or not user32.IsWindowVisible(hwnd) or user32.IsIconic(hwnd):
            return False
        if user32.GetWindowLongW(hwnd, GWL_EXSTYLE) & WS_EX_TOOLWINDOW:
            return False
        if _cloaked(hwnd) or _class(hwnd) in SKIP_CLASSES:
            return False
        if _title(hwnd).startswith("Dynamic Island"):   # eigene Fenster (Island, Einstellungen)
            return False
        r = _rect(hwnd)
        return (r.right - r.left) > 8 and (r.bottom - r.top) > 8

    def classify(self, hwnd, state):
        if state == QUNS_D3D_FULLSCREEN:
            return "game"
        exe = _exe(hwnd).lower()
        name = os.path.basename(exe)
        if any(h in exe for h in GAME_PATH_HINTS) or name in GAME_EXES:
            return "game"
        if name in VIDEO_EXES:
            return "video"
        if name in BROWSERS and self.media is not None:
            # Browser im Vollbild + Wiedergabe läuft -> Video (Firefox meldet keine lesbare App-ID)
            if self.media.state.get("status") == "Playing":
                return "video"
        return "window"

    @Slot()
    def poll(self):
        try:
            m = self._monitor()
            zone = self._zone(m)
            over = [False]
            info = [""]

            def cb(hwnd, _):
                hwnd = int(hwnd or 0)
                if self._relevant(hwnd) and _intersects(_rect(hwnd), zone):
                    over[0] = True
                    info[0] = _class(hwnd)
                    return False
                return True

            user32.EnumWindows(WNDENUMPROC(cb), 0)

            full, kind = False, "none"
            fg = int(user32.GetForegroundWindow() or 0)
            if fg and fg not in self.own and _class(fg) not in SKIP_CLASSES and not _title(fg).startswith("Dynamic Island"):
                r = _rect(fg)
                covers = (r.left <= m[0] and r.top <= m[1]
                          and r.right >= m[2] and r.bottom >= m[3])
                state = ctypes.c_int(0)
                shell32.SHQueryUserNotificationState(ctypes.byref(state))
                if covers and (not (user32.GetWindowLongW(fg, GWL_STYLE) & WS_CAPTION)
                               or state.value in (QUNS_BUSY, QUNS_D3D_FULLSCREEN, QUNS_PRESENTATION)):
                    full = True
                    kind = self.classify(fg, state.value)
            if info[0] != self._info:
                self._info = info[0]
                if info[0]:
                    print("[wm] Island überdeckt von Fensterklasse:", info[0])
            if (over[0], full, kind) != (self._over, self._full, self._kind):
                self._over, self._full, self._kind = over[0], full, kind
                self.stateChanged.emit()
        except Exception as e:
            print("[wm]", e)

    def _move_to(self, screen):
        """Island auf einen anderen Bildschirm verschieben (QML reagiert auf screenRect)."""
        if screen is None or (self._island is not None and screen.name() == self._island.name()):
            return
        self._island = screen
        self.dpr = screen.devicePixelRatio()
        self._screen = screen.geometry()
        self.stateChanged.emit()

    @Slot()
    def focusCursor(self):
        """Island auf den Bildschirm des Mauszeigers verschieben (Hotkey)."""
        try:
            self._move_to(QGuiApplication.screenAt(QCursor.pos()))
        except Exception:
            pass

    @Slot()
    def poll_cursor(self):
        """Maus am oberen Rand des Bildschirms -> Island dorthin holen."""
        try:
            pos = QCursor.pos()
            screen = QGuiApplication.screenAt(pos)
            if screen is None:
                return
            g = screen.geometry()
            zw = self.zone_logical[0]
            cx = g.x() + g.width() / 2
            edge = 3.0                       # logische Pixel unter dem Rand
            in_edge = (pos.y() <= g.y() + edge) and (cx - zw / 2 <= pos.x() <= cx + zw / 2)
            self._edge_hits = min(self._edge_hits + 1, 10) if in_edge else 0
            near = self._edge_hits >= 3       # ~180 ms Verweilen
            if near:
                self._move_to(screen)
            if near != self._cursor:
                self._cursor = near
                self.cursorChanged.emit()
        except Exception:
            pass
