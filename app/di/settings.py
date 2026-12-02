import json
import os

from PySide6.QtCore import QObject, Property, Signal, Slot
from PySide6.QtGui import QColor

CONFIG_DIR = os.path.join(os.environ.get("APPDATA", os.path.expanduser("~")), "dynamic-island")
CONFIG_FILE = os.path.join(CONFIG_DIR, "config.json")

DEFAULTS = {
    "shape": "pill",           # pill | notch
    "accent": "#7357C8",       # Clay-Violett
    "cover": "dots",           # dots (Punktraster) | square | vinyl
    "clock24": True,
    "scale": 1.0,
    "bgOpacity": 1.0,
    "hideInMedia": True,       # bei Spielen/Videos im Vollbild komplett ausblenden
    "dotAnim": True,           # Punkt-Animation bei Zahlenwechsel
    "design": "clay",          # einzige Designidentität
    "tintFromCover": True,     # Clay-Akzente reagieren auf die Farben des Musik-Covers
    "audioReactive": True,     # Fortschrittsbalken als Audio-Welle + Clay-Oberfläche reagiert auf Pegel
    "idleView": "weather",     # Daueranzeige: weather | time | school | schooltime (Musik hat immer Vorrang)
    "showLyrics": True,        # Songtext im Medien-Tab (LRCLIB)
    "hotkey": "Strg+Umschalt+Leertaste",   # Island ein-/ausblenden (leer = aus)
    "updateRepo": "maleanaa/dynamic-island-windows",   # GitHub-Repo für Updates: owner/name oder URL
    "autoUpdate": True,        # regelmäßig nach GitHub-Releases-Updates suchen
    "city": {
        "name": "Wien",
        "region": "Wien",
        "country": "Österreich",
        "lat": 48.2085,
        "lon": 16.3721,
    },
}


class Settings(QObject):
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._data = json.loads(json.dumps(DEFAULTS))
        try:
            with open(CONFIG_FILE, "r", encoding="utf-8") as f:
                stored = json.load(f)
            if isinstance(stored, dict):
                self._data.update(stored)
                # Alte Design- und Theme-Auswahlen werden nicht mehr verwendet.
                self._data["design"] = "clay"
                if not self._data.get("accent") or self._data.get("accent", "").lower() == "#d71921":
                    self._data["accent"] = "#7357C8"
                for obsolete in ("theme", "glassA", "glassB", "glassFx", "glassIntensity", "glassGlow", "glassPulse", "profiles"):
                    self._data.pop(obsolete, None)
        except FileNotFoundError:
            pass
        except Exception as e:  # kaputte Datei -> Defaults
            print("[settings] konnte config nicht lesen:", e)

    def _save(self):
        try:
            os.makedirs(CONFIG_DIR, exist_ok=True)
            tmp = CONFIG_FILE + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(self._data, f, indent=2, ensure_ascii=False)
            os.replace(tmp, CONFIG_FILE)
        except Exception as e:
            print("[settings] speichern fehlgeschlagen:", e)

    def get(self, key, default=None):
        return self._data.get(key, default)

    def _get_data(self):
        return self._data

    data = Property("QVariantMap", _get_data, notify=changed)

    @Slot(str, "QVariant")
    def set(self, key, value):
        if isinstance(value, QColor):
            value = value.name()
        if self._data.get(key) == value:
            return
        self._data[key] = value
        self._save()
        self.changed.emit()

    @Slot(str, str, str, float, float)
    def setCity(self, name, region, country, lat, lon):
        self._data["city"] = {
            "name": name,
            "region": region,
            "country": country,
            "lat": float(lat),
            "lon": float(lon),
        }
        self._save()
        self.changed.emit()
