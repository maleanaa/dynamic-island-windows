"""Windows-Mitteilungen mitlesen.

Windows speichert alle Toast-Mitteilungen in der Datenbank
%LOCALAPPDATA%\\Microsoft\\Windows\\Notifications\\wpndatabase.db. Die Island liest sie
nur (read-only) und zeigt neue Einträge als Banner und im Tab. Ohne Admin-Rechte,
ohne Zustimmungsdialog. Tipp: Windows "Nicht stören" einschalten – die Mitteilungen
landen trotzdem in der Datenbank, erscheinen dann aber nur noch in der Island.
"""
import html
import os
import re
import shutil
import sqlite3
import tempfile
import threading
import time
import xml.etree.ElementTree as ET

from PySide6.QtCore import QObject, Property, QUrl, Signal, Slot

DB = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Microsoft", "Windows", "Notifications", "wpndatabase.db")

KNOWN_APPS = {
    "microsoft.windows.explorer": "Explorer",
    "windows.systemtoast.securityandmaintenance": "Sicherheit",
    "microsoft.windowsstore": "Microsoft Store",
    "msedge": "Edge",
    "chrome": "Chrome",
    "firefox": "Firefox",
    "discord": "Discord",
    "spotify": "Spotify",
    "teams": "Teams",
    "outlook": "Outlook",
    "whatsapp": "WhatsApp",
    "telegram": "Telegram",
    "steam": "Steam",
    "kdeconnect": "KDE Connect",
}


def pretty_app(aumid):
    a = (aumid or "").lower()
    for k, v in KNOWN_APPS.items():
        if k in a:
            return v
    name = re.split(r"[!\\/]", aumid or "")[-1]
    name = name.split(".")[-1] if "." in name else name
    name = name.replace(".exe", "")
    return name[:1].upper() + name[1:] if name else "Windows"


def parse_payload(payload):
    if isinstance(payload, bytes):
        payload = payload.decode("utf-8", "replace")
    try:
        root = ET.fromstring(payload)
    except ET.ParseError:
        return None
    texts = [t.text.strip() for t in root.iter("text") if t.text and t.text.strip()]
    icon = ""
    for img in root.iter("image"):
        if img.get("placement") in ("appLogoOverride", None):
            src = img.get("src", "")
            if src.startswith("file:///"):
                icon = src
            elif os.path.isabs(src) and os.path.exists(src):
                icon = QUrl.fromLocalFile(src).toString()
            if icon:
                break
    if not texts:
        return None
    return {"summary": html.unescape(texts[0]), "body": html.unescape(" ".join(texts[1:3])), "icon": icon}


class Notifications(QObject):
    itemsChanged = Signal()
    added = Signal("QVariantMap")
    cleared = Signal()
    removed = Signal(int)
    _incoming = Signal(object)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._items = []
        self._next_id = 1
        self._incoming.connect(self._add)
        threading.Thread(target=self._loop, daemon=True).start()

    def shutdown(self):
        pass

    def _get_items(self):
        return self._items

    items = Property("QVariantList", _get_items, notify=itemsChanged)

    # ------------------------------------------------------------ Datenbank
    def _query(self, sql, args=()):
        try:
            con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True, timeout=1)
            try:
                return con.execute(sql, args).fetchall()
            finally:
                con.close()
        except sqlite3.Error:
            # Fallback: Kopie lesen (falls Windows die Datei sperrt)
            tmp = tempfile.mkdtemp(prefix="di-wpn-")
            try:
                for ext in ("", "-wal", "-shm"):
                    if os.path.exists(DB + ext):
                        shutil.copy2(DB + ext, os.path.join(tmp, "wpn.db" + ext))
                con = sqlite3.connect(os.path.join(tmp, "wpn.db"))
                try:
                    return con.execute(sql, args).fetchall()
                finally:
                    con.close()
            finally:
                shutil.rmtree(tmp, ignore_errors=True)

    def _loop(self):
        if not os.path.exists(DB):
            print("[notify] Mitteilungs-Datenbank nicht gefunden:", DB)
            return
        last = 0
        try:
            last = (self._query("SELECT MAX(Id) FROM Notification")[0][0]) or 0
        except Exception as e:
            print("[notify]", e)
        while True:
            time.sleep(1.5)
            try:
                rows = self._query(
                    "SELECT n.Id, n.Payload, h.PrimaryId FROM Notification n "
                    "JOIN NotificationHandler h ON n.HandlerId = h.RecordId "
                    "WHERE n.Type = 'toast' AND n.Id > ? ORDER BY n.Id", (last,))
            except Exception as e:
                print("[notify]", e)
                continue
            for nid, payload, aumid in rows:
                last = max(last, nid)
                data = parse_payload(payload)
                if data:
                    data["app"] = pretty_app(aumid)
                    self._incoming.emit(data)

    # ------------------------------------------------------------ Liste
    @Slot(object)
    def _add(self, d):
        app = d.get("app", "Windows")
        item = {"nid": self._next_id, "app": app, "summary": d.get("summary") or app,
                "body": d.get("body", ""), "icon": d.get("icon", ""), "time": time.time() * 1000.0}
        self._next_id += 1
        self._items.insert(0, item)
        del self._items[40:]
        ev = dict(item)
        ev["count"] = sum(1 for i in self._items if i["app"] == app)
        self.itemsChanged.emit()
        self.added.emit(ev)

    @Slot()
    def clear(self):
        self._items = []
        self.itemsChanged.emit()
        self.cleared.emit()

    @Slot(int)
    def remove(self, nid):
        self._items = [i for i in self._items if i["nid"] != nid]
        self.itemsChanged.emit()
        self.removed.emit(nid)
