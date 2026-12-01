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

from PySide6.QtCore import QObject, Property, Signal, Slot


class AudioLevel(QObject):
    levelChanged = Signal()
    availableChanged = Signal()
    _incoming = Signal(float)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._level = 0.0
        self._available = False
        self._stop = threading.Event()
        self._incoming.connect(self._set_level)
        self._thread = threading.Thread(target=self._run, daemon=True,
                                        name="audio-level")
        self._thread.start()

    def _get_level(self):
        return self._level

    def _get_available(self):
        return self._available

    level = Property(float, _get_level, notify=levelChanged)
    available = Property(bool, _get_available, notify=availableChanged)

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

            def cb(in_data, _n, _t, _s):
                cnt = len(in_data) // 4
                if cnt:
                    vals = struct.unpack("<%df" % cnt, in_data)
                    box[0] = max(abs(v) for v in vals)
                    box[1] = sum(v * v for v in vals) / cnt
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
                pk, ms = box[0], box[1]
                box[0] = box[1] = 0.0
                # Peak reagiert sofort, RMS füllt die Spitzen dazwischen
                raw = pk * 0.65 + math.sqrt(ms) * 1.9
                target = min(1.0, raw * 1.7)
                # schneller Angriff, langsamer Abfall (kein Flackern)
                lvl = target if target > lvl else lvl * 0.86 + target * 0.14
                self._incoming.emit(lvl)
        finally:
            try:
                stream.stop_stream()
                p.terminate()
            except Exception:
                pass
