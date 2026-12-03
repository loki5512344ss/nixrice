"""Data sources for nixrice-center: weather, lyrics, MPRIS, wallpaper state.

Everything here is plain Python + PyGObject and never touches GTK widgets, so
it can be called from worker threads. The UI marshals results back with
GLib.idle_add (see main.async_call).
"""

import datetime as dt
import hashlib
import json
import re
import shutil
import subprocess
import time
import urllib.parse
import urllib.request
from pathlib import Path

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

HOME = Path.home()
CACHE = HOME / ".cache/nixrice-center"
COVERS = CACHE / "covers"
POSTERS = HOME / ".cache/wallpaper-posters"
WALLPAPER_DIR = HOME / "Pictures/Wallpapers"
HISTORY = HOME / ".cache/wallpaper-history"
CURRENT = HOME / ".cache/wallpaper-current"
CURRENT_VIDEO = HOME / ".cache/wallpaper-current-video"

CITY = "Rawicz"
UA = {"User-Agent": "nixrice-center/0.1 (+https://github.com/loki5512344ss/nixrice)"}

IMAGE_EXT = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif"}
VIDEO_EXT = {".mp4", ".webm", ".mkv", ".mov"}

WEEKDAYS = ("пн", "вт", "ср", "чт", "пт", "сб", "вс")

# WMO weather codes -> (emoji, russian description)
WMO = {
    0: ("☀️", "ясно"),
    1: ("🌤️", "преимущественно ясно"),
    2: ("⛅", "переменная облачность"),
    3: ("☁️", "пасмурно"),
    45: ("🌫️", "туман"),
    48: ("🌫️", "изморозь"),
    51: ("🌦️", "слабая морось"),
    53: ("🌦️", "морось"),
    55: ("🌧️", "сильная морось"),
    56: ("🌧️", "ледяная морось"),
    57: ("🌧️", "ледяная морось"),
    61: ("🌦️", "слабый дождь"),
    63: ("🌧️", "дождь"),
    65: ("🌧️", "сильный дождь"),
    66: ("🌧️", "ледяной дождь"),
    67: ("🌧️", "ледяной дождь"),
    71: ("🌨️", "слабый снег"),
    73: ("🌨️", "снег"),
    75: ("❄️", "сильный снег"),
    77: ("🌨️", "снежные зёрна"),
    80: ("🌦️", "ливень"),
    81: ("🌧️", "ливень"),
    82: ("⛈️", "сильный ливень"),
    85: ("🌨️", "снегопад"),
    86: ("🌨️", "сильный снегопад"),
    95: ("⛈️", "гроза"),
    96: ("⛈️", "гроза с градом"),
    99: ("⛈️", "гроза с градом"),
}


def _get_json(url, timeout=15):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.load(resp)


# --------------------------------------------------------------------------
# weather
# --------------------------------------------------------------------------

def geocode(city=CITY):
    CACHE.mkdir(parents=True, exist_ok=True)
    cache = CACHE / "geo.json"
    try:
        data = json.loads(cache.read_text())
        if data.get("city") == city and time.time() - data.get("ts", 0) < 30 * 86400:
            return data["lat"], data["lon"], data["label"]
    except (OSError, ValueError, KeyError):
        pass

    url = "https://geocoding-api.open-meteo.com/v1/search?" + urllib.parse.urlencode(
        {"name": city, "count": 1, "language": "ru", "format": "json"}
    )
    results = (_get_json(url).get("results") or [])
    if not results:
        raise RuntimeError(f"город не найден: {city}")
    hit = results[0]
    lat, lon = hit["latitude"], hit["longitude"]
    label = hit.get("name") or city
    try:
        cache.write_text(json.dumps(
            {"city": city, "lat": lat, "lon": lon, "label": label, "ts": time.time()}
        ))
    except OSError:
        pass
    return lat, lon, label


def fetch_weather():
    lat, lon, label = geocode()
    url = "https://api.open-meteo.com/v1/forecast?" + urllib.parse.urlencode({
        "latitude": lat,
        "longitude": lon,
        "current": "temperature_2m,relative_humidity_2m,apparent_temperature,"
                   "weather_code,wind_speed_10m",
        "daily": "weather_code,temperature_2m_max,temperature_2m_min",
        "timezone": "auto",
        "forecast_days": 4,
    })
    data = _get_json(url)
    cur = data["current"]
    daily = data["daily"]
    emoji, desc = WMO.get(int(cur["weather_code"]), ("🌡️", "погода"))

    today = dt.date.today()
    days = []
    for i, day in enumerate(daily["time"]):
        date = dt.date.fromisoformat(day)
        day_emoji, day_desc = WMO.get(int(daily["weather_code"][i]), ("🌡️", ""))
        if date == today:
            name = "Сегодня"
        elif date == today + dt.timedelta(days=1):
            name = "Завтра"
        else:
            name = WEEKDAYS[date.weekday()]
        days.append({
            "name": name,
            "emoji": day_emoji,
            "desc": day_desc,
            "max": round(daily["temperature_2m_max"][i]),
            "min": round(daily["temperature_2m_min"][i]),
        })

    return {
        "city": label,
        "temp": round(cur["temperature_2m"]),
        "feels": round(cur["apparent_temperature"]),
        "humidity": int(cur["relative_humidity_2m"]),
        "wind": round(cur["wind_speed_10m"]),
        "emoji": emoji,
        "desc": desc,
        "days": days,
    }


# --------------------------------------------------------------------------
# lyrics (lrclib.net, no key)
# --------------------------------------------------------------------------

LRC_RE = re.compile(r"\[(\d+):(\d+(?:[.:]\d+)?)\]")
_LYRICS_CACHE = {}


def parse_lrc(text):
    lines = []
    for raw in text.splitlines():
        stamps = LRC_RE.findall(raw)
        if not stamps:
            continue
        content = LRC_RE.sub("", raw).strip()
        for minutes, seconds in stamps:
            lines.append((int(minutes) * 60 + float(seconds.replace(":", ".")), content))
    lines.sort(key=lambda item: item[0])
    return lines


def lyrics_for(artist, title, album="", duration=None):
    """Return {'synced': [(t, text)], 'plain': str} or None."""
    key = (artist, title, album, int(duration or 0))
    if key in _LYRICS_CACHE:
        return _LYRICS_CACHE[key]

    params = {"artist_name": artist, "track_name": title}
    if album:
        params["album_name"] = album
    if duration:
        params["duration"] = int(duration)

    data = None
    try:
        data = _get_json("https://lrclib.net/api/get?" + urllib.parse.urlencode(params))
    except Exception:
        data = None

    if not data or not (data.get("syncedLyrics") or data.get("plainLyrics")):
        try:
            hits = _get_json("https://lrclib.net/api/search?" + urllib.parse.urlencode(
                {"q": f"{artist} {title}"}
            ))
            if isinstance(hits, list) and hits:
                data = next((h for h in hits if h.get("syncedLyrics")), hits[0])
        except Exception:
            data = None

    if not data:
        result = None
    else:
        result = {
            "synced": parse_lrc(data.get("syncedLyrics") or ""),
            "plain": (data.get("plainLyrics") or "").strip(),
            "instrumental": bool(data.get("instrumental")),
        }

    if len(_LYRICS_CACHE) > 32:
        _LYRICS_CACHE.clear()
    _LYRICS_CACHE[key] = result
    return result


# --------------------------------------------------------------------------
# MPRIS via the session bus (spotifast, firefox, anything)
# --------------------------------------------------------------------------

MPRIS_PREFIX = "org.mpris.MediaPlayer2."
MPRIS_PATH = "/org/mpris/MediaPlayer2"
PLAYER_IFACE = "org.mpris.MediaPlayer2.Player"


def _bus():
    return Gio.bus_get_sync(Gio.BusType.SESSION, None)


def _players(bus):
    reply = bus.call_sync(
        "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus",
        "ListNames", None, GLib.VariantType.new("(as)"),
        Gio.DBusCallFlags.NONE, 1500, None,
    )
    names = [n for n in reply.unpack()[0] if n.startswith(MPRIS_PREFIX)]
    names.sort(key=lambda n: (0 if "spotifast" in n.lower() else 1, n))
    return names


def _call(bus, name, method, params=None, reply_type=None):
    return bus.call_sync(
        name, MPRIS_PATH, PLAYER_IFACE, method, params, reply_type,
        Gio.DBusCallFlags.NONE, 1500, None,
    )


def get_media():
    """Current player state or None. Cheap enough to poll once a second."""
    try:
        bus = _bus()
        players = _players(bus)
        if not players:
            return None
        name = players[0]
        props_reply = bus.call_sync(
            name, MPRIS_PATH, "org.freedesktop.DBus.Properties", "GetAll",
            GLib.Variant("(s)", (PLAYER_IFACE,)), GLib.VariantType.new("(a{sv})"),
            Gio.DBusCallFlags.NONE, 1500, None,
        )
        props = props_reply.unpack()[0]
        meta = props.get("Metadata") or {}

        artists = meta.get("xesam:artist") or []
        if isinstance(artists, (list, tuple)):
            artist = ", ".join(str(a) for a in artists)
        else:
            artist = str(artists)

        try:
            pos_reply = bus.call_sync(
                name, MPRIS_PATH, "org.freedesktop.DBus.Properties", "Get",
                GLib.Variant("(ss)", (PLAYER_IFACE, "Position")),
                GLib.VariantType.new("(v)"),
                Gio.DBusCallFlags.NONE, 1500, None,
            )
            position = int(pos_reply.unpack()[0])
        except Exception:
            position = 0

        length = int(meta.get("mpris:length") or 0)
        return {
            "player": name,
            "status": props.get("PlaybackStatus") or "Stopped",
            "title": meta.get("xesam:title") or "Без названия",
            "artist": artist or "Неизвестный исполнитель",
            "album": meta.get("xesam:album") or "",
            "length": length / 1e6 if length > 0 else 0.0,
            "position": max(0, position) / 1e6,
            "art": meta.get("mpris:artUrl") or "",
        }
    except Exception:
        return None


def media_action(action):
    """action: PlayPause | Next | Previous | Stop | Play | Pause."""
    try:
        bus = _bus()
        players = _players(bus)
        if not players:
            return False
        _call(bus, players[0], action)
        return True
    except Exception:
        return False


def local_cover(url):
    """Turn mpris:artUrl into a local file (Spotify serves https URLs)."""
    if not url:
        return None
    if url.startswith("file://"):
        path = urllib.parse.unquote(url[7:])
        return path if Path(path).is_file() else None
    if not url.startswith(("http://", "https://")):
        return None

    COVERS.mkdir(parents=True, exist_ok=True)
    dest = COVERS / (hashlib.sha1(url.encode()).hexdigest()[:20] + ".img")
    if dest.is_file() and dest.stat().st_size > 0:
        return str(dest)
    try:
        req = urllib.request.Request(url, headers=UA)
        with urllib.request.urlopen(req, timeout=15) as resp, dest.open("wb") as out:
            shutil.copyfileobj(resp, out)
        return str(dest)
    except Exception:
        return None


# --------------------------------------------------------------------------
# wallpapers
# --------------------------------------------------------------------------

def _ext(path):
    return Path(path).suffix.lower()


def read_history(limit=5):
    seen = []
    try:
        for line in HISTORY.read_text().splitlines():
            path = line.strip()
            if path and path not in seen and Path(path).is_file():
                seen.append(path)
    except OSError:
        pass
    if seen:
        return seen[:limit]

    # no history yet: show the newest files from the wallpaper folder
    try:
        files = [
            p for p in WALLPAPER_DIR.iterdir()
            if p.is_file() and (_ext(p) in IMAGE_EXT or _ext(p) in VIDEO_EXT)
        ]
        files.sort(key=lambda p: p.stat().st_mtime, reverse=True)
        return [str(p) for p in files[:limit]]
    except OSError:
        return []


def current_wallpaper():
    for marker in (CURRENT, CURRENT_VIDEO):
        try:
            path = marker.read_text().strip()
        except OSError:
            continue
        if path and Path(path).is_file():
            return path
    return None


def preview_for(path):
    """Still image for a wallpaper; videos get a cached first-frame poster."""
    if not path or not Path(path).is_file():
        return None
    if _ext(path) not in VIDEO_EXT:
        return path

    poster = POSTERS / (Path(path).name + ".png")
    if poster.is_file():
        return str(poster)
    POSTERS.mkdir(parents=True, exist_ok=True)
    try:
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y",
             "-i", path, "-frames:v", "1", str(poster)],
            timeout=25, check=True,
        )
        return str(poster) if poster.is_file() else None
    except (OSError, subprocess.SubprocessError):
        return None


def apply_wallpaper(path):
    """Run the fish `wallpaper` function (image + video + matugen)."""
    if not path or not Path(path).is_file():
        return False, "файл не найден"

    quoted = path.replace("\\", "\\\\").replace("'", "\\'")
    errors = []
    try:
        done = subprocess.run(
            ["fish", "-c", f"wallpaper '{quoted}'"],
            capture_output=True, text=True, timeout=90,
        )
        if done.returncode == 0:
            return True, ""
        errors.append((done.stderr or done.stdout).strip())
    except (OSError, subprocess.SubprocessError) as exc:
        errors.append(str(exc))

    if shutil.which("wallpaper"):
        try:
            done = subprocess.run(
                ["wallpaper", path], capture_output=True, text=True, timeout=90
            )
            if done.returncode == 0:
                return True, ""
            errors.append((done.stderr or done.stdout).strip())
        except (OSError, subprocess.SubprocessError) as exc:
            errors.append(str(exc))

    try:
        subprocess.run(["awww", "img", path], capture_output=True, timeout=20, check=True)
        return True, ""
    except (OSError, subprocess.SubprocessError) as exc:
        errors.append(str(exc))

    message = next((e for e in reversed(errors) if e), "не удалось применить обои")
    return False, message


def open_wallpaper_folder():
    try:
        WALLPAPER_DIR.mkdir(parents=True, exist_ok=True)
        Gio.AppInfo.launch_default_for_uri(WALLPAPER_DIR.as_uri(), None)
        return True
    except Exception:
        return False
