"""Globaler Hotkey für die Island (Windows).

Installiert einen Low-Level-Keyboard-Hook (WH_KEYBOARD_LL) in einem eigenen
Thread mit Windows-Nachrichtenschleife. Die gewählte Kombination kommt aus den
Einstellungen ("hotkey", z. B. "Strg+Umschalt+Leertaste"; leer = deaktiviert).
"""
import os
import re
import threading
import time

from PySide6.QtCore import QObject, Signal, Slot

IS_WIN = os.name == "nt"

if IS_WIN:
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.windll.user32
    kernel32 = ctypes.windll.kernel32

    WH_KEYBOARD_LL = 13
    WM_KEYDOWN = 0x0100
    WM_KEYUP = 0x0101
    WM_SYSKEYDOWN = 0x0104
    WM_SYSKEYUP = 0x0105
    VK_SHIFT, VK_CONTROL, VK_MENU = 0x10, 0x11, 0x12
    VK_LWIN, VK_RWIN = 0x5B, 0x5C

    HOOKPROC = ctypes.WINFUNCTYPE(ctypes.c_longlong, ctypes.c_int, ctypes.c_ulonglong, ctypes.c_longlong)

    class KBDLLHOOKSTRUCT(ctypes.Structure):
        _fields_ = [("vkCode", wintypes.DWORD), ("scanCode", wintypes.DWORD),
                    ("flags", wintypes.DWORD), ("time", wintypes.DWORD),
                    ("dwExtraInfo", ctypes.c_ulonglong)]

    class MSG(ctypes.Structure):
        _fields_ = [("hwnd", wintypes.HWND), ("message", wintypes.UINT),
                    ("wParam", wintypes.WPARAM), ("lParam", wintypes.LPARAM),
                    ("time", wintypes.DWORD), ("pt", wintypes.POINT)]

    user32.SetWindowsHookExW.restype = wintypes.HANDLE
    user32.SetWindowsHookExW.argtypes = [ctypes.c_int, HOOKPROC, wintypes.HINSTANCE, wintypes.DWORD]
    user32.UnhookWindowsHookEx.argtypes = [wintypes.HANDLE]
    user32.CallNextHookEx.restype = ctypes.c_longlong
    user32.CallNextHookEx.argtypes = [wintypes.HANDLE, ctypes.c_int, ctypes.c_ulonglong, ctypes.c_longlong]
    user32.GetMessageW.argtypes = [ctypes.POINTER(MSG), wintypes.HWND, wintypes.UINT, wintypes.UINT]
    user32.GetAsyncKeyState.argtypes = [ctypes.c_int]
    kernel32.GetModuleHandleW.restype = wintypes.HMODULE
    kernel32.GetModuleHandleW.argtypes = [wintypes.LPCWSTR]

    NAMED_VK = {f"f{i}": 0x6F + i for i in range(1, 25)}
    NAMED_VK.update({
        "space": 0x20, "leertaste": 0x20, "tab": 0x09, "enter": 0x0D, "return": 0x0D,
        "escape": 0x1B, "esc": 0x1B, "backspace": 0x08, "delete": 0x2E, "entf": 0x2E,
        "insert": 0x2B, "home": 0x24, "ende": 0x23, "end": 0x23, "pageup": 0x21,
        "pagedown": 0x22, "hoch": 0x26, "runter": 0x28, "links": 0x25, "rechts": 0x27,
        "up": 0x26, "down": 0x28, "left": 0x25, "right": 0x27,
        "capslock": 0x14, "numlock": 0x90, "scrolllock": 0x91, "pause": 0x13,
        "druck": 0x2C, "apps": 0x5D, "menü": 0x5D, "contextmenu": 0x5D,
    })
    MOD_ALIAS = {"strg": "ctrl", "ctrl": "ctrl", "control": "ctrl",
                 "alt": "alt", "menu": "alt",
                 "umschalt": "shift", "shift": "shift",
                 "win": "win", "windows": "win", "super": "win",
                 "lwin": "lwin", "rwin": "rwin"}
    # welche VKs einen Modifier "erfüllen" (Win = LWIN oder RWIN)
    MOD_CHECK = {"ctrl": (VK_CONTROL,), "alt": (VK_MENU,), "shift": (VK_SHIFT,),
                 "win": (VK_LWIN, VK_RWIN), "lwin": (VK_LWIN,), "rwin": (VK_RWIN,)}


def parse_combo(text):
    """"Strg+Umschalt+Leertaste" -> ({modifier-vks}, key-vk); None wenn unklar."""
    if not text:
        return None
    parts = [p.strip().lower() for p in re.split(r"[+]+", text) if p.strip()]
    if not parts:
        return None
    mods, key = set(), parts[-1]
    for p in parts[:-1]:
        if p in MOD_ALIAS:
            mods.add(MOD_ALIAS[p])
        else:
            return None
    if len(key) == 1:
        vk = ord(key.upper()) if key.isalpha() else (ord(key) if key.isdigit() or key in ";=,-./`[]\\'" else None)
        if vk is None:
            try:
                vk = user32.VkKeyScanW(ord(key)) & 0xFF
            except Exception:
                vk = None
        if not vk or vk == 0xFF:
            return None
    elif key in NAMED_VK:
        vk = NAMED_VK[key]
    else:
        return None
    return mods, vk


class Hotkey(QObject):
    triggered = Signal()

    def __init__(self, settings, parent=None):
        super().__init__(parent)
        self.settings = settings
        self._combo = None
        self._proc_ref = None
        self._last = 0.0
        self._armed = True           # Tastendruck gilt nur 1x pro Loslassen (kein Auto-Repeat)
        self._reload()
        settings.changed.connect(self._reload)
        if IS_WIN:
            self._proc_ref = HOOKPROC(self._hook_proc)
            t = threading.Thread(target=self._hook_loop, daemon=True)
            t.start()

    @Slot()
    def _reload(self):
        try:
            raw = self.settings.get("hotkey", "Strg+Umschalt+Leertaste") or ""
        except Exception:
            raw = ""
        try:
            combo = parse_combo(raw) if IS_WIN else None
        except Exception:
            combo = None
        if combo is None and raw.strip():
            print("[hotkey] unbekannte Kombination:", raw)
        self._combo = combo
        self._armed = True

    def _down(self, vk):
        return bool(user32.GetAsyncKeyState(vk) & 0x8000)

    def _matches(self, vk):
        combo = self._combo
        if not combo or vk != combo[1] or not self._armed:
            return False
        now = time.monotonic()
        if now - self._last < 0.4:          # Sicherheitsnetz gegen Mehrfach-Events
            return False
        for m in combo[0]:
            if not any(self._down(c) for c in MOD_CHECK[m]):
                return False
        self._last = now
        self._armed = False                 # erst nach Loslassen wieder scharf
        return True

    def _hook_proc(self, code, wparam, lparam):
        try:
            if code == 0:
                kb = ctypes.cast(lparam, ctypes.POINTER(KBDLLHOOKSTRUCT)).contents
                vk = int(kb.vkCode)
                if wparam in (WM_KEYUP, WM_SYSKEYUP):
                    if self._combo and vk == self._combo[1]:
                        self._armed = True
                elif wparam in (WM_KEYDOWN, WM_SYSKEYDOWN) and not (kb.flags & 0x10):
                    # 0x10 = LLKHF_INJECTED: synthetische Tasten ignorieren
                    if self._matches(vk):
                        self.triggered.emit()
        except Exception:
            pass
        return user32.CallNextHookEx(None, code, wparam, lparam)

    def _hook_loop(self):
        hook = user32.SetWindowsHookExW(WH_KEYBOARD_LL, self._proc_ref,
                                      kernel32.GetModuleHandleW(None), 0)
        if not hook:
            print("[hotkey] Keyboard-Hook konnte nicht installiert werden")
            return
        msg = MSG()
        try:
            while user32.GetMessageW(ctypes.byref(msg), None, 0, 0) > 0:
                pass
        finally:
            user32.UnhookWindowsHookEx(hook)
