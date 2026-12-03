#!/usr/bin/env python3
"""nixrice-center — our own clock / wallpaper / lyrics popup for the ashell bar."""

import datetime as dt
import calendar
import sys
import threading
from pathlib import Path

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
from gi.repository import Gdk, Gio, GLib, Gtk

import services as svc

APP_ID = "dev.nixrice.Center"
MONTHS = (
    "января", "февраля", "марта", "апреля", "мая", "июня",
    "июля", "августа", "сентября", "октября", "ноября", "декабря",
)
MONTHS_NOM = (
    "Январь", "Февраль", "Март", "Апрель", "Май", "Июнь",
    "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь",
)
WEEKDAYS = (
    "понедельник", "вторник", "среда", "четверг",
    "пятница", "суббота", "воскресенье",
)


def async_call(fn, callback):
    """Run fn() off the UI thread, deliver the result (or exception) via GLib."""
    def worker():
        try:
            result = fn()
        except Exception as exc:  # noqa: BLE001 - reported in the UI
            result = exc
        GLib.idle_add(callback, result)

    threading.Thread(target=worker, daemon=True).start()


def clear_box(box):
    child = box.get_first_child()
    while child is not None:
        nxt = child.get_next_sibling()
        box.remove(child)
        child = nxt


def fmt_time(seconds):
    seconds = max(0, int(seconds))
    return f"{seconds // 60}:{seconds % 60:02d}"


class MonthCalendar(Gtk.Box):
    """Compact month grid (Monday-first) with today highlighted."""

    def __init__(self):
        super().__init__(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        today = dt.date.today()
        self.year = today.year
        self.month = today.month

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=4)
        prev_btn = Gtk.Button(label="‹")
        prev_btn.add_css_class("flat")
        prev_btn.add_css_class("calendar-nav")
        prev_btn.connect("clicked", lambda *_: self._shift(-1))
        header.append(prev_btn)

        self.title = Gtk.Label()
        self.title.add_css_class("calendar-title")
        self.title.set_hexpand(True)
        header.append(self.title)

        next_btn = Gtk.Button(label="›")
        next_btn.add_css_class("flat")
        next_btn.add_css_class("calendar-nav")
        next_btn.connect("clicked", lambda *_: self._shift(1))
        header.append(next_btn)
        self.append(header)

        self.grid = Gtk.Grid()
        self.grid.set_column_homogeneous(True)
        self.grid.set_row_homogeneous(True)
        self.grid.set_column_spacing(4)
        self.grid.set_row_spacing(2)
        for column, name in enumerate(("Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс")):
            label = Gtk.Label(label=name)
            label.add_css_class("calendar-head")
            self.grid.attach(label, column, 0, 1, 1)

        self.days = []
        for row in range(6):
            line = []
            for column in range(7):
                label = Gtk.Label()
                label.add_css_class("calendar-day")
                self.grid.attach(label, column, row + 1, 1, 1)
                line.append(label)
            self.days.append(line)
        self.append(self.grid)
        self._render()

    def _shift(self, delta):
        months = self.year * 12 + (self.month - 1) + delta
        self.year, self.month = divmod(months, 12)
        self.month += 1
        self._render()

    def _render(self):
        self.title.set_text(f"{MONTHS_NOM[self.month - 1]} {self.year}")
        weeks = calendar.monthcalendar(self.year, self.month)
        while len(weeks) < 6:
            weeks.append([0] * 7)
        today = dt.date.today()

        for row in range(6):
            for column in range(7):
                label = self.days[row][column]
                day = weeks[row][column]
                label.remove_css_class("today")
                label.remove_css_class("other-month")
                if day == 0:
                    label.set_text("")
                    continue
                label.set_text(str(day))
                if self.year == today.year and self.month == today.month and day == today.day:
                    label.add_css_class("today")


# --------------------------------------------------------------------------
# Tab 1: date, weather, calendar
# --------------------------------------------------------------------------

class DatePage(Gtk.ScrolledWindow):
    def __init__(self):
        super().__init__(
            hscrollbar_policy=Gtk.PolicyType.NEVER,
            vscrollbar_policy=Gtk.PolicyType.AUTOMATIC,
            vexpand=True,
        )
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.set_margin_end(4)

        self.time_label = Gtk.Label()
        self.time_label.add_css_class("clock")
        self.time_label.set_halign(Gtk.Align.START)
        box.append(self.time_label)

        self.date_label = Gtk.Label()
        self.date_label.add_css_class("date")
        self.date_label.set_halign(Gtk.Align.START)
        box.append(self.date_label)

        card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        card.add_css_class("card")

        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        self.weather_icon = Gtk.Label()
        self.weather_icon.add_css_class("weather-icon")
        self.weather_icon.set_valign(Gtk.Align.CENTER)
        row.append(self.weather_icon)

        temp_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=0)
        temp_box.set_valign(Gtk.Align.CENTER)
        self.weather_temp = Gtk.Label()
        self.weather_temp.add_css_class("temp")
        self.weather_temp.set_halign(Gtk.Align.START)
        temp_box.append(self.weather_temp)
        self.weather_desc = Gtk.Label(label="загрузка погоды…")
        self.weather_desc.add_css_class("dim")
        self.weather_desc.set_halign(Gtk.Align.START)
        temp_box.append(self.weather_desc)
        row.append(temp_box)
        card.append(row)

        self.weather_detail = Gtk.Label(label="")
        self.weather_detail.add_css_class("dim")
        self.weather_detail.set_wrap(True)
        self.weather_detail.set_xalign(0)
        card.append(self.weather_detail)

        self.forecast = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=3)
        card.append(self.forecast)
        box.append(card)

        calendar_frame = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        calendar_frame.add_css_class("card")
        self.calendar = MonthCalendar()
        calendar_frame.append(self.calendar)
        box.append(calendar_frame)

        self.set_child(box)
        self._tick()
        GLib.timeout_add(1000, self._tick)
        self._retry_pending = False
        self._load_weather()
        GLib.timeout_add_seconds(900, self._weather_timer)

    def set_active(self, active):
        if active:
            self._load_weather()

    def _tick(self):
        now = dt.datetime.now()
        self.time_label.set_text(now.strftime("%H:%M:%S"))
        self.date_label.set_text(
            f"{WEEKDAYS[now.weekday()]}, {now.day} {MONTHS[now.month - 1]} {now.year}"
        )
        return True

    def _weather_timer(self):
        self._load_weather()
        return True

    def _retry_weather(self):
        self._retry_pending = False
        self._load_weather()
        return False

    def _load_weather(self):
        async_call(svc.fetch_weather, self._weather_ready)

    def _weather_ready(self, data):
        if isinstance(data, Exception):
            self.weather_temp.set_text("—")
            self.weather_desc.set_text("погода недоступна")
            self.weather_detail.set_text(str(data)[:120])
            if not self._retry_pending:
                self._retry_pending = True
                GLib.timeout_add_seconds(60, self._retry_weather)
            return

        self._retry_pending = False
        self.weather_icon.set_text(data["emoji"])
        self.weather_temp.set_text(f'{data["temp"]:+d}°')
        self.weather_desc.set_text(f'{data["desc"]} · {data["city"]}')
        self.weather_detail.set_text(
            f'ощущается {data["feels"]:+d}° · влажность {data["humidity"]}% · '
            f'ветер {data["wind"]} км/ч'
        )

        clear_box(self.forecast)
        for day in data["days"][1:]:
            line = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            name = Gtk.Label(label=day["name"])
            name.set_size_request(70, -1)
            name.set_xalign(0)
            line.append(name)
            emoji = Gtk.Label(label=day["emoji"])
            emoji.set_size_request(26, -1)
            line.append(emoji)
            desc = Gtk.Label(label=day["desc"])
            desc.add_css_class("dim")
            desc.set_xalign(0)
            desc.set_hexpand(True)
            line.append(desc)
            temps = Gtk.Label(label=f'{day["max"]:+d}° / {day["min"]:+d}°')
            temps.set_xalign(1)
            line.append(temps)
            self.forecast.append(line)


# --------------------------------------------------------------------------
# Tab 2: wallpapers
# --------------------------------------------------------------------------

class WallpapersPage(Gtk.ScrolledWindow):
    def __init__(self):
        super().__init__(
            hscrollbar_policy=Gtk.PolicyType.NEVER,
            vscrollbar_policy=Gtk.PolicyType.AUTOMATIC,
            vexpand=True,
        )
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_margin_end(4)

        self.preview = Gtk.Picture()
        self.preview.set_content_fit(Gtk.ContentFit.COVER)
        self.preview.set_can_shrink(True)
        self.preview.set_size_request(400, 210)
        self.preview.add_css_class("preview")
        box.append(self.preview)

        self.name_label = Gtk.Label(label="обои не заданы")
        self.name_label.add_css_class("dim")
        self.name_label.set_halign(Gtk.Align.START)
        box.append(self.name_label)

        last = Gtk.Label(label="Последние")
        last.add_css_class("section")
        last.set_halign(Gtk.Align.START)
        box.append(last)

        self.thumbs = Gtk.FlowBox()
        self.thumbs.set_max_children_per_line(3)
        self.thumbs.set_min_children_per_line(3)
        self.thumbs.set_selection_mode(Gtk.SelectionMode.NONE)
        self.thumbs.set_homogeneous(True)
        self.thumbs.set_row_spacing(8)
        self.thumbs.set_column_spacing(8)
        box.append(self.thumbs)

        actions = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        open_btn = Gtk.Button(label="Открыть папку")
        open_btn.connect("clicked", self._open_folder)
        actions.append(open_btn)
        refresh_btn = Gtk.Button(label="Обновить")
        refresh_btn.connect("clicked", lambda *_: self.refresh())
        actions.append(refresh_btn)
        box.append(actions)

        self.status = Gtk.Label(label="")
        self.status.add_css_class("dim")
        self.status.set_halign(Gtk.Align.START)
        self.status.set_wrap(True)
        box.append(self.status)

        self.set_child(box)
        self.refresh()

    def set_active(self, active):
        if active:
            self.refresh()

    def refresh(self):
        path = svc.current_wallpaper()
        preview = svc.preview_for(path)
        if preview:
            self.preview.set_filename(preview)
        self.name_label.set_text(Path(path).name if path else "обои не заданы")

        clear_box(self.thumbs)
        for item in svc.read_history(5):
            thumb = svc.preview_for(item)
            if not thumb:
                continue
            button = Gtk.Button()
            button.add_css_class("thumb")
            button.set_tooltip_text(Path(item).name)
            picture = Gtk.Picture()
            picture.set_filename(thumb)
            picture.set_content_fit(Gtk.ContentFit.COVER)
            picture.set_can_shrink(True)
            picture.set_size_request(112, 63)
            button.set_child(picture)
            button.connect("clicked", self._apply, item)
            self.thumbs.append(button)

    def _open_folder(self, *_):
        if svc.open_wallpaper_folder():
            self.status.set_text("Открыл папку с обоями")
        else:
            self.status.set_text("Не получилось открыть папку")

    def _apply(self, _button, path):
        self.status.set_text(f"Применяю {Path(path).name}…")
        async_call(lambda: svc.apply_wallpaper(path), self._applied)

    def _applied(self, result):
        ok, error = result if isinstance(result, tuple) else (False, str(result))
        if ok:
            self.status.set_text("Готово: обои и палитра обновлены")
            GLib.timeout_add(1500, self._refresh_later)
        else:
            self.status.set_text(f"Ошибка: {error}")

    def _refresh_later(self):
        self.refresh()
        return False


# --------------------------------------------------------------------------
# Tab 3: music and lyrics
# --------------------------------------------------------------------------

class MusicPage(Gtk.ScrolledWindow):
    def __init__(self):
        super().__init__(
            hscrollbar_policy=Gtk.PolicyType.NEVER,
            vscrollbar_policy=Gtk.PolicyType.AUTOMATIC,
            vexpand=True,
        )
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        box.set_margin_end(4)

        self.art = Gtk.Stack()
        self.art.add_css_class("card")
        self.art.set_size_request(190, 190)
        self.art.set_halign(Gtk.Align.CENTER)

        self.cover = Gtk.Picture()
        self.cover.set_content_fit(Gtk.ContentFit.COVER)
        self.cover.set_can_shrink(True)
        self.cover.set_size_request(170, 170)
        self.art.add_named(self.cover, "cover")

        empty = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        empty.set_valign(Gtk.Align.CENTER)
        empty.set_halign(Gtk.Align.CENTER)
        icon = Gtk.Image.new_from_icon_name("audio-x-generic-symbolic")
        icon.set_pixel_size(72)
        icon.add_css_class("dim")
        empty.append(icon)
        self.art.add_named(empty, "empty")
        self.art.set_visible_child_name("empty")
        box.append(self.art)

        self.title_label = Gtk.Label(label="Ничего не играет")
        self.title_label.add_css_class("track")
        self.title_label.set_wrap(True)
        self.title_label.set_justify(Gtk.Justification.CENTER)
        self.title_label.set_max_width_chars(38)
        box.append(self.title_label)

        self.artist_label = Gtk.Label(label="spotifast · firefox · любой MPRIS")
        self.artist_label.add_css_class("dim")
        self.artist_label.set_halign(Gtk.Align.CENTER)
        self.artist_label.set_wrap(True)
        box.append(self.artist_label)

        self.album_label = Gtk.Label(label="")
        self.album_label.add_css_class("dim")
        self.album_label.set_halign(Gtk.Align.CENTER)
        box.append(self.album_label)

        self.progress = Gtk.ProgressBar()
        self.progress.set_show_text(False)
        box.append(self.progress)

        self.times = Gtk.Label(label="")
        self.times.add_css_class("dim")
        self.times.set_halign(Gtk.Align.CENTER)
        box.append(self.times)

        controls = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=18)
        controls.set_halign(Gtk.Align.CENTER)
        controls.append(self._control("media-skip-backward-symbolic", "Previous"))
        self.play_button = self._control("media-playback-start-symbolic", "PlayPause")
        self.play_button.set_size_request(52, 52)
        controls.append(self.play_button)
        controls.append(self._control("media-skip-forward-symbolic", "Next"))
        box.append(controls)

        lyrics_card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        lyrics_card.add_css_class("card")
        self.lyrics_scroll = Gtk.ScrolledWindow()
        self.lyrics_scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        self.lyrics_scroll.set_min_content_height(230)
        self.lyrics_scroll.set_vexpand(True)
        self.lyrics_label = Gtk.Label(label="Запусти музыку — текст подтянется сам")
        self.lyrics_label.set_wrap(True)
        self.lyrics_label.set_xalign(0)
        self.lyrics_label.set_yalign(0)
        self.lyrics_label.set_selectable(True)
        self.lyrics_label.add_css_class("lyrics")
        self.lyrics_scroll.set_child(self.lyrics_label)
        lyrics_card.append(self.lyrics_scroll)
        box.append(lyrics_card)

        self.set_child(box)

        self._active = False
        self._media_state = None
        self._track_key = None
        self._pending_key = None
        self._synced = []
        self._plain = ""
        self._lyrics_index = -1
        self._lyrics_kind = None
        self._art_url = ""
        self._position = 0.0
        self._length = 0.0
        GLib.timeout_add(1000, self._poll_timer)

    def _control(self, icon, action):
        button = Gtk.Button.new_from_icon_name(icon)
        button.add_css_class("circular")
        button.set_size_request(42, 42)
        button.connect("clicked", lambda *_: self._act(action))
        return button

    def set_active(self, active):
        self._active = active
        if active:
            self._poll_now()

    def _poll_timer(self):
        if self._active:
            self._poll_now()
        return True

    def _act(self, action):
        svc.media_action(action)
        GLib.timeout_add(180, self._poll_later)

    def _poll_later(self):
        self._poll_now()
        return False

    def _poll_now(self):
        media = svc.get_media()
        if media is None:
            if self._media_state != "empty":
                self._show_empty()
                self._media_state = "empty"
            return

        self._media_state = "playing"
        self._position = media["position"]
        self._length = media["length"]

        self.title_label.set_text(media["title"])
        self.artist_label.set_text(media["artist"])
        self.album_label.set_text(media["album"])

        if media["status"] == "Playing":
            self.play_button.set_icon_name("media-playback-pause-symbolic")
        else:
            self.play_button.set_icon_name("media-playback-start-symbolic")

        if self._length > 0:
            self.progress.set_fraction(min(1.0, self._position / self._length))
            self.times.set_text(f"{fmt_time(self._position)} / {fmt_time(self._length)}")
        else:
            self.progress.set_fraction(0)
            self.times.set_text("")

        if media["art"] != self._art_url:
            self._art_url = media["art"]
            if media["art"]:
                async_call(lambda url=media["art"]: svc.local_cover(url), self._cover_ready)

        key = (media["artist"], media["title"], media["album"], int(self._length))
        if key != self._track_key:
            self._track_key = key
            self._pending_key = key
            self._synced = []
            self._plain = ""
            self._lyrics_index = -1
            self._lyrics_kind = None
            self.lyrics_label.set_text("Ищу текст…")
            async_call(
                lambda: svc.lyrics_for(
                    media["artist"], media["title"], media["album"], self._length
                ),
                lambda result, track=key: self._lyrics_ready(track, result),
            )
        else:
            self._render_lyrics()

    def _cover_ready(self, path):
        if isinstance(path, Exception) or not path:
            return
        if self._art_url and path:
            self.cover.set_filename(path)
            self.art.set_visible_child_name("cover")

    def _lyrics_ready(self, track, result):
        if track != self._track_key:
            return
        if isinstance(result, Exception):
            self.lyrics_label.set_text("Не удалось получить текст")
            return
        if not result:
            self._synced = []
            self._plain = ""
            self._lyrics_kind = "none"
            self.lyrics_label.set_text("Текст не найден")
            return

        self._synced = result.get("synced") or []
        self._plain = result.get("plain") or ""
        self._lyrics_kind = "synced" if self._synced else ("plain" if self._plain else "none")
        self._lyrics_index = -1

        if self._lyrics_kind == "none":
            if result.get("instrumental"):
                self.lyrics_label.set_text("Инструментал")
            else:
                self.lyrics_label.set_text("Текст не найден")
        elif self._lyrics_kind == "plain":
            self.lyrics_label.set_text(self._plain)
        else:
            self._render_lyrics()

    def _render_lyrics(self):
        if self._lyrics_kind != "synced" or not self._synced:
            return
        index = 0
        for i, (stamp, _text) in enumerate(self._synced):
            if stamp <= self._position:
                index = i
            else:
                break
        if index == self._lyrics_index:
            return

        lines = []
        for i, (_stamp, text) in enumerate(self._synced):
            escaped = GLib.markup_escape_text(text) or " "
            if i == index:
                lines.append(f"<b>▶ {escaped}</b>")
            else:
                lines.append(escaped)
        self.lyrics_label.set_markup("\n".join(lines))
        self._lyrics_index = index
        self._scroll_lyrics(index)

    def _scroll_lyrics(self, index):
        total = max(1, len(self._synced) - 1)
        adjustment = self.lyrics_scroll.get_vadjustment()
        span = max(0.0, adjustment.get_upper() - adjustment.get_page_size())
        adjustment.set_value(span * index / total)

    def _show_empty(self):
        self.title_label.set_text("Ничего не играет")
        self.artist_label.set_text("spotifast · firefox · любой MPRIS")
        self.album_label.set_text("")
        self.progress.set_fraction(0)
        self.times.set_text("")
        self.art.set_visible_child_name("empty")
        self.play_button.set_icon_name("media-playback-start-symbolic")
        self.lyrics_label.set_text("Запусти музыку — текст подтянется сам")
        self._track_key = None
        self._pending_key = None
        self._synced = []
        self._plain = ""
        self._lyrics_kind = None
        self._lyrics_index = -1
        self._art_url = ""


# --------------------------------------------------------------------------
# Window and application
# --------------------------------------------------------------------------

class CenterWindow(Gtk.ApplicationWindow):
    def __init__(self, app, tab):
        super().__init__(application=app)
        self.set_title("nixrice-center")
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_default_size(470, 700)
        self.set_size_request(470, 700)
        self.add_css_class("center-window")

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        outer.add_css_class("center-root")

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        brand = Gtk.Label(label="nixrice")
        brand.add_css_class("brand")
        brand.set_halign(Gtk.Align.START)
        header.append(brand)
        spacer = Gtk.Box()
        spacer.set_hexpand(True)
        header.append(spacer)
        close = Gtk.Button.new_from_icon_name("window-close-symbolic")
        close.add_css_class("flat")
        close.set_tooltip_text("Закрыть (Esc)")
        close.connect("clicked", lambda *_: self.close())
        header.append(close)
        outer.append(header)

        self.stack = Gtk.Stack()
        self.stack.set_transition_type(Gtk.StackTransitionType.CROSSFADE)
        self.stack.set_transition_duration(120)
        self.stack.set_vexpand(True)

        self.date_page = DatePage()
        self.wallpaper_page = WallpapersPage()
        self.music_page = MusicPage()
        self.stack.add_titled(self.date_page, "date", "Дата")
        self.stack.add_titled(self.wallpaper_page, "wallpapers", "Обои")
        self.stack.add_titled(self.music_page, "music", "Музыка")
        self.stack.set_visible_child_name(tab if tab in ("date", "wallpapers", "music") else "date")

        switcher = Gtk.StackSwitcher()
        switcher.set_stack(self.stack)
        switcher.set_halign(Gtk.Align.CENTER)
        outer.append(switcher)
        outer.append(self.stack)
        self.set_child(outer)

        self.stack.connect("notify::visible-child", self._page_changed)
        self._page_changed()

        keys = Gtk.EventControllerKey()
        keys.connect("key-pressed", self._on_key)
        self.add_controller(keys)

    def _on_key(self, _controller, keyval, _keycode, _state):
        if keyval == Gdk.KEY_Escape:
            self.close()
            return True
        return False

    def _page_changed(self, *_):
        current = self.stack.get_visible_child_name()
        self.date_page.set_active(current == "date")
        self.wallpaper_page.set_active(current == "wallpapers")
        self.music_page.set_active(current == "music")


class CenterApp(Gtk.Application):
    def __init__(self):
        super().__init__(
            application_id=APP_ID,
            flags=Gio.ApplicationFlags.HANDLES_COMMAND_LINE,
        )
        self.window = None

    def do_startup(self):
        Gtk.Application.do_startup(self)
        provider = Gtk.CssProvider()
        provider.load_from_path(str(Path(__file__).with_name("style.css")))
        display = Gdk.Display.get_default()
        if display is not None:
            Gtk.StyleContext.add_provider_for_display(
                display, provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
            )

    def do_activate(self):
        self._toggle("date")

    def do_command_line(self, command_line):
        args = command_line.get_arguments()
        tab = "date"
        if "--tab" in args:
            index = args.index("--tab")
            if index + 1 < len(args):
                tab = args[index + 1]
        self._toggle(tab)
        return 0

    def _toggle(self, tab):
        if self.window is not None and self.window.get_visible():
            self.window.close()
            self.window = None
            return
        self.window = CenterWindow(self, tab)
        self.window.present()


def main():
    app = CenterApp()
    app.run(sys.argv)


if __name__ == "__main__":
    main()
