"""Spotify-"Gefällt mir" für die Dynamic Island (ohne Qt, von beiden Versionen genutzt).

- Anmeldung: OAuth 2.0 mit PKCE (kein Client-Secret nötig). Du brauchst eine eigene,
  kostenlose App im Spotify Developer Dashboard (Client-ID) mit der Redirect-URI
  http://127.0.0.1:8898/callback
- Speichern/Entfernen/Prüfen über die Web-API-Endpunkte /me/library (Stand 2026).
- Track-Erkennung: Spotify-Desktop liefert die Track-ID über MPRIS. Bei anderen Quellen
  (z.B. Spotify im Browser) wird der Titel über die Suche gefunden.
"""
import base64
import hashlib
import json
import os
import re
import secrets
import subprocess
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer

try:
    from .net import urlopen
except ImportError:  # standalone Nutzung ohne Paketkontext
    from net import urlopen

REDIRECT_PORT = 8898
REDIRECT_URI = f"http://127.0.0.1:{REDIRECT_PORT}/callback"
SCOPES = "user-library-read user-library-modify"
API = "https://api.spotify.com/v1"
TOKEN_URL = "https://accounts.spotify.com/api/token"
AUTH_URL = "https://accounts.spotify.com/authorize"

TRACK_RE = re.compile(r"(?:spotify[:/]track[:/]|open\.spotify\.com/track/)([A-Za-z0-9]{22})")


def _b64url(b):
    return base64.urlsafe_b64encode(b).decode().rstrip("=")


class SpotifyClient:
    def __init__(self, config_dir, on_update):
        self.path = os.path.join(config_dir, "spotify.json")
        self.on_update = on_update
        self.lock = threading.RLock()
        self.data = {}
        self.track_key = None
        self.uri = None
        self.is_spotify = False
        self.liked = False
        self.busy = False
        self.status = ""
        self.track_info = None
        self._load()

    # ------------------------------------------------------------ Zustand
    def _load(self):
        try:
            with open(self.path, encoding="utf-8") as f:
                self.data = json.load(f)
        except Exception:
            self.data = {}

    def _save(self):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        tmp = self.path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(self.data, f)
        os.chmod(tmp, 0o600)
        os.replace(tmp, self.path)

    @property
    def connected(self):
        return bool(self.data.get("refresh_token"))

    def state(self):
        return {"connected": self.connected, "clientId": self.data.get("client_id", ""),
                "liked": self.liked, "available": self.uri is not None or self.is_spotify, "busy": self.busy,
                "track": self.track_info, "status": self.status}

    def _emit(self):
        try:
            self.on_update(self.state())
        except Exception:
            pass

    # ------------------------------------------------------------ HTTP
    def _http(self, method, url, data=None, headers=None, form=None, timeout=8):
        body = None
        hdrs = dict(headers or {})
        if form is not None:
            body = urllib.parse.urlencode(form).encode()
            hdrs["Content-Type"] = "application/x-www-form-urlencoded"
        elif data is not None:
            body = json.dumps(data).encode()
            hdrs["Content-Type"] = "application/json"
        elif method in ("PUT", "DELETE", "POST"):
            body = b""
        req = urllib.request.Request(url, data=body, method=method, headers=hdrs)
        with urlopen(req, timeout=timeout) as r:
            raw = r.read()
            return json.loads(raw) if raw else None

    def _token(self):
        with self.lock:
            if not self.connected:
                raise RuntimeError("nicht verbunden")
            if self.data.get("access_token") and self.data.get("expires", 0) > time.time() + 30:
                return self.data["access_token"]
            res = self._http("POST", TOKEN_URL, form={
                "grant_type": "refresh_token",
                "refresh_token": self.data["refresh_token"],
                "client_id": self.data["client_id"],
            })
            self.data["access_token"] = res["access_token"]
            self.data["expires"] = time.time() + int(res.get("expires_in", 3600))
            if res.get("refresh_token"):
                self.data["refresh_token"] = res["refresh_token"]
            self._save()
            return self.data["access_token"]

    def _api(self, method, path, params=None, data=None):
        url = API + path
        if params:
            url += "?" + urllib.parse.urlencode(params, safe=",")
        try:
            return self._http(method, url, data=data, headers={"Authorization": "Bearer " + self._token()})
        except urllib.error.HTTPError as e:
            if e.code == 401:
                with self.lock:
                    self.data.pop("access_token", None)
                return self._http(method, url, data=data, headers={"Authorization": "Bearer " + self._token()})
            raise

    # ------------------------------------------------------------ Anmeldung
    def connect(self, client_id):
        client_id = (client_id or "").strip()
        if not client_id:
            self.status = "Bitte zuerst eine Client-ID eintragen"
            self._emit()
            return
        threading.Thread(target=self._auth_flow, args=(client_id,), daemon=True).start()

    def _auth_flow(self, client_id):
        verifier = _b64url(secrets.token_bytes(64))
        challenge = _b64url(hashlib.sha256(verifier.encode()).digest())
        state = secrets.token_urlsafe(16)
        result = {}

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
                if q.get("state", [""])[0] == state:
                    result["code"] = q.get("code", [""])[0]
                    result["error"] = q.get("error", [""])[0]
                ok = bool(result.get("code"))
                msg = ("Spotify ist mit der Dynamic Island verbunden. Du kannst dieses Fenster schließen."
                       if ok else "Anmeldung abgebrochen.")
                page = ("<html><body style='font-family:sans-serif;background:#111;color:#fff;"
                        "display:flex;height:100vh;align-items:center;justify-content:center'>"
                        f"<h2>{msg}</h2></body></html>").encode()
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.end_headers()
                self.wfile.write(page)

            def log_message(self, *a):
                pass

        try:
            server = HTTPServer(("127.0.0.1", REDIRECT_PORT), Handler)
        except OSError:
            self.status = f"Port {REDIRECT_PORT} ist belegt"
            self._emit()
            return
        server.timeout = 1
        url = AUTH_URL + "?" + urllib.parse.urlencode({
            "client_id": client_id, "response_type": "code", "redirect_uri": REDIRECT_URI,
            "code_challenge_method": "S256", "code_challenge": challenge, "scope": SCOPES, "state": state,
        })
        self.status = "Anmeldung im Browser …"
        self._emit()
        try:
            import webbrowser
            webbrowser.open(url)
        except Exception:
            pass
        deadline = time.time() + 240
        while time.time() < deadline and "code" not in result:
            server.handle_request()
        server.server_close()
        if not result.get("code"):
            self.status = "Anmeldung abgebrochen" if result.get("error") else "Zeit abgelaufen"
            self._emit()
            return
        try:
            res = self._http("POST", TOKEN_URL, form={
                "grant_type": "authorization_code", "code": result["code"], "redirect_uri": REDIRECT_URI,
                "client_id": client_id, "code_verifier": verifier,
            })
            with self.lock:
                self.data = {"client_id": client_id, "refresh_token": res["refresh_token"],
                             "access_token": res["access_token"],
                             "expires": time.time() + int(res.get("expires_in", 3600))}
                self._save()
            self.status = "Verbunden"
            self.track_key = None   # aktuellen Titel neu prüfen
        except Exception as e:
            self.status = f"Fehler bei der Anmeldung: {e}"
        self._emit()

    def disconnect(self):
        with self.lock:
            self.data = {"client_id": self.data.get("client_id", "")}
            self._save()
            self.liked = False
            self.track_info = None
            self.status = "Getrennt"
        self._emit()

    # ------------------------------------------------------------ Titel
    def set_track(self, info):
        """info: title, artist, trackId, url, player"""
        key = "|".join(str(info.get(k, "")) for k in ("title", "artist", "trackId", "url"))
        if key == self.track_key:
            return
        self.track_key = key
        threading.Thread(target=self._resolve, args=(dict(info), key), daemon=True).start()

    def _resolve(self, info, key):
        uri = None
        for field in ("trackId", "url"):
            m = TRACK_RE.search(str(info.get(field, "")))
            if m:
                uri = "spotify:track:" + m.group(1)
                break
        is_spotify = "spotify" in (str(info.get("player", "")) + str(info.get("url", ""))).lower()
        track_info = None
        try:
            if uri is None and self.connected and is_spotify and info.get("title"):
                q = f'track:{info["title"]}'
                if info.get("artist"):
                    q += f' artist:{info["artist"].split(",")[0]}'
                res = self._api("GET", "/search", params={"q": q, "type": "track", "limit": 1})
                items = ((res or {}).get("tracks") or {}).get("items") or []
                if items:
                    uri = items[0].get("uri")
            liked = False
            if uri and self.connected:
                res = self._api("GET", "/me/library/contains", params={"uris": uri})
                liked = bool(res and res[0])
            if uri and self.connected:
                try:
                    tid = uri.split(":")[-1]
                    tr = self._api("GET", "/tracks/" + tid)
                    if isinstance(tr, dict):
                        track_info = {
                            "uri": uri,
                            "name": tr.get("name", "") or "",
                            "artist": ", ".join(a.get("name", "") for a in (tr.get("artists") or []) if isinstance(a, dict)),
                            "album": (tr.get("album") or {}).get("name", "") if isinstance(tr.get("album"), dict) else "",
                            "duration": round(float(tr.get("duration_ms") or 0) / 1000.0, 1),
                        }
                except Exception:
                    track_info = None
        except Exception as e:
            self.status = f"Spotify: {e}"
            liked = False
        if key != self.track_key:
            return
        self.uri = uri
        self.is_spotify = is_spotify or uri is not None
        self.liked = liked
        self.track_info = track_info
        self._emit()

    def toggle(self):
        if not self.connected:
            self.status = "Spotify nicht verbunden – in den Einstellungen verbinden"
            self._emit()
            return
        if not self.uri or self.busy:
            return
        target = not self.liked
        self.liked = target          # sofort anzeigen
        self.busy = True
        self._emit()
        threading.Thread(target=self._apply_like, args=(self.uri, target), daemon=True).start()

    def _apply_like(self, uri, target):
        try:
            if target:
                self._api("PUT", "/me/library", params={"uris": uri}, data={"uris": [uri]})
            else:
                self._api("DELETE", "/me/library", params={"uris": uri})
            self.status = ""
        except Exception as e:
            if uri == self.uri:
                self.liked = not target
            self.status = f"Spotify: {e}"
        self.busy = False
        self._emit()
