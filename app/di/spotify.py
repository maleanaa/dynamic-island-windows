"""Qt-Anbindung für das Spotify-"Gefällt mir" (Logik in spotify_core.py)."""
import os

from PySide6.QtCore import QObject, Property, Signal, Slot

from .settings import CONFIG_DIR
from .spotify_core import SpotifyClient


class Spotify(QObject):
    stateChanged = Signal()
    _updated = Signal(object)   # aus Hintergrund-Threads -> Hauptthread

    def __init__(self, media, parent=None):
        super().__init__(parent)
        self._state = {"connected": False, "liked": False, "available": False, "busy": False, "status": "", "clientId": ""}
        self._updated.connect(self._on_update)
        self.client = SpotifyClient(CONFIG_DIR, lambda st: self._updated.emit(st))
        self._state = self.client.state()
        self.media = media
        media.stateChanged.connect(self._on_media)

    def _on_media(self):
        st = self.media.state
        if not st.get("available"):
            return
        self.client.set_track({"title": st.get("title", ""), "artist": st.get("artist", ""),
                               "trackId": st.get("trackId", ""), "url": st.get("url", ""),
                               "player": st.get("player", "")})

    @Slot(object)
    def _on_update(self, st):
        self._state = dict(st)
        self.stateChanged.emit()

    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    @Slot()
    def toggleLike(self):
        self.client.toggle()

    @Slot(str)
    def connectAccount(self, client_id):
        self.client.connect(client_id)

    @Slot()
    def disconnectAccount(self):
        self.client.disconnect()
