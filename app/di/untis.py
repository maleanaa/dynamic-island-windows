"""Qt-Anbindung für den WebUntis-Stundenplan (Logik in untis_core.py)."""
from PySide6.QtCore import QObject, Property, Signal, Slot

from .settings import CONFIG_DIR
from .untis_core import UntisClient


class Untis(QObject):
    stateChanged = Signal()
    changed = Signal("QVariantMap")      # Entfall/Vertretung neu -> Banner
    _updated = Signal(object)
    _event = Signal(object)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = {"configured": False, "ok": False, "status": "", "lessons": [], "days": [],
                       "date": "", "dayLabel": ""}
        self._updated.connect(self._on_update)
        self._event.connect(lambda e: self.changed.emit(dict(e)))
        self.client = UntisClient(CONFIG_DIR, lambda st: self._updated.emit(st), lambda e: self._event.emit(e))
        st = dict(self.client.state)
        st["config"] = self.client.public_config()
        self._state = st

    @Slot(object)
    def _on_update(self, st):
        self._state = dict(st)
        self.stateChanged.emit()

    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    @Slot(str, str, str, str, str, str)
    def configure(self, server, school, user, password, secret, qr):
        self.client.configure(server, school, user, password, secret, qr)

    @Slot()
    def disconnectAccount(self):
        self.client.disconnect()

    @Slot()
    def refresh(self):
        self.client.refresh()
