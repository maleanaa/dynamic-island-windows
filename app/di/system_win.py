"""System-Tab (Windows): CPU, RAM, Akku, Netzwerk (psutil) + Phone Link (Link to Windows)."""
import os
import time
import winreg

from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot

PHONE_NAME = "Phone Link"


def _phone_link_available():
    """Link to Windows (Phone Link) installiert? Erkennt das ms-phone-Protokoll."""
    for root in (winreg.HKEY_CLASSES_ROOT, winreg.HKEY_CURRENT_USER):
        try:
            with winreg.OpenKey(root, r"Software\Classes\ms-phone"):
                return True
        except OSError:
            pass
    try:
        with winreg.OpenKey(winreg.HKEY_CLASSES_ROOT, "ms-phone"):
            return True
    except OSError:
        return False


class SystemInfo(QObject):
    stateChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = {"cpu": 0, "ram": 0, "ramUsed": 0, "ramTotal": 0, "battery": -1, "plugged": False,
                       "down": 0, "up": 0, "phone": {"available": False, "name": PHONE_NAME}}
        try:
            import psutil
            self.psutil = psutil
            psutil.cpu_percent(None)
            self._net = psutil.net_io_counters()
            self._net_t = time.time()
        except Exception as e:
            print("[system] psutil fehlt:", e)
            self.psutil = None
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.poll)
        self.timer.start(2000)
        self.phone_timer = QTimer(self)
        self.phone_timer.timeout.connect(self.poll_phone)
        self.phone_timer.start(30000)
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
        phone = {"available": _phone_link_available(), "name": PHONE_NAME}
        st = dict(self._state)
        st["phone"] = phone
        self._state = st
        self.stateChanged.emit()

    @Slot()
    def openPhone(self):
        """Phone Link (Link to Windows) öffnen."""
        try:
            if os.name == "nt":
                os.startfile("ms-phone:")
        except Exception as e:
            print("[system] Phone Link konnte nicht geöffnet werden:", e)
