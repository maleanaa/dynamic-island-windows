"""WebUntis-Stundenplan für die Dynamic Island (ohne Qt, von beiden Versionen genutzt).

Anmeldung:
  - Benutzername + Passwort (JSON-RPC "authenticate"), oder
  - Benutzername + Schlüssel aus dem QR-Code (WebUntis -> Profil -> Freigaben ->
    "Zugriff über Untis Mobile"). Damit funktioniert es auch bei Schul-/Microsoft-Login (SSO).
Der Schulname wird bei Bedarf automatisch über die Untis-Schulsuche ermittelt.
"""
import base64
import datetime
import email.utils
import hashlib
import hmac
import http.cookiejar
import json
import os
import re
import struct
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

SEARCH_URL = "https://mobile.webuntis.com/ms/schoolquery2"
PERSON_TYPES = {"KLASSE": 1, "CLASS": 1, "TEACHER": 2, "SUBJECT": 3, "ROOM": 4, "STUDENT": 5}
WEEKDAYS = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]
UA = {"User-Agent": "DynamicIsland/1.0"}
BAD_CREDENTIALS = -8504
INVALID_SCHOOL = -8500


def clean_secret(secret):
    """Schlüssel normalisieren: Leerzeichen/Bindestriche weg, Großbuchstaben (Base32: A-Z, 2-7)."""
    return re.sub(r"[^A-Za-z2-7]", "", secret or "").upper()


def totp(secret, t=None):
    """6-stelliger Einmalcode (RFC 6238) aus dem Untis-Schlüssel."""
    secret = clean_secret(secret)
    key = base64.b32decode(secret + "=" * (-len(secret) % 8))
    counter = int((t if t is not None else time.time()) // 30)
    mac = hmac.new(key, struct.pack(">Q", counter), hashlib.sha1).digest()
    off = mac[-1] & 0x0F
    code = (struct.unpack(">I", mac[off:off + 4])[0] & 0x7FFFFFFF) % 1000000
    return f"{code:06d}"


def parse_qr(text):
    """untis://setschool?url=...&school=...&user=...&key=...  ->  dict"""
    text = (text or "").strip()
    if not text.startswith("untis://"):
        return {}
    q = urllib.parse.parse_qs(urllib.parse.urlparse(text).query)
    server = re.sub(r"^https?://", "", q.get("url", [""])[0]).split("/")[0]
    return {"server": server,
            "school": q.get("school", [""])[0], "user": q.get("user", [""])[0], "secret": q.get("key", [""])[0]}


def _hhmm(v):
    v = int(v)
    return f"{v // 100:02d}:{v % 100:02d}", (v // 100) * 60 + v % 100


class UntisError(Exception):
    def __init__(self, msg, code=None):
        super().__init__(msg)
        self.code = code


class AuthError(UntisError):
    """Anmeldung abgelehnt – nicht automatisch wiederholen (sonst droht eine Kontosperre)."""


class UntisClient:
    def __init__(self, config_dir, on_update, on_event=None):
        self.path = os.path.join(config_dir, "untis.json")
        self.on_update = on_update
        self.on_event = on_event or (lambda e: None)
        self.lock = threading.RLock()
        self.cfg = {}
        self.state = {"configured": False, "ok": False, "authFailed": False, "status": "", "lessons": [],
                      "days": [], "date": "", "dayLabel": ""}
        self.auth_failed = False
        self.known = {}          # period-id -> Signatur (für Änderungs-Banner)
        self.wake = threading.Event()
        self._load()
        self.state["configured"] = self.configured
        threading.Thread(target=self._loop, daemon=True).start()

    # ------------------------------------------------------------ Konfiguration
    @property
    def configured(self):
        c = self.cfg
        return bool(c.get("server") and c.get("user") and (c.get("password") or c.get("secret")))

    def _load(self):
        try:
            with open(self.path, encoding="utf-8") as f:
                self.cfg = json.load(f)
        except Exception:
            self.cfg = {}

    def _save(self):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        tmp = self.path + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(self.cfg, f)
        try:
            os.chmod(tmp, 0o600)
        except OSError:
            pass
        os.replace(tmp, self.path)

    def public_config(self):
        c = self.cfg
        return {"server": c.get("server", ""), "school": c.get("school", ""), "user": c.get("user", ""),
                "method": "secret" if c.get("secret") else ("password" if c.get("password") else "")}

    def configure(self, server, school, user, password, secret, qr=""):
        data = parse_qr(qr)
        server = (data.get("server") or server or "").strip()
        server = re.sub(r"^https?://", "", server).split("/")[0]
        with self.lock:
            self.cfg = {"server": server, "school": (data.get("school") or school or "").strip(),
                        "user": (data.get("user") or user or "").strip(),
                        "password": password or "", "secret": clean_secret(data.get("secret") or secret)}
            self._save()
            self.known = {}
            self.auth_failed = False
        self._set(configured=self.configured, ok=False, authFailed=False, status="Verbinde …",
                  lessons=[], days=[])
        self.wake.set()

    def disconnect(self):
        with self.lock:
            self.cfg = {"server": self.cfg.get("server", "")}
            self._save()
            self.auth_failed = False
        self._set(configured=False, ok=False, authFailed=False, status="Getrennt", lessons=[], days=[],
                  date="", dayLabel="")

    def refresh(self):
        self.auth_failed = False      # Klick auf „Aktualisieren“ = bewusster neuer Versuch
        self.wake.set()

    def _set(self, **kw):
        with self.lock:
            self.state.update(kw)
            st = dict(self.state)
            st["config"] = self.public_config()
        try:
            self.on_update(st)
        except Exception:
            pass

    # ------------------------------------------------------------ HTTP
    def _opener(self):
        jar = http.cookiejar.CookieJar()
        try:
            from .net import SSL_CTX
        except ImportError:
            from net import SSL_CTX
        return urllib.request.build_opener(
            urllib.request.HTTPCookieProcessor(jar),
            urllib.request.HTTPSHandler(context=SSL_CTX)), jar

    @staticmethod
    def _post(opener, url, method, params, timeout=12):
        body = json.dumps({"id": "di", "method": method, "params": params, "jsonrpc": "2.0"}).encode()
        req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json", **UA})
        with opener.open(req, timeout=timeout) as r:
            res = json.loads(r.read() or b"{}")
        if res.get("error"):
            err = res["error"]
            raise UntisError(f'{err.get("message", "Fehler")} ({err.get("code", "?")})', err.get("code"))
        return res.get("result")

    def _school_candidates(self):
        """Mögliche Schul-Loginnamen für den Server über die Untis-Schulsuche.
        Auf einer Schul-Adresse (z. B. sz-ybbs.webuntis.com) können mehrere Schulen liegen
        (HAK, HLW, ...), deshalb werden alle Treffer geliefert und der Reihe nach probiert."""
        server = self.cfg["server"].lower()
        sub = server.split(".")[0]
        opener, _ = self._opener()
        exact, other = [], []
        for term in dict.fromkeys([sub, sub.replace("-", " "), sub.split("-")[-1]]):
            if len(term) < 3:
                continue
            try:
                res = self._post(opener, SEARCH_URL, "searchSchool", [{"search": term}]) or {}
            except Exception:
                continue
            for sc in res.get("schools") or []:
                name = sc.get("loginName", "")
                if not name:
                    continue
                if str(sc.get("server", "")).lower() == server or server in str(sc.get("serverUrl", "")).lower():
                    exact.append(name)
                else:
                    other.append(name)
        return list(dict.fromkeys(exact + other[:6]))

    def _server_time(self, opener, base):
        """Uhrzeit des Untis-Servers (für den Einmalcode – falls die PC-Uhr falsch geht)."""
        date = None
        try:
            with opener.open(urllib.request.Request(f"{base}/", method="HEAD", headers=UA), timeout=8) as r:
                date = r.headers.get("Date")
        except urllib.error.HTTPError as e:
            date = e.headers.get("Date")
        except Exception:
            pass
        try:
            return email.utils.parsedate_to_datetime(date).timestamp() if date else time.time()
        except Exception:
            return time.time()

    def _login(self, school, user):
        """Eine Anmeldung mit genau diesem Schul- und Benutzernamen. -> (opener, rpc, base, pid, ptype)"""
        c = self.cfg
        base = f'https://{c["server"]}/WebUntis'
        school_q = urllib.parse.quote(school)
        opener, _ = self._opener()
        rpc = f"{base}/jsonrpc.do?school={school_q}"
        if c.get("secret"):
            try:
                base64.b32decode(c["secret"] + "=" * (-len(c["secret"]) % 8))
            except Exception:
                raise AuthError("Der Schlüssel ist ungültig – er besteht nur aus Buchstaben A–Z und Ziffern 2–7.")
            now = self._server_time(opener, base)
            url = f"{base}/jsonrpc_intern.do?m=getUserData2017&school={school_q}&v=i2.2"
            res, err = None, None
            for drift in (0, -30, 30):          # kleine Zeitabweichungen abfangen
                try:
                    res = self._post(opener, url, "getUserData2017",
                                     [{"auth": {"clientTime": int(now * 1000), "user": user,
                                                "otp": totp(c["secret"], now + drift)}}]) or {}
                    break
                except UntisError as e:
                    err = e
                    if e.code != BAD_CREDENTIALS:
                        raise
            if res is None:
                raise err
            ud = res.get("userData") or {}
            pid = int(ud.get("elemId") or 0)
            ptype = PERSON_TYPES.get(str(ud.get("elemType", "STUDENT")).upper(), 5)
            if not pid:
                pid, ptype = self._person_from_config(opener, base)
        else:
            res = self._post(opener, rpc, "authenticate",
                             {"user": user, "password": c["password"], "client": "DynamicIsland"}) or {}
            pid = int(res.get("personId") or 0)
            ptype = int(res.get("personType") or 5)
        if not pid:
            raise UntisError("Anmeldung ok, aber kein persönlicher Stundenplan gefunden")
        return opener, rpc, base, pid, ptype

    def _session(self):
        c = self.cfg
        if self.auth_failed:
            raise AuthError(self.state.get("status") or "Anmeldung fehlgeschlagen")
        user = c["user"]
        users = list(dict.fromkeys([user] + ([user.split("@")[0]] if "@" in user else [])))
        tried, last, schools = set(), None, [c["school"]] if c.get("school") else []
        searched = False
        while True:
            if not schools and not searched:
                searched = True
                schools = [s for s in self._school_candidates() if s not in tried]
            if not schools:
                break
            school = schools.pop(0)
            tried.add(school)
            for u in users:
                try:
                    session = self._login(school, u)
                except UntisError as e:
                    if e.code in (BAD_CREDENTIALS, INVALID_SCHOOL):
                        last = e if (last is None or e.code == BAD_CREDENTIALS) else last
                        continue
                    raise
                if school != c.get("school") or u != user:
                    with self.lock:
                        self.cfg["school"], self.cfg["user"] = school, u
                        self._save()
                return session
        self.auth_failed = True
        raise AuthError(self._explain(last, tried))

    def _explain(self, err, tried):
        c = self.cfg
        if err is None or (err.code == INVALID_SCHOOL):
            return ("Schule nicht gefunden. Trag den Schulnamen ein: Er steht in der WebUntis-Anmeldeadresse "
                    "hinter „school=“ – oder füge den QR-Link aus Profil → Freigaben ein.")
        if c.get("secret"):
            return ("Untis lehnt den Schlüssel ab. Benutzer und Schlüssel müssen genau wie in der Freigabe "
                    "stehen (Profil → Freigaben → Anzeigen). Am einfachsten den kompletten QR-Link einfügen.")
        return ("Untis lehnt Benutzername oder Passwort ab. Meldest du dich bei WebUntis über Microsoft bzw. dein "
                "Schulkonto an, gibt es kein Untis-Passwort – nimm dann den Schlüssel aus Profil → Freigaben. "
                "Geprüfte Schulen: " + ", ".join(sorted(tried)) + ".")

    def _person_from_config(self, opener, base):
        for path in ("/api/daytimetable/config", "/api/app/config"):
            try:
                with opener.open(urllib.request.Request(base + path, headers=UA), timeout=12) as r:
                    data = json.loads(r.read() or b"{}")
            except Exception:
                continue
            user = ((data.get("data") or {}).get("loginServiceConfig") or {}).get("user") or {}
            pid = int(user.get("personId") or 0)
            if not pid:
                continue
            ptype = 5
            for p in user.get("persons") or []:
                if p.get("id") == pid:
                    ptype = PERSON_TYPES.get(str(p.get("type", "STUDENT")).upper(), 5)
            return pid, ptype
        return 0, 5

    # ------------------------------------------------------------ Stundenplan
    def _fetch_rpc(self, opener, rpc, pid, ptype, d0, d1):
        fields = ["id", "name", "longname"]
        periods = self._post(opener, rpc, "getTimetable", {"options": {
            "element": {"id": pid, "type": ptype},
            "startDate": int(d0.strftime("%Y%m%d")), "endDate": int(d1.strftime("%Y%m%d")),
            "showLsText": True, "showSubstText": True, "showInfo": True,
            "klasseFields": fields, "roomFields": fields, "subjectFields": fields, "teacherFields": fields,
        }}) or []
        out = []
        for p in periods:
            start, smin = _hhmm(p.get("startTime", 0))
            end, emin = _hhmm(p.get("endTime", 0))
            su = (p.get("su") or [{}])[0]
            ro = p.get("ro") or []
            te = p.get("te") or []
            code = p.get("code", "")
            changed_room = any(r.get("orgid") or r.get("orgname") for r in ro)
            changed_teacher = any(t.get("orgid") or t.get("orgname") for t in te)
            state = "cancelled" if code == "cancelled" else (
                "substitution" if (code == "irregular" or changed_teacher or p.get("substText")) else (
                    "changed" if changed_room else "normal"))
            out.append({
                "id": str(p.get("id", "")), "date": str(p.get("date", "")),
                "start": start, "end": end, "startMin": smin, "endMin": emin,
                "subject": su.get("name", "") or (p.get("lstext") or "—"), "subjectLong": su.get("longname", ""),
                "room": ", ".join(r.get("name", "") for r in ro if r.get("name")),
                "teacher": ", ".join(t.get("name", "") for t in te if t.get("name")),
                "state": state,
                "info": " · ".join(x for x in (p.get("substText"), p.get("info"), p.get("lstext")) if x),
            })
        return out

    def _fetch_rest(self, opener, base, pid, d0, d1):
        """Fallback: dieselbe REST-Schnittstelle, die auch die WebUntis-Weboberfläche nutzt."""
        tok_req = urllib.request.Request(f"{base}/api/token/new", headers=UA)
        with opener.open(tok_req, timeout=12) as r:
            token = r.read().decode().strip().strip('"')
        q = urllib.parse.urlencode({"start": d0.isoformat(), "end": d1.isoformat(), "format": 1,
                                    "resourceType": "STUDENT", "resources": pid, "periodTypes": "",
                                    "timetableType": "MY_TIMETABLE", "layout": "START_TIME"})
        req = urllib.request.Request(f"{base}/api/rest/view/v1/timetable/entries?{q}",
                                     headers={"Authorization": "Bearer " + token, **UA})
        with opener.open(req, timeout=12) as r:
            data = json.loads(r.read() or b"{}")
        out = []
        for day in data.get("days") or []:
            for e in day.get("gridEntries") or []:
                dur = e.get("duration") or {}
                s, en = str(dur.get("start", "")), str(dur.get("end", ""))
                if "T" not in s:
                    continue
                st, et = s.split("T")[1][:5], en.split("T")[1][:5]
                parts = {}
                for k in range(1, 8):
                    for el in e.get(f"position{k}") or []:
                        cur = el.get("current") or {}
                        typ = str(cur.get("type", "")).upper()
                        if typ:
                            parts.setdefault(typ, []).append((cur, el.get("removed")))
                subj = (parts.get("SUBJECT") or [({}, None)])[0][0]
                status = str(e.get("status", "")).upper()
                changed = any(rem for lst in parts.values() for _, rem in lst)
                state = "cancelled" if status in ("CANCELLED", "CANCELED") else (
                    "substitution" if status in ("CHANGED", "SUBSTITUTION", "ADDITIONAL") or changed else "normal")
                out.append({
                    "id": str(e.get("ids", [e.get("id", "")])[0] if e.get("ids") else e.get("id", "")),
                    "date": s.split("T")[0].replace("-", ""),
                    "start": st, "end": et,
                    "startMin": int(st[:2]) * 60 + int(st[3:]), "endMin": int(et[:2]) * 60 + int(et[3:]),
                    "subject": subj.get("shortName", "") or subj.get("displayName", "") or "—",
                    "subjectLong": subj.get("longName", ""),
                    "room": ", ".join(c.get("shortName", "") for c, _ in parts.get("ROOM", []) if c.get("shortName")),
                    "teacher": ", ".join(c.get("shortName", "") for c, _ in parts.get("TEACHER", []) if c.get("shortName")),
                    "state": state,
                    "info": " · ".join(x for x in (e.get("substitutionText"), e.get("lessonInfo"), e.get("lessonText")) if x),
                })
        return out

    # Gruppen-Kennung am Ende eines Fachnamens: "D_G1", "E 2", "BSP-Gr.3", "ENG_A", "Deutsch (Gruppe 1)"
    _GROUP_TAIL = re.compile(
        r"(?:\s*\((?:g|gr|grp|gruppe)?\.?\s*[0-9a-z]{1,2}\)"
        r"|[\s_\-.]*(?:g|gr|grp|gruppe)\.?\s*[0-9]{1,2}"
        r"|(?<=[a-zäöü])[0-9]{1,2}"
        r"|[\s_\-.]+[0-9a-z])$", re.IGNORECASE)

    @classmethod
    def _base_subject(cls, name):
        name = (name or "").strip()
        base = cls._GROUP_TAIL.sub("", name).strip(" _-.")
        return base or name

    @staticmethod
    def _join_unique(values):
        out = []
        for v in values:
            for part in (v or "").split(", "):
                part = part.strip()
                if part and part not in out:
                    out.append(part)
        return ", ".join(out)

    @classmethod
    def _group(cls, lessons):
        """Gleiches Fach zur gleichen Zeit in mehreren Gruppen (z. B. D_G1 / D_G2, E1 / E2)
        zu EINER normalen Stunde zusammenfassen: Räume und Lehrer werden gesammelt."""
        buckets, order = {}, []
        for l in lessons:
            key = (l["date"], l["startMin"], cls._base_subject(l["subject"]).lower())
            if key not in buckets:
                buckets[key] = []
                order.append(key)
            buckets[key].append(l)
        out = []
        for key in order:
            grp = buckets[key]
            if len(grp) == 1:
                out.append(dict(grp[0]))
                continue
            first = grp[0]
            states = [g["state"] for g in grp]
            if all(st == "cancelled" for st in states):
                state = "cancelled"
            elif "substitution" in states:
                state = "substitution"
            elif "cancelled" in states:
                state = "partial"      # nur ein Teil der Gruppen entfällt
            elif "changed" in states:
                state = "changed"
            else:
                state = "normal"
            subjects = {g["subject"] for g in grp}
            longs = {cls._base_subject(g.get("subjectLong", "")) for g in grp if g.get("subjectLong")}
            infos = []
            if "cancelled" in states and state != "cancelled":
                n = states.count("cancelled")
                infos.append(f"{n} von {len(grp)} Gruppen entfallen")
            for g in grp:
                if g.get("info") and g["info"] not in infos:
                    infos.append(g["info"])
            end = max(grp, key=lambda g: g["endMin"])
            ids = sorted({i for g in grp for i in g.get("ids", [g["id"]])})
            live = [g for g in grp if g["state"] != "cancelled"] or grp
            out.append({
                **first,
                "id": "+".join(ids), "ids": ids,
                "end": end["end"], "endMin": end["endMin"],
                "subject": first["subject"] if len(subjects) == 1 else cls._base_subject(first["subject"]),
                "subjectLong": (first.get("subjectLong", "") if len(subjects) == 1
                                else (longs.pop() if len(longs) == 1 else first.get("subjectLong", ""))),
                "room": cls._join_unique(g["room"] for g in live),
                "teacher": cls._join_unique(g["teacher"] for g in live),
                "state": state,
                "info": " · ".join(infos),
                "groups": len(grp),
            })
        return out

    @classmethod
    def _merge(cls, lessons):
        """Gruppen zusammenfassen, dann Doppelstunden (gleiches Fach/Raum/Zustand, direkt hintereinander)."""
        lessons = sorted(cls._group(lessons), key=lambda l: (l["date"], l["startMin"]))
        out = []
        for l in lessons:
            prev = out[-1] if out else None
            if (prev and prev["date"] == l["date"] and prev["subject"] == l["subject"] and prev["room"] == l["room"]
                    and prev["state"] == l["state"] and prev["teacher"] == l["teacher"]
                    and 0 <= l["startMin"] - prev["endMin"] <= 10):
                prev["end"], prev["endMin"] = l["end"], l["endMin"]
                prev["ids"] = prev.get("ids", [prev["id"]]) + l.get("ids", [l["id"]])
                continue
            out.append(dict(l))
        return out

    def _pick_day(self, lessons, now):
        today = now.strftime("%Y%m%d")
        nowmin = now.hour * 60 + now.minute
        by_day = {}
        for l in lessons:
            by_day.setdefault(l["date"], []).append(l)
        for day in sorted(by_day):
            items = by_day[day]
            if day < today:
                continue
            if day == today and not any(l["endMin"] > nowmin for l in items):
                continue   # heute schon vorbei -> nächster Schultag
            return day, items
        return "", []

    @classmethod
    def _week_days(cls, lessons, now):
        """Alle Tage mit Unterricht der Woche (sortiert), für die Wochen-Ansicht."""
        by_day = {}
        for l in lessons:
            by_day.setdefault(l["date"], []).append(l)
        today = now.strftime("%Y%m%d")
        out = []
        for day in sorted(by_day):
            if day < today:
                continue
            out.append({"date": day, "label": cls._label(day, now),
                        "isToday": day == today, "lessons": by_day[day]})
        return out

    @staticmethod
    def _label(day, now):
        if not day:
            return ""
        d = datetime.date(int(day[:4]), int(day[4:6]), int(day[6:]))
        delta = (d - now.date()).days
        if delta == 0:
            return "Heute"
        if delta == 1:
            return "Morgen"
        return f"{WEEKDAYS[d.weekday()]}, {d.day}.{d.month}."

    def fetch(self):
        if not self.configured:
            self._set(configured=False, ok=False, lessons=[], status="")
            return
        now = datetime.datetime.now()
        d0 = now.date()
        d1 = d0 + datetime.timedelta(days=7)
        opener, rpc, base, pid, ptype = self._session()
        try:
            lessons = self._fetch_rpc(opener, rpc, pid, ptype, d0, d1)
        except Exception as e:
            try:
                lessons = self._fetch_rest(opener, base, pid, d0, d1)
            except Exception:
                raise e
        try:
            self._post(opener, rpc, "logout", {})
        except Exception:
            pass
        lessons = self._merge(lessons)
        day, items = self._pick_day(lessons, now)
        self._detect_changes(items)
        self._set(configured=True, ok=True, authFailed=False, status="", date=day, dayLabel=self._label(day, now),
                  isToday=(day == now.strftime("%Y%m%d")), lessons=items,
                  days=self._week_days(lessons, now), updated=time.time() * 1000)

    def _detect_changes(self, items):
        sig = {l["id"]: (l["state"], l["room"], l["teacher"]) for l in items}
        if self.known:
            for l in items:
                old = self.known.get(l["id"])
                if old and old != sig[l["id"]] and l["state"] in ("cancelled", "substitution", "changed", "partial"):
                    what = {"cancelled": "Entfall", "substitution": "Vertretung", "changed": "Raumänderung",
                            "partial": "Teilentfall"}[l["state"]]
                    self.on_event({"summary": f'{what}: {l["subjectLong"] or l["subject"]}',
                                   "body": f'{l["start"]}–{l["end"]}' + (f' · {l["room"]}' if l["room"] else "")
                                           + (f' · {l["info"]}' if l["info"] else "")})
        self.known.update(sig)

    def _loop(self):
        time.sleep(1.5)
        while True:
            try:
                self.fetch()
            except AuthError as e:
                self._set(ok=False, authFailed=True, status=str(e))
            except UntisError as e:
                self._set(ok=False, status=str(e))
            except Exception as e:
                self._set(ok=False, status=f"Untis nicht erreichbar ({e.__class__.__name__})")
            # nach abgelehnter Anmeldung nicht alle 5 Minuten neu probieren (Kontosperre!) –
            # erst wieder nach „Verbinden“ oder „Aktualisieren“
            self.wake.wait(timeout=None if self.auth_failed else 300)
            self.wake.clear()
