"""Wetter über Open-Meteo (kostenlos, kein API-Key) + Luftqualität."""
import datetime
import json

from PySide6.QtCore import QObject, Property, QTimer, QUrl, QUrlQuery, Signal, Slot
from PySide6.QtNetwork import QNetworkAccessManager, QNetworkReply, QNetworkRequest

WMO_DE = {
    0: "Klar", 1: "Überwiegend klar", 2: "Teilweise bewölkt", 3: "Bedeckt",
    45: "Nebel", 48: "Reifnebel",
    51: "Leichter Niesel", 53: "Niesel", 55: "Starker Niesel",
    56: "Gefrierender Niesel", 57: "Gefrierender Niesel",
    61: "Leichter Regen", 63: "Regen", 65: "Starker Regen",
    66: "Gefrierender Regen", 67: "Gefrierender Regen",
    71: "Leichter Schnee", 73: "Schnee", 75: "Starker Schnee", 77: "Schneegriesel",
    80: "Regenschauer", 81: "Regenschauer", 82: "Heftige Schauer",
    85: "Schneeschauer", 86: "Schneeschauer",
    95: "Gewitter", 96: "Gewitter mit Hagel", 99: "Gewitter mit Hagel",
}
DAYS = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
RAIN_CODES = {61, 63, 65, 66, 67, 80, 81, 82}
SNOW_CODES = {66, 67, 71, 73, 75, 77, 85, 86}


def _hm(iso):
    try:
        return str(iso)[11:16]
    except Exception:
        return ""


def _num(v, default=0.0):
    try:
        return float(v)
    except Exception:
        return default


class Weather(QObject):
    changed = Signal()
    searchChanged = Signal()

    def __init__(self, settings, parent=None):
        super().__init__(parent)
        self.settings = settings
        self.nam = QNetworkAccessManager(self)
        self._data = {"ok": False}
        self._results = []
        self._key = None
        self._search_reply = None
        self._aqi = {}
        self._aqi_key = None

        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh)
        self.timer.start(15 * 60 * 1000)
        settings.changed.connect(self._maybe_refresh)
        QTimer.singleShot(400, self.refresh)

    # ---------------------------------------------------------------- props
    def _get_data(self):
        return self._data

    data = Property("QVariantMap", _get_data, notify=changed)

    def _get_results(self):
        return self._results

    searchResults = Property("QVariantList", _get_results, notify=searchChanged)

    # ---------------------------------------------------------------- logic
    def _city(self):
        c = self.settings.get("city") or {}
        return {
            "name": c.get("name", "Wien"),
            "lat": float(c.get("lat", 48.2085)),
            "lon": float(c.get("lon", 16.3721)),
        }

    def _maybe_refresh(self):
        c = self._city()
        if (c["lat"], c["lon"]) != self._key:
            self.refresh()

    @Slot()
    def refresh(self):
        c = self._city()
        self._key = (c["lat"], c["lon"])
        q = QUrlQuery()
        q.addQueryItem("latitude", f"{c['lat']:.4f}")
        q.addQueryItem("longitude", f"{c['lon']:.4f}")
        q.addQueryItem("current", "temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m")
        q.addQueryItem("hourly", "temperature_2m,apparent_temperature,precipitation_probability,weather_code,wind_speed_10m,wind_gusts_10m,is_day")
        q.addQueryItem("daily", "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max,wind_speed_10m_max")
        q.addQueryItem("timezone", "auto")
        q.addQueryItem("forecast_days", "5")
        url = QUrl("https://api.open-meteo.com/v1/forecast")
        url.setQuery(q)
        req = QNetworkRequest(url)
        req.setTransferTimeout(15000)
        reply = self.nam.get(req)
        reply.finished.connect(lambda r=reply, city=c: self._on_weather(r, city))
        self._aqi = {}
        self._request_aqi(c)

    def _request_aqi(self, city):
        self._aqi_key = (city["lat"], city["lon"])
        q = QUrlQuery()
        q.addQueryItem("latitude", f"{city['lat']:.4f}")
        q.addQueryItem("longitude", f"{city['lon']:.4f}")
        q.addQueryItem("current", "us_aqi,european_aqi,pm2_5,pm10")
        q.addQueryItem("timezone", "auto")
        url = QUrl("https://air-quality-api.open-meteo.com/v1/air-quality")
        url.setQuery(q)
        req = QNetworkRequest(url)
        req.setTransferTimeout(15000)
        reply = self.nam.get(req)
        reply.finished.connect(lambda r=reply, city=city: self._on_aqi(r, city))

    @staticmethod
    def _aqi_label(v):
        try:
            v = float(v)
        except Exception:
            return ""
        if v <= 50:
            return "Gut"
        if v <= 100:
            return "Moderat"
        if v <= 150:
            return "Schädlich für sensible Gruppen"
        if v <= 200:
            return "Schädlich"
        if v <= 300:
            return "Sehr schädlich"
        return "Gefährlich"

    def _on_aqi(self, reply, city):
        try:
            if reply.error() != QNetworkReply.NetworkError.NoError:
                return
            j = json.loads(bytes(reply.readAll()).decode("utf-8"))
            cur = j.get("current") or {}
            us = _num(cur.get("us_aqi"), -1)
            if us < 0:
                return
            if (city["lat"], city["lon"]) != self._key:
                return
            self._aqi_key = (city["lat"], city["lon"])
            self._aqi = {
                "aqi": round(us),
                "aqiLabel": self._aqi_label(us),
                "europeanAqi": round(_num(cur.get("european_aqi"), -1)),
                "pm25": round(_num(cur.get("pm2_5"), -1), 1),
                "pm10": round(_num(cur.get("pm10"), -1), 1),
            }
            if self._data.get("ok") and self._aqi_key == self._key:
                self._data.update(self._aqi)
                self.changed.emit()
        except Exception as e:
            print("[weather] AQI:", e)
        finally:
            reply.deleteLater()

    def _hour_index(self, times, cur_time):
        cur_hour = str(cur_time or "")[:13]
        for i, t in enumerate(times):
            if str(t)[:13] >= cur_hour:
                return i
        return max(0, len(times) - 1)

    @staticmethod
    def _col(h, name):
        return h.get(name) or []

    def _parse_hours(self, h, idx, count=6):
        times = self._col(h, "time")
        temp = self._col(h, "temperature_2m")
        feels = self._col(h, "apparent_temperature")
        prob = self._col(h, "precipitation_probability")
        code = self._col(h, "weather_code")
        wind = self._col(h, "wind_speed_10m")
        gust = self._col(h, "wind_gusts_10m")
        isday = self._col(h, "is_day")
        out = []
        for i in range(idx, min(idx + count, len(times))):
            try:
                dt = datetime.datetime.fromisoformat(str(times[i]))
                label = dt.strftime("%H:%M")
            except Exception:
                label = str(times[i])[11:16]
            out.append({
                "time": label,
                "temp": round(_num(temp[i] if i < len(temp) else None)),
                "feels": round(_num(feels[i] if i < len(feels) else None)),
                "precip": int(_num(prob[i] if i < len(prob) else 0)),
                "code": int(_num(code[i] if i < len(code) else 3)),
                "wind": round(_num(wind[i] if i < len(wind) else 0)),
                "gust": round(_num(gust[i] if i < len(gust) else 0)),
                "isDay": bool(isday[i]) if i < len(isday) else True,
            })
        return out

    @staticmethod
    def _max(vals):
        vals = [float(v) for v in vals if v is not None]
        return max(vals) if vals else 0.0

    @staticmethod
    def _min(vals):
        vals = [float(v) for v in vals if v is not None]
        return min(vals) if vals else 0.0

    def _warnings(self, cur_code, h, daily):
        times = self._col(h, "time")
        n = min(24, len(times))

        def vals(name):
            src = self._col(h, name)
            return [src[i] if i < len(src) else None for i in range(n)]

        codes = [int(_num(v, 3)) for v in vals("weather_code")]
        prob = [v if v is not None else 0 for v in vals("precipitation_probability")]
        gust = [v if v is not None else 0 for v in vals("wind_gusts_10m")]
        wind = [v if v is not None else 0 for v in vals("wind_speed_10m")]
        feels = vals("apparent_temperature")

        max_prob = self._max(prob)
        max_gust = self._max(gust)
        max_wind = self._max(wind)
        max_feels = self._max(feels)
        min_feels = self._min(feels)

        uv = []
        try:
            uvv = daily.get("uv_index_max") or []
            uv = [float(v) for v in uvv if v is not None]
        except Exception:
            uv = []
        uv_max = max(uv) if uv else 0.0

        out = []
        if cur_code >= 95 or any(c >= 95 for c in codes):
            out.append({"icon": "thunder", "text": "Gewitter möglich", "level": "danger"})
        if max_prob >= 70 and any(c in RAIN_CODES for c in codes):
            out.append({"icon": "rain", "text": "Starkregen möglich", "level": "danger"})
        elif max_prob >= 50 and any(c in RAIN_CODES for c in codes):
            out.append({"icon": "rain", "text": "Regen wahrscheinlich", "level": "warn"})
        if max_gust >= 90 or max_wind >= 70:
            out.append({"icon": "wind", "text": "Sturmböen", "level": "danger"})
        elif max_gust >= 70 or max_wind >= 55:
            out.append({"icon": "wind", "text": "Starker Wind", "level": "warn"})
        if any(c in SNOW_CODES for c in codes):
            out.append({"icon": "snow", "text": "Schnee oder Glatteis", "level": "warn"})
        if max_feels >= 35:
            out.append({"icon": "temp", "text": "Hitzewarnung", "level": "danger"})
        elif min_feels <= -10:
            out.append({"icon": "temp", "text": "Kältewarnung", "level": "warn"})
        if uv_max >= 11:
            out.append({"icon": "sun", "text": "Extreme UV-Strahlung", "level": "danger"})
        elif uv_max >= 8:
            out.append({"icon": "sun", "text": "Hohe UV-Strahlung", "level": "warn"})
        return out[:5]

    def _on_weather(self, reply, city):
        try:
            if reply.error() != QNetworkReply.NetworkError.NoError:
                raise RuntimeError(reply.errorString())
            j = json.loads(bytes(reply.readAll()).decode("utf-8"))
            cur = j["current"]
            d = j["daily"]
            h = j.get("hourly") or {}
            code = int(cur.get("weather_code", 3))
            idx = self._hour_index(self._col(h, "time"), cur.get("time"))
            hours = self._parse_hours(h, idx, 6)
            h24 = {k: (v[idx:idx + 24] if isinstance(v, list) else v) for k, v in h.items()}

            sunrise = _hm((d.get("sunrise") or [""])[0])
            sunset = _hm((d.get("sunset") or [""])[0])
            uvv = d.get("uv_index_max") or []
            uv = round(_num(uvv[0] if uvv else None, -1), 1) if uvv else None
            if uv is not None and uv < 0:
                uv = None

            daily = []
            for i, day in enumerate(d.get("time", [])[:5]):
                dt = datetime.date.fromisoformat(day)
                pp = d.get("precipitation_probability_max") or []
                wm = d.get("wind_speed_10m_max") or []
                daily.append({
                    "day": "Heute" if i == 0 else DAYS[dt.weekday()],
                    "code": int(d["weather_code"][i]),
                    "max": round(float(d["temperature_2m_max"][i])),
                    "min": round(float(d["temperature_2m_min"][i])),
                    "precip": int(_num(pp[i] if i < len(pp) else None)),
                    "wind": round(_num(wm[i] if i < len(wm) else None)),
                })
            self._data = {
                "ok": True,
                "city": city["name"],
                "temp": round(float(cur.get("temperature_2m", 0))),
                "feels": round(float(cur.get("apparent_temperature", 0))),
                "humidity": round(float(cur.get("relative_humidity_2m", 0))),
                "wind": round(float(cur.get("wind_speed_10m", 0))),
                "code": code,
                "isDay": bool(cur.get("is_day", 1)),
                "condition": WMO_DE.get(code, "—"),
                "daily": daily,
                "hours": hours,
                "sunrise": sunrise,
                "sunset": sunset,
                "uv": uv,
                "warnings": self._warnings(code, h24, d),
            }
            if self._aqi_key == self._key and self._aqi:
                self._data.update(self._aqi)
            self.changed.emit()
        except Exception as e:
            print("[weather] Fehler:", e)
            if not self._data.get("ok"):
                self._data = {"ok": False, "city": city["name"]}
                self.changed.emit()
            QTimer.singleShot(60 * 1000, self.refresh)  # z.B. Netzwerk beim Boot noch nicht da
        finally:
            reply.deleteLater()

    @Slot(str)
    def searchCity(self, text):
        text = text.strip()
        if len(text) < 2:
            self._results = []
            self.searchChanged.emit()
            return
        if self._search_reply is not None:
            try:
                self._search_reply.abort()
            except RuntimeError:
                pass
        q = QUrlQuery()
        q.addQueryItem("name", text)
        q.addQueryItem("count", "6")
        q.addQueryItem("language", "de")
        q.addQueryItem("format", "json")
        url = QUrl("https://geocoding-api.open-meteo.com/v1/search")
        url.setQuery(q)
        reply = self.nam.get(QNetworkRequest(url))
        self._search_reply = reply
        reply.finished.connect(lambda r=reply: self._on_search(r))

    def _on_search(self, reply):
        try:
            if reply.error() != QNetworkReply.NetworkError.NoError:
                return
            j = json.loads(bytes(reply.readAll()).decode("utf-8"))
            self._results = [
                {
                    "name": r.get("name", ""),
                    "region": r.get("admin1", "") or "",
                    "country": r.get("country", "") or "",
                    "lat": float(r.get("latitude", 0)),
                    "lon": float(r.get("longitude", 0)),
                }
                for r in j.get("results", []) or []
            ]
            self.searchChanged.emit()
        except Exception as e:
            print("[weather] Suche:", e)
        finally:
            if self._search_reply is reply:
                self._search_reply = None
            reply.deleteLater()

    @Slot()
    def clearSearch(self):
        self._results = []
        self.searchChanged.emit()
