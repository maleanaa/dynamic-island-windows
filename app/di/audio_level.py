"""Audio-Pegel der Windows-Systemausgabe (WASAPI-Loopback).

Liefert einen geglätteten Lautstärke-Pegel (0..1), mit dem QML Effekte
reaktiv machen kann (Wellen-Fortschrittsbalken, pulsierende Glass-Felder).
Kein FFT – bewusst nur der Pegel, das ist schnell und ungefährlich.

Benötigt: pyaudiowpatch (PortAudio-WASAPI-Loopback). Ohne Paket bleibt
`available` False und `level` steht auf 0.
"""
import math
import struct
import threading
import time

from PySide6.QtCore import QObject, Property, Signal, Slot

SLEEP_AFTER = 20.0   # Sekunden ohne „Playing"/Pegel -> Loopback-Callback pausieren

# Band-Mitten (Hz) für die Drei-Wege-Reaktion: tief / mittel / hoch
BAND_FREQS = ((60, 120, 250), (500, 1000, 2000), (4000, 8000, 12000))


def _goertzel(samples, freq, rate):
    """Betrag eines einzelnen Frequenzgangs (Goertzel), normiert auf die Blocklänge."""
    n = len(samples)
    if n == 0:
        return 0.0
    k = max(1, int(0.5 + n * freq / rate))
    w = 2.0 * math.pi * k / n
    c = 2.0 * math.cos(w)
    s1 = s2 = 0.0
    for x in samples:
        s0 = x + c * s1 - s2
        s2 = s1
        s1 = s0
    return math.sqrt(max(0.0, s1 * s1 + s2 * s2 - c * s1 * s2)) / n


class AudioLevel(QObject):
    levelChanged = Signal()
    bandsChanged = Signal()
    availableChanged = Signal()
    _incoming = Signal(float)
    _bands_in = Signal(object)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._level = 0.0
        self._bands = [0.0, 0.0, 0.0]
        self._available = False
        self._stop = threading.Event()
        self._playing = False
        self._sleeping = False
        self._idle_since = time.monotonic()
        self._probe_at = 0.0
        self._incoming.connect(self._set_level)
        self._bands_in.connect(self._set_bands)
        self._thread = threading.Thread(target=self._run, daemon=True,
                                        name="audio-level")
        self._thread.start()

    def _get_level(self):
        return self._level

    def _get_available(self):
        return self._available

    level = Property(float, _get_level, notify=levelChanged)
    bands = Property("QVariantList", lambda self: self._bands, notify=bandsChanged)
    available = Property(bool, _get_available, notify=availableChanged)

    @Slot(object)
    def _set_bands(self, vals):
        if not isinstance(vals, (list, tuple)) or len(vals) != 3:
            return
        new = [max(0.0, min(1.0, float(v))) for v in vals]
        if all(abs(new[i] - self._bands[i]) < 0.01 for i in range(3)):
            return
        self._bands = new
        self.bandsChanged.emit()

    def set_playing(self, playing):
        """Vom Media-Watcher aufrufen: True = etwas läuft, False = Ruhemodus."""
        self._playing = bool(playing)
        if self._playing:
            self._idle_since = time.monotonic()
            self._sleeping = False

    @Slot(float)
    def _set_level(self, v):
        v = max(0.0, min(1.0, float(v)))
        if abs(v - self._level) < 0.003:
            return
        self._level = v
        self.levelChanged.emit()

    def _emit_available(self):
        if not self._available:
            self._available = True
            self.availableChanged.emit()

    def _run(self):
        try:
            import pyaudiowpatch
        except Exception:
            print("[audio] pyaudiowpatch fehlt – Audio-Reaktion deaktiviert")
            return
        try:
            p = pyaudiowpatch.PyAudio()
            dev = p.get_default_wasapi_loopback()
            box = [0.0, 0.0]      # Peak und Summe der Quadrate des letzten Blocks
            mono_box = [None]    # Mono-Abtastwerte des letzten Blocks (für Bänder)

            def cb(in_data, _n, _t, _s):
                if self._sleeping:
                    return (in_data, pyaudiowpatch.paContinue)
                cnt = len(in_data) // 4
                if cnt:
                    vals = struct.unpack("<%df" % cnt, in_data)
                    box[0] = max(abs(v) for v in vals)
                    box[1] = sum(v * v for v in vals) / cnt
                    # Mono = linker Kanal (interleaved L/R)
                    mono_box[0] = vals[::2]
                return (in_data, pyaudiowpatch.paContinue)

            stream = p.open(format=pyaudiowpatch.paFloat32, channels=2, rate=48000,
                            input=True, input_device_index=dev["index"],
                            frames_per_buffer=512, stream_callback=cb)
            stream.start_stream()
        except Exception as e:
            print("[audio] Loopback nicht verfügbar:", e)
            return
        self._emit_available()
        lvl = 0.0
        try:
            while not self._stop.is_set():
                self._stop.wait(0.05)
                # Schlafmodus: ohne „Playing" und ohne Pegel -> Callback pausieren.
                # Alle 2 s kurz aufwachen, um zu prüfen, ob wieder Audio läuft
                # (z.B. Spiel, Systemton ohne Media-State).
                if self._sleeping:
                    if time.monotonic() < self._probe_at:
                        continue
                    self._sleeping = False
                    self._idle_since = time.monotonic()
                if self._playing or lvl > 0.02:
                    self._idle_since = time.monotonic()
                    self._sleeping = False
                elif time.monotonic() - self._idle_since > SLEEP_AFTER:
                    self._sleeping = True
                    self._probe_at = time.monotonic() + 2.0
                    lvl = 0.0
                    self._incoming.emit(0.0)
                    continue
                pk, ms = box[0], box[1]
                box[0] = box[1] = 0.0
                # Peak reagiert sofort, RMS füllt die Spitzen dazwischen
                raw = pk * 0.65 + math.sqrt(ms) * 1.9
                target = min(1.0, raw * 1.7)
                # schneller Angriff, langsamer Abfall (kein Flackern)
                lvl = target if target > lvl else lvl * 0.86 + target * 0.14
                self._incoming.emit(lvl)
                # Drei-Band-Pegel (tief/mittel/hoch) aus dem letzten Block
                mono = mono_box[0]
                if mono:
                    bands = []
                    for freqs in BAND_FREQS:
                        e = sum(_goertzel(mono, f, 48000) for f in freqs) / len(freqs)
                        bands.append(min(1.0, e * 6.0))
                    self._bands_in.emit(bands)
        finally:
            try:
                stream.stop_stream()
                p.terminate()
            except Exception:
                pass
