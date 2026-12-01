"""System-Tab (Windows): CPU, RAM, Akku, Netzwerk (psutil) + KDE Connect (kdeconnect-cli, optional)."""
import os
import shutil
import subprocess
import time

from PySide6.QtCore import QObject, Property, QProcess, QTimer, Signal, Slot

KDE_CLI_PATHS = [
    r"C:\Program Files\KDE Connect\bin\kdeconnect-cli.exe",
    os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "KDE Connect", "bin", "kdeconnect-cli.exe"),
]


def _find_kde_cli():
    p = shutil.which("kdeconnect-cli")
    if p:
        return p
    for c in KDE_CLI_PATHS:
        if os.path.exists(c):
            return c
    return ""


class SystemInfo(QObject):
    stateChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = {"cpu": 0, "ram": 0, "ramUsed": 0, "ramTotal": 0, "battery": -1, "plugged": False,
                       "down": 0, "up": 0, "phone": {"available": False, "name": "", "id": ""}}
        try:
            import psutil
            self.psutil = psutil
            psutil.cpu_percent(None)
            self._net = psutil.net_io_counters()
            self._net_t = time.time()
        except Exception as e:
            print("[system] psutil fehlt:", e)
            self.psutil = None
        self.kde = _find_kde_cli()
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.poll)
        self.timer.start(2000)
        self.phone_timer = QTimer(self)
        self.phone_timer.timeout.connect(self.poll_phone)
        self.phone_timer.start(10000)
        QTimer.singleShot(500, self.poll)
        QTimer.singleShot(800, self.poll_phone)

    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    @Slot()
    def poll(self):
        if self.psutil is None:
            return
        ps = self.psutil
        st = dict(self._state)
        st["cpu"] = round(ps.cpu_percent(None))
        vm = ps.virtual_memory()
        st["ram"] = round(vm.percent)
        st["ramUsed"] = round(vm.used / 2 ** 30, 1)
        st["ramTotal"] = round(vm.total / 2 ** 30, 1)
        try:
            b = ps.sensors_battery()
            st["battery"] = round(b.percent) if b else -1
            st["plugged"] = bool(b.power_plugged) if b else False
        except Exception:
            st["battery"] = -1
        net = ps.net_io_counters()
        now = time.time()
        dt = max(0.5, now - self._net_t)
        st["down"] = max(0, (net.bytes_recv - self._net.bytes_recv) / dt)
        st["up"] = max(0, (net.bytes_sent - self._net.bytes_sent) / dt)
        self._net, self._net_t = net, now
        self._state = st
        self.stateChanged.emit()

    @Slot()
    def poll_phone(self):
        if not self.kde:
            return
        p = QProcess(self)

        def done(*_):
            out = bytes(p.readAllStandardOutput()).decode("utf-8", "replace").strip().splitlines()
            p.deleteLater()
            phone = {"available": False, "name": "", "id": ""}
            for line in out:
                parts = line.strip().split(" ", 1)
                if len(parts) == 2:
                    phone = {"available": True, "id": parts[0], "name": parts[1]}
                    break
            st = dict(self._state)
            st["phone"] = phone
            self._state = st
            self.stateChanged.emit()

        p.finished.connect(done)
        p.start(self.kde, ["-a", "--id-name-only"])

    @Slot()
    def ring(self):
        ph = self._state.get("phone", {})
        if self.kde and ph.get("id"):
            QProcess.startDetached(self.kde, ["-d", ph["id"], "--ring"])

    @Slot()
    def ping(self):
        ph = self._state.get("phone", {})
        if self.kde and ph.get("id"):
            QProcess.startDetached(self.kde, ["-d", ph["id"], "--ping-msg", "Hallo von der Dynamic Island"])
