# -*- mode: python ; coding: utf-8 -*-
"""PyInstaller-Spec: DynamicIsland.exe (onedir) inkl. QML, Schriften und winrt."""
import os

from PyInstaller.utils.hooks import collect_submodules

block_cipher = None
ROOT = os.path.abspath(".")

datas = [("app/qml", "qml")]
if os.path.isdir("app/fonts"):
    datas.append(("app/fonts", "fonts"))

# winrt wird in media_win.py lazy importiert -> PyInstaller erkennt es nicht von selbst
hiddenimports = [
    "psutil",
    "pyaudiowpatch",
    "winrt.windows.media.control",
    "winrt.windows.storage.streams",
    "winrt.windows.foundation",
    "winrt.windows.foundation.collections",
] + collect_submodules("winrt")

# pyaudiowpatch bringt die PortAudio-DLL mit -> komplett mitnehmen
from PyInstaller.utils.hooks import collect_all
_datas, _bins, _his = collect_all("pyaudiowpatch")
datas += _datas
binaries = _bins
hiddenimports += _his

a = Analysis(
    ["app/dynamic_island.py"],
    pathex=[ROOT, os.path.join(ROOT, "app")],
    binaries=binaries,
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    win_no_prefer_redirects=False,
    win_private_assemblies=False,
    cipher=block_cipher,
    noarchive=False,
)
pyz = PYZ(a.pure, a.zipped_data, cipher=block_cipher)

exe = EXE(
    pyz,
    a.scripts,
    [],
    exclude_binaries=True,
    name="DynamicIsland",
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=False,
    console=False,          # windowed: keine Konsole
    icon=None,
)
coll = COLLECT(
    exe,
    a.binaries,
    a.zipfiles,
    a.datas,
    strip=False,
    upx=False,
    upx_exclude=[],
    name="DynamicIsland",
)
