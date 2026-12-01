"""Timer / Pomodoro für die Island.

Zwei Modi:
- "timer":     freier Countdown in Minuten (Vorgabe auf der Timer-Seite)
- "pomodoro":  Fokus (25 min) -> kurze Pause (5) -> Fokus ... alle 4. Runde
               -> lange Pause (15). "cycles" zählt die absolvierten Fokus-Runden.
"""
import time

from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot

FOCUS_MIN, SHORT_MIN, LONG_MIN = 25, 5, 15
LONG_EVERY = 4
PHASES = {
    "timer": {"label": "Timer", "minutes": 0},
    "focus": {"label": "Fokus", "minutes": FOCUS_MIN},
    "short": {"label": "Kurze Pause", "minutes": SHORT_MIN},
    "long": {"label": "Lange Pause", "minutes": LONG_MIN},
}


class IslandTimer(QObject):
    stateChanged = Signal()
    alert = Signal()                    # Phase/Fertig -> Banner in der Island

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = {"kind": "", "phase": "", "running": False, "remaining": 0,
                       "total": 0, "cycles": 0, "label": "", "msg": ""}
        self._ends_at = 0.0
        self.timer = QTimer(self)
        self.timer.setInterval(500)
        self.timer.timeout.connect(self._tick)
        self.timer.start()

    # ------------------------------------------------------------ state
    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    def _set(self, **kw):
        self._state.update(kw)
        self.stateChanged.emit()

    @staticmethod
    def _now():
        return time.monotonic()

    # ------------------------------------------------------------ Steuerung
    @Slot(int)
    def startTimer(self, minutes):
        minutes = max(1, min(180, int(minutes or 0)))
        self._begin("timer", "timer", minutes * 60)

    @Slot()
    def startPomodoro(self):
        st = self._state
        if st["kind"] == "pomodoro" and st["phase"]:
            self.toggle()                # pausiert bzw. macht weiter
            return
        self._begin("pomodoro", "focus", FOCUS_MIN * 60)

    def _begin(self, kind, phase, seconds):
        self._set(kind=kind, phase=phase, running=True, remaining=seconds, total=seconds,
                  cycles=0 if kind == "timer" else self._state.get("cycles", 0),
                  label=PHASES[phase]["label"], msg="")
        self._ends_at = self._now() + seconds

    @Slot()
    def toggle(self):
        st = self._state
        if not st["phase"]:
            return
        if st["running"]:
            self._set(remaining=max(0, int(self._ends_at - self._now())), running=False)
        else:
            self._ends_at = self._now() + st["remaining"]
            self._set(running=True)

    @Slot()
    def reset(self):
        st = self._state
        if not st["phase"]:
            return
        if st["kind"] == "pomodoro":
            self._set(phase="focus", remaining=FOCUS_MIN * 60, total=FOCUS_MIN * 60,
                      label=PHASES["focus"]["label"], running=False, msg="")
        else:
            self._set(phase="", kind="", running=False, remaining=0, total=0,
                      label="", msg="")

    @Slot()
    def skip(self):
        st = self._state
        if not st["phase"] or st["kind"] != "pomodoro":
            return
        self._advance(skipped=True)

    # ------------------------------------------------------------ Ablauf
    def _next_phase(self, phase, cycles):
        if phase == "focus":
            cycles += 1
            return ("long" if cycles % LONG_EVERY == 0 else "short"), cycles
        if phase in ("short", "long"):
            return "focus", cycles
        return phase, cycles

    def _advance(self, finished=False, skipped=False):
        st = self._state
        phase, cycles = self._next_phase(st["phase"], st["cycles"])
        secs = PHASES[phase]["minutes"] * 60
        names = {"focus": "Fokusphase", "short": "Kurze Pause", "long": "Lange Pause"}
        if finished:
            msg = f'{names.get(st["phase"], "Phase")} vorbei – {names.get(phase, "").lower() or phase}'
        elif skipped:
            msg = f'{names.get(phase, phase)}'
        else:
            msg = ""
        self._set(phase=phase, cycles=cycles, remaining=secs, total=secs,
                  label=PHASES[phase]["label"], running=True, msg=msg)
        self._ends_at = self._now() + secs
        if finished or skipped:
            self.alert.emit()

    def _tick(self):
        st = self._state
        if not st["running"] or not st["phase"]:
            return
        left = int(self._ends_at - self._now())
        if left > 0:
            if left != st["remaining"]:
                self._set(remaining=left)
            return
        if st["kind"] == "timer":
            self._set(phase="", kind="", running=False, remaining=0, total=0,
                      label="", msg="Timer abgelaufen")
            self.alert.emit()
            return
        self._advance(finished=True)
