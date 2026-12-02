"""GitHub-Releases-Update für die Dynamic Island.

Prüft das neueste Release eines konfigurierten Repositorys, zeigt einen Island-Toast
und kann das Update installieren: bevorzugt das mitgelieferte Setup-Programm
(Inno Setup, mit Fortschritt im Update-Fenster), sonst das Quell-Archiv + install.ps1.
"""
import json
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time
import urllib.request
import zipfile

from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot

from .settings import CONFIG_DIR

APP_VERSION = "1.6.3"
DEFAULT_REPO = "maleanaa/dynamic-island-windows"
UA = {"User-Agent": "dynamic-island-windows/1.0", "Accept": "application/vnd.github+json"}
REPO_RE = re.compile(r"^(?:https?://github\.com/)?([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+?)(?:\.git)?/?$")
LAST_FILE = os.path.join(CONFIG_DIR, "update.json")
LOG_FILE = os.path.join(CONFIG_DIR, "update.log")
LOG_MAX = 256 * 1024


def _repo_name(raw):
    raw = (raw or "").strip()
    if not raw:
        return ""
    m = REPO_RE.match(raw)
    if not m:
        return ""
    return f"{m.group(1)}/{m.group(2)}"


def _ver_key(tag):
    parts = [int(x) for x in re.findall(r"\d+", str(tag or ""))]
    if not parts:
        return None
    parts = (parts + [0, 0, 0])[:3]
    return tuple(parts)


class Updater(QObject):
    stateChanged = Signal()
    updateAvailable = Signal("QVariantMap")
    quitRequested = Signal()
    _incoming = Signal(object)
    _apply_done = Signal(object)

    def __init__(self, settings, parent=None):
        super().__init__(parent)
        self.settings = settings
        self._state = {
            "configured": False, "checking": False, "applying": False,
            "current": APP_VERSION, "latest": "", "updateAvailable": False,
            "status": "", "url": "", "asset": "", "assetUrl": "", "progress": 0,
        }
        self._last_notified = ""
        self._last_check = 0.0
        self._auto_applied = ""
        self._retry_armed = False
        self._repo_key = None
        self._load_last()
        self._incoming.connect(self._on_incoming)
        self._apply_done.connect(self._on_apply_done)
        settings.changed.connect(self._maybe)

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.check)
        self.timer.start(60 * 60 * 1000)
        QTimer.singleShot(20000, self.check)
        self._refresh_config()
        self._log(f"Updater gestartet (Version {APP_VERSION}, Repo {self._repo() or '-'})")

    # ---------------------------------------------------------------- state
    def _get_state(self):
        return self._state

    state = Property("QVariantMap", _get_state, notify=stateChanged)

    def _set(self, **kw):
        self._state.update(kw)
        self.stateChanged.emit()

    def _repo(self):
        try:
            repo = _repo_name(self.settings.get("updateRepo", ""))
        except Exception:
            repo = ""
        return repo or DEFAULT_REPO

    def _log(self, msg):
        try:
            os.makedirs(CONFIG_DIR, exist_ok=True)
            if os.path.exists(LOG_FILE) and os.path.getsize(LOG_FILE) > LOG_MAX:
                with open(LOG_FILE, encoding="utf-8", errors="replace") as f:
                    tail = f.readlines()[-200:]
                with open(LOG_FILE, "w", encoding="utf-8") as f:
                    f.writelines(tail)
            with open(LOG_FILE, "a", encoding="utf-8") as f:
                f.write(time.strftime("%Y-%m-%d %H:%M:%S ") + str(msg) + "\n")
        except Exception:
            pass

    def _auto(self):
        try:
            return self.settings.get("autoUpdate", True)
        except Exception:
            return True

    def _refresh_config(self):
        repo = self._repo()
        if repo != self._repo_key:
            self._repo_key = repo
            self._set(updateAvailable=False, latest="", url="", asset="", assetUrl="", progress=0)
        self._set(configured=bool(repo), current=APP_VERSION)
        if not repo:
            self._set(checking=False, applying=False, updateAvailable=False, latest="", url="",
                      asset="", assetUrl="", progress=0, status="Kein GitHub-Repository konfiguriert")

    def _maybe(self):
        self._refresh_config()
        if self._auto() and self._repo() and time.time() - self._last_check > 1800:
            QTimer.singleShot(4000, self.check)

    # ---------------------------------------------------------------- check
    @Slot()
    def check(self):
        if self._state.get("checking") or self._state.get("applying"):
            return
        if not self._auto():
            return
        self._start_check()

    @Slot()
    def checkNow(self):
        self._start_check()

    def _start_check(self):
        repo = self._repo()
        if not repo:
            self._refresh_config()
            return
        self._last_check = time.time()
        self._set(checking=True, status="Prüfe GitHub Releases …")
        threading.Thread(target=self._check_worker, args=(repo,), daemon=True).start()

    @staticmethod
    def _http_json(url):
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=15) as r:
            return json.loads(r.read().decode("utf-8"))

    def _check_worker(self, repo):
        st = dict(self._state)
        try:
            j = self._http_json(f"https://api.github.com/repos/{repo}/releases/latest")
            tag = str(j.get("tag_name") or "")
            url = str(j.get("html_url") or "")
            asset, asset_url = self._pick_asset(j)
            latest_key = _ver_key(tag)
            cur_key = _ver_key(APP_VERSION)
            newer = bool(latest_key and cur_key and latest_key > cur_key)
            st.update({
                "checking": False,
                "latest": tag if newer else "",
                "updateAvailable": newer,
                "url": url if newer else "",
                "asset": asset if newer else "",
                "assetUrl": asset_url if newer else "",
                "progress": 0,
                "status": (f"Update verfügbar: {tag}" if newer
                           else f"Aktuell – installierte Version {APP_VERSION}"),
                "_notify": newer and self._last_notified != tag,
                "_version": tag,
            })
            self._log(f"Check {repo}: {tag or '-'} (asset={asset or '-'}), installiert={APP_VERSION}, neuer={newer}")
        except Exception as e:
            self._log(f"Check {repo} fehlgeschlagen: {e}")
            st.update({"checking": False, "status": f"Update-Check fehlgeschlagen: {e}"})
        self._incoming.emit(st)

    @staticmethod
    def _pick_asset(release):
        """Setup-Programm (.exe) bevorzugen, sonst Quell-Archiv (zipball)."""
        assets = release.get("assets") or []
        exes = [a for a in assets if str(a.get("name", "")).lower().endswith(".exe")
                and a.get("browser_download_url")]
        if exes:
            exes.sort(key=lambda a: 0 if re.search(r"setup|install", str(a.get("name", "")), re.I) else 1)
            a = exes[0]
            return "exe", str(a["browser_download_url"])
        zipurl = str(release.get("zipball_url") or "")
        return ("zip", zipurl) if zipurl else ("", "")

    @Slot(object)
    def _on_incoming(self, st):
        st = dict(st or {})
        notify = bool(st.pop("_notify", False))
        version = str(st.pop("_version", ""))
        st.pop("_notify", None)
        self._state.update(st)
        self.stateChanged.emit()
        if notify:
            self._last_notified = version
            self._save_last()
            self.updateAvailable.emit({"version": version, "url": self._state.get("url", "")})
        status = str(self._state.get("status") or "")
        if status.startswith("Update-Check fehlgeschlagen") and not self._retry_armed:
            self._retry_armed = True
            self._log(f"Check fehlgeschlagen -> automatischer Retry in 15 min ({status})")
            QTimer.singleShot(15 * 60 * 1000, self._retry_check)
        if self._state.get("updateAvailable") and self._auto():
            tag = str(self._state.get("latest") or "")
            if tag and tag != self._auto_applied:
                self._auto_applied = tag
                self._log(f"Update {tag} gefunden -> Auto-Install in 3 s")
                self._set(status=f"Update {tag} wird automatisch installiert …")
                QTimer.singleShot(3000, self.applyUpdate)
            elif tag:
                self._log(f"Update {tag} bereits als Auto-Install vorgemerkt")

    # ---------------------------------------------------------------- apply
    @Slot()
    def applyUpdate(self):
        if not self._state.get("updateAvailable") or self._state.get("applying"):
            return
        asset, url = self._state.get("asset") or "", self._state.get("assetUrl") or ""
        if not asset or not url:
            self._set(status="Kein Download verfügbar")
            return
        self._set(applying=True, progress=0, status="Update wird heruntergeladen …")
        threading.Thread(target=self._apply_worker, args=(asset, url), daemon=True).start()

    def _retry_check(self):
        self._retry_armed = False
        self._log("Auto-Retry: Update-Check erneut")
        self.check()

    def _report(self, status, progress=None):
        st = {"status": status}
        if progress is not None:
            st["progress"] = int(progress)
        self._incoming.emit(st)

    def _download(self, url, dest, label="Update"):
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=300) as r:
            total = int(r.headers.get("Content-Length") or 0)
            done, last = 0, -1
            with open(dest, "wb") as f:
                while True:
                    chunk = r.read(1 << 16)
                    if not chunk:
                        break
                    f.write(chunk)
                    done += len(chunk)
                    if total:
                        pct = done * 100 // total
                        if pct != last:
                            last = pct
                            self._report(f"{label} wird heruntergeladen … {pct} %", pct)

    def _apply_worker(self, asset, url):
        ok = False
        err = ""
        tmp = tempfile.mkdtemp(prefix="di-update-")
        self._log(f"Apply gestartet: asset={asset}")
        try:
            if asset == "exe":
                exe = os.path.join(tmp, "setup.exe")
                self._download(url, exe, "Setup")
                self._report("Setup wird gestartet …", 100)
                self._log("Apply: Setup-Download fertig, starte Installer")
                p = subprocess.Popen(
                    [exe, "/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/FORCECLOSEAPPLICATIONS"],
                    cwd=tmp,
                )
                code = p.wait()
                self._log(f"Apply: Setup Exitcode {code}")
                if code not in (0, 3010):      # 3010 = Neustart erforderlich
                    raise RuntimeError(f"Setup fehlgeschlagen (Exitcode {code})")
                ok = True
            else:
                zpath = os.path.join(tmp, "update.zip")
                self._download(url, zpath)
                self._report("Update wird entpackt …", 100)
                with zipfile.ZipFile(zpath) as z:
                    z.extractall(tmp)
                ps1 = None
                for root, _dirs, files in os.walk(tmp):
                    if "install.ps1" in files:
                        ps1 = os.path.join(root, "install.ps1")
                        break
                if not ps1:
                    raise RuntimeError("install.ps1 nicht im Release gefunden")
                flags = 0
                for name in ("DETACHED_PROCESS", "CREATE_NEW_PROCESS_GROUP"):
                    flags |= getattr(subprocess, name, 0)
                subprocess.Popen(
                    ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps1],
                    cwd=os.path.dirname(ps1), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                    creationflags=flags, close_fds=True,
                )
                ok = True
        except Exception as e:
            err = str(e)
            self._log(f"Apply fehlgeschlagen: {err}")
        finally:
            # Beim EXE-Setup ist der Installer nach p.wait() fertig -> Temp immer aufräumen.
            # Beim Zip-Pfad läuft install.ps1 evtl. noch detached aus tmp -> nur bei Fehler löschen.
            if not ok or asset == "exe":
                shutil.rmtree(tmp, ignore_errors=True)
        self._apply_done.emit({"ok": ok, "error": err})

    @Slot(object)
    def _on_apply_done(self, res):
        res = res or {}
        self._log(f"Apply fertig: ok={res.get('ok')} error={res.get('error') or '-'}")
        if res.get("ok"):
            self._set(applying=False, progress=100, status="Update wird installiert …")
            QTimer.singleShot(700, self.quitRequested.emit)
        else:
            self._auto_applied = ""
            self._set(applying=False, status=f"Update fehlgeschlagen: {res.get('error', 'unbekannt')}")

    @Slot()
    def openRelease(self):
        url = self._state.get("url") or ""
        repo = self._repo()
        if not url and repo:
            url = f"https://github.com/{repo}/releases"
        if not url:
            return
        try:
            if os.name == "nt":
                os.startfile(url)
            else:
                import webbrowser
                webbrowser.open(url)
        except Exception as e:
            print("[update]", e)

    # ---------------------------------------------------------------- persist
    def _load_last(self):
        try:
            with open(LAST_FILE, encoding="utf-8") as f:
                self._last_notified = str(json.load(f).get("notified", "") or "")
        except Exception:
            self._last_notified = ""

    def _save_last(self):
        try:
            os.makedirs(CONFIG_DIR, exist_ok=True)
            tmp = LAST_FILE + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump({"notified": self._last_notified}, f)
            os.replace(tmp, LAST_FILE)
        except Exception as e:
            print("[update]", e)
