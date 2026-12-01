import json
import os

from PySide6.QtCore import QObject, Property, Signal, Slot
from PySide6.QtGui import QColor

CONFIG_DIR = os.path.join(os.environ.get("APPDATA", os.path.expanduser("~")), "dynamic-island")
CONFIG_FILE = os.path.join(CONFIG_DIR, "config.json")

DEFAULTS = {
    "shape": "pill",           # pill | notch
    "theme": "dark",           # dark | light   (Nothing OS)
    "accent": "#D71921",       # Nothing-Rot
    "cover": "dots",           # dots (Punktraster) | square | vinyl
    "clock24": True,
    "scale": 1.0,
    "bgOpacity": 1.0,
    "hideInMedia": True,       # bei Spielen/Videos im Vollbild komplett ausblenden
    "dotAnim": True,           # Punkt-Animation bei Zahlenwechsel
    "design": "nothing",       # Design: nothing | ios | material | oneui | fluent | brutal | aero | neon | lcd | braun | eink | aurora | gaurora | gcrystal | gneon | gmidnight | gpastel | gprism | gocean | gsunset | ...
    "tintFromCover": True,     # Designs reagieren auf die Farben des Musik-Covers
    # Liquid Glass
    "glassFx": True,           # Licht-Felder, Specular-Schein und Glow in Glass-Designs
    "glassIntensity": 0.7,     # Stärke der Glass-Effekte (0..1)
    "glassGlow": 1.0,          # Leuchtstärke des Schattens (0.3..1.6)
    "glassPulse": True,        # Farbfelder atmen beim Abspielen von Musik
    "glassA": "",              # eigene Glas-Farbe A ("#rrggbb", leer = Design/Cover)
    "glassB": "",              # eigene Glas-Farbe B
    "profiles": {},            # gespeicherte Design-Profile {name: {design, farben, glass-werte}}
    "audioReactive": True,     # Fortschrittsbalken als Audio-Welle + Glass-Puls nach echtem Pegel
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
