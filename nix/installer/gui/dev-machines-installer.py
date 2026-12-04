#!/usr/bin/env python3
"""Dev Machines installer: the graphical front end of dm-install.

Asks the questions in a GNOME-style window (GTK 4 + libadwaita), then runs
`sudo dm-install --answers FILE` and shows its progress. Hardware and disks
come from `dm-install --detect`. Runs full screen in the cage kiosk on the
installer USB (nix/installer/iso.nix); the text wizard is the fallback.
"""

import json
import os
import re
import subprocess
import sys
import tempfile
import threading

import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Gdk", "4.0")
gi.require_version("Adw", "1")
from gi.repository import Adw, Gdk, Gio, GLib, Gtk  # noqa: E402

APP_ID = "io.github.shpeedle.DevMachinesInstaller"

# GNOME's accent colors (also used by Dux Shell's matching themes)
ACCENTS = [
    ("blue", "#3584e4"), ("teal", "#2190a4"), ("green", "#3a944a"), ("yellow", "#c88800"),
    ("orange", "#ed5b00"), ("red", "#e62d42"), ("pink", "#d56199"), ("purple", "#9141ac"),
]

def load_tools():
    """The tool catalog (nix/modules/tools.json), shared with the NixOS module."""
    path = os.environ.get("DM_TOOLS") or os.path.join(os.path.dirname(__file__), "../../modules/tools.json")
    try:
        with open(path) as f:
            return json.load(f)
    except OSError:
        return {"tools": [], "presets": [], "default": []}


CATALOG = load_tools()

# Flathub apps offered on the Apps page: (ID, name, what it is)
FLATHUB = [
    ("com.google.Chrome", "Google Chrome", "Web browser"),
    ("com.brave.Browser", "Brave", "Web browser"),
    ("org.chromium.Chromium", "Chromium", "Web browser"),
    ("com.visualstudio.code", "Visual Studio Code", "Code editor"),
    ("io.dbeaver.DBeaverCommunity", "DBeaver", "Database tool"),
    ("io.podman_desktop.PodmanDesktop", "Podman Desktop", "Containers"),
    ("com.slack.Slack", "Slack", "Team chat"),
    ("com.discordapp.Discord", "Discord", "Chat and voice"),
    ("org.mozilla.Thunderbird", "Thunderbird", "Email"),
    ("com.spotify.Client", "Spotify", "Music"),
    ("org.videolan.VLC", "VLC", "Video player"),
    ("com.obsproject.Studio", "OBS Studio", "Recording and streaming"),
    ("org.gimp.GIMP", "GIMP", "Image editor"),
    ("md.obsidian.Obsidian", "Obsidian", "Notes"),
    ("com.bitwarden.desktop", "Bitwarden", "Password manager"),
]

KEYBOARDS = [
    ("us", "English (US)"), ("gb", "English (UK)"), ("ca", "Canadian"), ("de", "German"),
    ("fr", "French"), ("es", "Spanish"), ("latam", "Spanish (Latin America)"), ("it", "Italian"),
    ("pt", "Portuguese"), ("br", "Portuguese (Brazil)"), ("nl", "Dutch"), ("se", "Swedish"),
    ("no", "Norwegian"), ("dk", "Danish"), ("fi", "Finnish"), ("pl", "Polish"),
    ("ch", "Swiss"), ("jp", "Japanese"),
]

USERNAME_RE = re.compile(r"^[a-z_][a-z0-9_-]{0,31}$")
HOSTNAME_RE = re.compile(r"^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$")
ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")

CSS = """
.swatch { min-width: 44px; min-height: 44px; padding: 0; border-radius: 9999px; }
.swatch:checked { outline: 3px solid @window_fg_color; outline-offset: 3px; }
.hero-title { font-size: 2.2em; font-weight: 800; }
.log { font-family: monospace; font-size: 0.85em; }
.step-label { font-size: 0.9em; }
.small-pill { padding: 4px 14px; min-height: 0; }
""" + "".join(f".swatch-{n} {{ background: {c}; }}\n" for n, c in ACCENTS)


def sh(*cmd, timeout=None):
    """Run a command; return (exit code, stdout, stderr)."""
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except (OSError, subprocess.TimeoutExpired) as e:
        return 1, "", str(e)


def in_thread(work, done=None):
    """Run work() in a thread, then done(result) on the GTK main loop."""
    def run():
        result = work()
        if done:
            GLib.idle_add(lambda: (done(result), False)[1])
    threading.Thread(target=run, daemon=True).start()


def online():
    return sh("curl", "-fsS", "--max-time", "6", "https://cache.nixos.org/nix-cache-info", timeout=10)[0] == 0


def group(title=None, description=None):
    g = Adw.PreferencesGroup()
    if title:
        g.set_title(title)
    if description:
        g.set_description(description)
    return g


def page_of(*groups):
    p = Adw.PreferencesPage()
    for g in groups:
        p.add(g)
    return p


class Page:
    """One step of the wizard."""
    title = ""
    next_label = "Next"
    destructive = False
    show_nav = True

    def __init__(self, win):
        self.win = win
        self.widget = self.build()

    def build(self):
        raise NotImplementedError

    def can_next(self):
        return True

    def enter(self):
        pass

    def changed(self, *_):
        self.win.update_nav()


class Welcome(Page):
    title = "Welcome"
    next_label = "Get Started"

    def build(self):
        hw = self.win.hw
        status = Adw.StatusPage(icon_name="computer-symbolic", title="Dev Machines",
                                description=f"NixOS {hw.get('release', '')} with GNOME (PaperWM) and niri, "
                                            "set up with your tools, apps and theme.\n"
                                            "This erases the disk you choose.")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        g = group("This computer")
        g.add(Adw.ActionRow(title="Laptop" if hw.get("laptop") else "Desktop",
                            subtitle="On battery: plug in the charger" if hw.get("onBattery") else ""))
        for gpu in hw.get("gpus", []):
            row = Adw.ActionRow(title=GLib.markup_escape_text(gpu), subtitle="Graphics")
            row.set_title_lines(2)
            g.add(row)
        if hw.get("nvidia"):
            g.add(Adw.ActionRow(title="NVIDIA driver",
                                subtitle="Installed, with PRIME: the NVIDIA card wakes only for games and nvidia-offload"
                                if hw.get("prime") else "Installed"))
        if hw.get("nvidiaOld"):
            g.add(Adw.ActionRow(title="Older NVIDIA card",
                                subtitle="Uses the open-source nouveau driver: fine for the desktop, slow for games"))
        box.append(g)
        if not hw.get("uefi", True):
            box.append(Adw.Banner(title="This computer started the USB in legacy BIOS mode. "
                                        "Turn on UEFI boot in its firmware settings and start again.",
                                  revealed=True))
        clamp = Adw.Clamp(maximum_size=600, child=box)
        status.set_child(clamp)
        scroll = Gtk.ScrolledWindow(child=status, vexpand=True)
        return scroll

    def can_next(self):
        return self.win.hw.get("uefi", True)


class Network(Page):
    title = "Internet"

    def build(self):
        self.connected = False
        self.status = Adw.StatusPage(icon_name="network-wireless-symbolic", title="Connect to the Internet",
                                     description="The install downloads its packages.")
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        self.state_row = Adw.ActionRow(title="Checking the connection…")
        self.state_icon = Gtk.Image(icon_name="content-loading-symbolic")
        self.state_row.add_prefix(self.state_icon)
        top = group()
        top.add(self.state_row)
        box.append(top)

        self.wifi = group("Wi-Fi networks")
        refresh = Gtk.Button(icon_name="view-refresh-symbolic", valign=Gtk.Align.CENTER,
                             tooltip_text="Scan again")
        refresh.add_css_class("flat")
        refresh.connect("clicked", lambda *_: self.scan(rescan=True))
        self.wifi.set_header_suffix(refresh)
        self.scanning = False
        self.rows = [Adw.ActionRow(title="Looking for networks…")]
        self.wifi.add(self.rows[0])
        box.append(self.wifi)
        box.append(Gtk.Label(label="No Wi-Fi? Plug in a network cable, or connect a phone by USB and turn on "
                                   "USB tethering.", wrap=True, css_classes=["dim-label"]))
        self.status.set_child(Adw.Clamp(maximum_size=600, child=box))
        GLib.timeout_add_seconds(4, self.poll)
        return Gtk.ScrolledWindow(child=self.status, vexpand=True)

    def enter(self):
        self.check()
        self.scan()

    def can_next(self):
        return self.connected

    def poll(self):
        if self.win.current() is self:
            self.check()
            self.scan()
        return True

    def check(self):
        def done(ok):
            self.connected = ok
            self.state_row.set_title("Connected to the Internet" if ok else "Not connected")
            self.state_icon.set_from_icon_name("object-select-symbolic" if ok else "network-offline-symbolic")
            self.changed()
        in_thread(online, done)

    def scan(self, rescan=False):
        if self.scanning:
            return
        self.scanning = True

        def work():
            code, out, _ = sh("nmcli", "-t", "-f", "IN-USE,SIGNAL,SECURITY,SSID", "device", "wifi", "list",
                              "--rescan", "yes" if rescan else "auto", timeout=30)
            nets = {}
            for line in out.splitlines():
                parts = re.split(r"(?<!\\):", line, maxsplit=3)
                if len(parts) != 4 or not parts[3]:
                    continue
                inuse, signal, security, ssid = parts
                ssid = ssid.replace("\\:", ":")
                sig = int(signal or 0)
                active = inuse == "*" or nets.get(ssid, {}).get("active", False)
                if ssid not in nets or sig > nets[ssid]["signal"]:
                    nets[ssid] = {"ssid": ssid, "signal": sig, "secure": security not in ("", "--")}
                nets[ssid]["active"] = active
            return code, sorted(nets.values(), key=lambda n: (not n["active"], -n["signal"]))

        in_thread(work, self.show_networks)

    def show_networks(self, result):
        self.scanning = False
        code, nets = result
        for r in self.rows:
            self.wifi.remove(r)
        self.rows = []
        if not nets:
            row = Adw.ActionRow(title="No Wi-Fi networks found" if code == 0 else "No Wi-Fi adapter found")
            self.rows.append(row)
            self.wifi.add(row)
            return
        for n in nets:
            level = "excellent" if n["signal"] > 75 else "good" if n["signal"] > 50 else \
                "ok" if n["signal"] > 25 else "weak"
            row = Adw.ActionRow(title=GLib.markup_escape_text(n["ssid"]),
                                subtitle="Connected" if n["active"] else "", activatable=not n["active"])
            row.add_prefix(Gtk.Image(icon_name=f"network-wireless-signal-{level}-symbolic"))
            if n["secure"]:
                row.add_suffix(Gtk.Image(icon_name="channel-secure-symbolic"))
            row.connect("activated", lambda _r, n=n: self.join(n))
            self.rows.append(row)
            self.wifi.add(row)

    def join(self, net):
        if not net["secure"]:
            self.connect_to(net["ssid"], None)
            return
        dialog = Adw.AlertDialog(heading=f"Join “{net['ssid']}”", body="Enter the Wi-Fi password.")
        entry = Gtk.PasswordEntry(show_peek_icon=True, activates_default=True)
        dialog.set_extra_child(entry)
        dialog.add_response("cancel", "Cancel")
        dialog.add_response("join", "Join")
        dialog.set_response_appearance("join", Adw.ResponseAppearance.SUGGESTED)
        dialog.set_default_response("join")
        dialog.set_close_response("cancel")
        dialog.set_response_enabled("join", False)  # WPA passwords are 8+ characters
        entry.connect("changed", lambda e: dialog.set_response_enabled("join", len(e.get_text()) >= 8))
        dialog.connect("response", lambda _d, r: r == "join" and self.connect_to(net["ssid"], entry.get_text()))
        dialog.present(self.win)
        dialog.set_focus(entry)

    def connect_to(self, ssid, password):
        self.state_row.set_title(f"Connecting to {ssid}…")
        cmd = ["nmcli", "device", "wifi", "connect", ssid] + (["password", password] if password else [])

        def done(result):
            code, _, err = result
            if code != 0:
                # Drop the saved network a failed join leaves, so the next try starts clean
                in_thread(lambda: sh("nmcli", "connection", "delete", "id", ssid, timeout=15))
                self.win.toast(f"Couldn't connect to {ssid}. Check the password and try again.")
            self.check()
            self.scan()
        in_thread(lambda: sh(*cmd, timeout=60), done)


class You(Page):
    title = "About You"

    def build(self):
        self.auto_user = self.auto_host = True
        self._setting = 0
        g = group("Your account")
        self.name = Adw.EntryRow(title="Your name")
        self.user = Adw.EntryRow(title="Username (for logging in)")
        self.pw = Adw.PasswordEntryRow(title="Password")
        self.pw2 = Adw.PasswordEntryRow(title="Password again")
        for r in (self.name, self.user, self.pw, self.pw2):
            g.add(r)
        h = group("This computer")
        self.host = Adw.EntryRow(title="Computer name")
        h.add(self.host)
        self.name.connect("changed", self.on_name)
        self.user.connect("changed", self.on_user)
        self.host.connect("changed", self.on_host)
        for r in (self.pw, self.pw2):
            r.connect("changed", self.changed)
        return page_of(g, h)

    def kind(self):
        return "laptop" if self.win.hw.get("laptop") else "desktop"

    def on_name(self, *_):
        if self.auto_user:
            first = self.name.get_text().strip().split(" ")[0].lower()
            self._set(self.user, re.sub(r"[^a-z0-9_-]", "", first))
        self.changed()

    def on_user(self, *_):
        if not self._setting:
            self.auto_user = False
        if self.auto_host:
            self._set(self.host, f"{self.user.get_text() or 'my'}-{self.kind()}")
        self.mark(self.user, self.username_ok())
        self.changed()

    def on_host(self, *_):
        if not self._setting:
            self.auto_host = False
        self.mark(self.host, bool(HOSTNAME_RE.match(self.host.get_text())))
        self.changed()

    def _set(self, row, text):
        self._setting += 1
        row.set_text(text)
        self._setting -= 1

    @staticmethod
    def mark(row, ok):
        (row.remove_css_class if ok or not row.get_text() else row.add_css_class)("error")

    def username_ok(self):
        u = self.user.get_text()
        return bool(USERNAME_RE.match(u)) and u not in ("root", "nixos", "nobody")

    def passwords_ok(self):
        ok = self.pw.get_text() == self.pw2.get_text()
        (self.pw2.remove_css_class if ok or not self.pw2.get_text() else self.pw2.add_css_class)("error")
        return bool(self.pw.get_text()) and ok

    def can_next(self):
        return bool(self.name.get_text().strip()) and self.username_ok() and self.passwords_ok() \
            and bool(HOSTNAME_RE.match(self.host.get_text()))


class Region(Page):
    title = "Region"

    def build(self):
        code, out, _ = sh("timedatectl", "list-timezones")
        self.zones = out.split() if code == 0 and out.strip() else ["America/Denver", "UTC"]
        g = group("Time and keyboard")
        self.tz = Adw.ComboRow(title="Time zone", model=Gtk.StringList.new(self.zones), enable_search=True)
        self.tz.set_expression(Gtk.PropertyExpression.new(Gtk.StringObject, None, "string"))
        if "America/Denver" in self.zones:
            self.tz.set_selected(self.zones.index("America/Denver"))
        self.kb = Adw.ComboRow(title="Keyboard layout", model=Gtk.StringList.new([n for _, n in KEYBOARDS]))
        g.add(self.tz)
        g.add(self.kb)
        return page_of(g)

    def values(self):
        return self.zones[self.tz.get_selected()], KEYBOARDS[self.kb.get_selected()][0]


class Look(Page):
    title = "Desktop and Look"

    def build(self):
        d = group("Desktops", "Install one or both, and pick at the login screen (gear icon).")
        self.gnome = Adw.SwitchRow(title="GNOME", subtitle="With PaperWM: windows side by side on a scrolling strip",
                                   active=True)
        self.niri = Adw.SwitchRow(title="niri", subtitle="Scrolling tiling, with the Dux Shell bar and launcher",
                                  active=True)
        for r in (self.gnome, self.niri):
            r.connect("notify::active", self.changed)
            d.add(r)

        a = group("Accent color")
        swatches = Gtk.Box(spacing=16, halign=Gtk.Align.START, margin_top=6, margin_bottom=6, margin_start=6)
        self.accent = "blue"
        first = None
        for name, _ in ACCENTS:
            b = Gtk.ToggleButton(tooltip_text=name.title(), css_classes=["swatch", f"swatch-{name}"],
                                 halign=Gtk.Align.CENTER, valign=Gtk.Align.CENTER)
            if first:
                b.set_group(first)
            else:
                first = b
            b.set_active(name == "blue")
            b.connect("toggled", lambda btn, n=name: btn.get_active() and self.pick_accent(n))
            swatches.append(b)
        a.add(swatches)

        s = group("Style")
        self.style = Adw.ToggleGroup(homogeneous=True)
        for name, label in (("dark", "Dark"), ("light", "Light")):
            self.style.add(Adw.Toggle(name=name, label=label))
        self.style.set_active_name("dark")
        self.style.connect("notify::active-name", lambda *_: self.win.set_dark(self.dark()))
        s.add(self.style)
        return page_of(d, a, s)

    def pick_accent(self, name):
        self.accent = name
        self.win.set_accent(name)

    def dark(self):
        return self.style.get_active_name() != "light"

    def can_next(self):
        return self.gnome.get_active() or self.niri.get_active()


class Tools(Page):
    title = "Tools"

    def build(self):
        quick = group("Pick what you need", "Only what you pick downloads. Add more any time in the "
                                            "Dev Machines app: it only fetches the new tool.")
        wrap = Adw.WrapBox(child_spacing=8, line_spacing=8, margin_top=4)
        for preset in CATALOG["presets"]:
            b = Gtk.Button(label=f"+ {preset['name']}", css_classes=["pill", "small-pill"],
                           tooltip_text=", ".join(self.name_of(k) for k in preset["tools"]))
            b.connect("clicked", lambda _b, p=preset: self.add(p["tools"]))
            wrap.append(b)
        clear = Gtk.Button(label="Clear", css_classes=["pill", "small-pill", "flat"])
        clear.connect("clicked", lambda *_: self.clear())
        wrap.append(clear)
        quick.add(wrap)

        groups = [quick]
        self.rows = {}
        for tool in CATALOG["tools"]:
            if not groups[-1].get_title() == tool["group"]:
                groups.append(group(tool["group"]))
            row = Adw.SwitchRow(title=tool["name"], subtitle=GLib.markup_escape_text(tool["description"]),
                                active=tool["key"] in CATALOG["default"])
            self.rows[tool["key"]] = row
            groups[-1].add(row)
        return page_of(*groups)

    @staticmethod
    def name_of(key):
        return next((t["name"] for t in CATALOG["tools"] if t["key"] == key), key)

    def add(self, keys):
        for k in keys:
            if k in self.rows:
                self.rows[k].set_active(True)

    def clear(self):
        for r in self.rows.values():
            r.set_active(False)

    def values(self):
        return [k for k, r in self.rows.items() if r.get_active()]


class Apps(Page):
    title = "Apps"

    def build(self):
        b = group("Web browser", "Installed with the system. Other browsers are below, from Flathub.")
        self.firefox = Adw.SwitchRow(title="Firefox", subtitle="Web browser", active=True)
        b.add(self.firefox)
        g = group("Apps from Flathub", "Installed in the background after the first start; they appear in the "
                                       "app menu when ready. Find more any time in GNOME Software.")
        self.rows = {}
        for app_id, name, what in FLATHUB:
            row = Adw.SwitchRow(title=name, subtitle=what)
            self.rows[app_id] = row
            g.add(row)
        return page_of(b, g)

    def values(self):
        return [i for i, r in self.rows.items() if r.get_active()]

    def browsers(self):
        return ["firefox"] if self.firefox.get_active() else []


class Disk(Page):
    title = "Disk"

    def build(self):
        disks = self.win.hw.get("disks", [])
        g = group("Install on", "Everything on this disk is erased.")
        self.choice = None
        first = None
        for d in disks:
            check = Gtk.CheckButton()
            if first:
                check.set_group(first)
            else:
                first = check
            row = Adw.ActionRow(title=GLib.markup_escape_text(d["model"] or d["name"]),
                                subtitle=f"{d['size']}  ·  {d['name']}" if d["model"] else d["size"])
            row.add_prefix(check)
            row.add_suffix(Gtk.Image(icon_name="drive-harddisk-symbolic"))
            row.set_activatable_widget(check)
            check.connect("toggled", lambda c, d=d: c.get_active() and self.pick(d))
            g.add(row)
        if not disks:
            g.add(Adw.ActionRow(title="No disk found to install on"))
        elif len(disks) == 1:
            first.set_active(True)

        e = group("Encryption", "Protects your files if the computer is lost or stolen. "
                                "You type the disk password every time it starts.")
        self.encrypt = Adw.SwitchRow(title="Encrypt the disk", active=bool(self.win.hw.get("laptop")))
        self.pp = Adw.PasswordEntryRow(title="Disk password (at least 8 characters)")
        self.pp2 = Adw.PasswordEntryRow(title="Disk password again")
        for r in (self.encrypt, self.pp, self.pp2):
            e.add(r)
        self.encrypt.connect("notify::active", self.on_encrypt)
        self.pp.connect("changed", self.changed)
        self.pp2.connect("changed", self.changed)
        self.on_encrypt()
        return page_of(g, e)

    def pick(self, d):
        self.choice = d
        self.changed()

    def on_encrypt(self, *_):
        on = self.encrypt.get_active()
        self.pp.set_visible(on)
        self.pp2.set_visible(on)
        self.changed()

    def can_next(self):
        if not self.choice:
            return False
        if self.encrypt.get_active():
            same = self.pp.get_text() == self.pp2.get_text()
            (self.pp2.remove_css_class if same or not self.pp2.get_text() else self.pp2.add_css_class)("error")
            return len(self.pp.get_text()) >= 8 and same
        return True


class Summary(Page):
    title = "Ready to Install"
    next_label = "Erase Disk and Install"
    destructive = True

    def build(self):
        self.box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.page = None
        return self.box

    def enter(self):
        w = self.win
        if self.page:
            self.box.remove(self.page)
        you, region, look, tools, apps, disk = (w.pages[k] for k in ("you", "region", "look", "tools", "apps", "disk"))
        tz, kb = region.values()
        tool_names = [Tools.name_of(k) for k in tools.values()]
        app_names = (["Firefox"] if apps.browsers() else []) + [n for i, n, _ in FLATHUB if i in apps.values()]
        g = group("Summary")
        rows = [
            ("You", f"{you.name.get_text().strip()} ({you.user.get_text()})"),
            ("Computer", you.host.get_text()),
            ("Region", f"{tz}, keyboard: {dict(KEYBOARDS)[kb]}"),
            ("Desktops", ", ".join(n for n, on in (("GNOME", look.gnome.get_active()),
                                                   ("niri", look.niri.get_active())) if on)),
            ("Look", f"{look.accent.title()}, {'dark' if look.dark() else 'light'}"),
            ("Tools", ", ".join(tool_names) or "None"),
            ("Apps", ", ".join(app_names) or "None"),
        ]
        for title, value in rows:
            row = Adw.ActionRow(title=title, subtitle=GLib.markup_escape_text(value))
            row.set_subtitle_lines(3)
            g.add(row)
        d = disk.choice
        warn = group("Disk")
        row = Adw.ActionRow(title=GLib.markup_escape_text(f"{d['model'] or d['name']} ({d['size']})"),
                            subtitle=f"{d['name']} is erased" + (", then encrypted" if disk.encrypt.get_active() else ""))
        row.add_prefix(Gtk.Image(icon_name="dialog-warning-symbolic"))
        warn.add(row)
        self.page = page_of(g, warn)
        self.page.set_vexpand(True)
        self.box.append(self.page)

    def answers(self):
        w = self.win
        you, region, look, tools, apps, disk = (w.pages[k] for k in ("you", "region", "look", "tools", "apps", "disk"))
        tz, kb = region.values()
        return {
            "disk": disk.choice["name"],
            "encrypt": disk.encrypt.get_active(),
            "diskPassphrase": disk.pp.get_text() if disk.encrypt.get_active() else "",
            "password": you.pw.get_text(),
            "settings": {
                "user": {"name": you.user.get_text(), "fullName": you.name.get_text().strip()},
                "hostName": you.host.get_text(),
                "timeZone": tz,
                "keyboardLayout": kb,
                "desktops": {"gnome": look.gnome.get_active(), "niri": look.niri.get_active()},
                "tools": tools.values(),
                "apps": {"browsers": apps.browsers()},
                "flatpaks": apps.values(),
                "theme": {"accent": look.accent, "dark": look.dark()},
            },
        }


class Install(Page):
    title = "Installing"
    show_nav = False

    def build(self):
        self.started = False
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18, margin_top=48, margin_bottom=24,
                      margin_start=24, margin_end=24)
        self.heading = Gtk.Label(label="Installing", css_classes=["title-1"])
        self.step = Gtk.Label(label="Starting…", css_classes=["dim-label", "step-label"], wrap=True)
        self.bar = Gtk.ProgressBar(show_text=False)
        self.buffer = Gtk.TextBuffer()
        view = Gtk.TextView(buffer=self.buffer, editable=False, monospace=True, cursor_visible=False,
                            wrap_mode=Gtk.WrapMode.CHAR, css_classes=["log"],
                            top_margin=8, bottom_margin=8, left_margin=8, right_margin=8)
        self.scroll = Gtk.ScrolledWindow(child=view, vexpand=True, min_content_height=260)
        expander = Gtk.Expander(label="Details", child=self.scroll)
        for wdg in (self.heading, self.step, self.bar, expander):
            box.append(wdg)
        box.append(Gtk.Label(label="This takes a while: several gigabytes download. Keep the computer plugged in.",
                             css_classes=["dim-label"], wrap=True))
        return Adw.Clamp(maximum_size=760, child=box)

    def enter(self):
        if self.started:
            return
        self.started = True
        self.total = 0
        self.copied = 0
        self.phase_base, self.phase_span = 0.0, 0.05
        answers = self.win.pages["summary"].answers()
        fd, path = tempfile.mkstemp(prefix="dm-answers-", suffix=".json")
        with os.fdopen(fd, "w") as f:
            json.dump(answers, f)
        cmd = ["sudo"]
        if os.environ.get("DM_FLAKE"):
            cmd += ["env", f"DM_FLAKE={os.environ['DM_FLAKE']}"]
        cmd += ["dm-install", "--answers", path]
        threading.Thread(target=self.run, args=(cmd, path), daemon=True).start()

    def run(self, cmd, path):
        try:
            proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
            for line in proc.stdout:
                GLib.idle_add(self.line, ANSI_RE.sub("", line.rstrip("\n")))
            code = proc.wait()
        except OSError as e:
            GLib.idle_add(self.line, str(e))
            code = 1
        finally:
            os.unlink(path)  # holds the passwords
        GLib.idle_add(self.win.install_finished, code == 0, self.buffer)

    PHASES = [("== Preparing", 0.02, 0.04, "Preparing the disk"),
              ("== Writing", 0.06, 0.04, "Writing this computer's settings"),
              ("== Installing", 0.10, 0.86, "Downloading and installing")]

    def line(self, text):
        end = self.buffer.get_end_iter()
        self.buffer.insert(end, text + "\n")
        adj = self.scroll.get_vadjustment()
        GLib.idle_add(lambda: (adj.set_value(adj.get_upper()), False)[1])
        for marker, base, span, label in self.PHASES:
            if text.startswith(marker):
                self.phase_base, self.phase_span = base, span
                self.total = self.copied = 0
                self.step.set_label(label)
                self.bar.set_fraction(base)
                return False
        m = re.search(r"these (\d+) paths will be fetched", text)
        if m:
            self.total += int(m.group(1))
        if text.startswith("copying path"):
            self.copied += 1
            if self.total:
                frac = min(self.copied / self.total, 1.0)
                self.bar.set_fraction(self.phase_base + self.phase_span * frac)
                self.step.set_label(f"Downloading packages: {self.copied} of {self.total}")
        elif text.startswith("building '") and (not self.total or self.copied >= self.total):
            self.step.set_label("Setting up the system")
        elif text.startswith("installing the boot loader"):
            self.bar.set_fraction(0.97)
            self.step.set_label("Installing the boot loader")
        return False


class Finished(Page):
    title = "Done"
    show_nav = False

    def build(self):
        self.status = Adw.StatusPage()
        self.buttons = Gtk.Box(spacing=12, halign=Gtk.Align.CENTER)
        self.log = None
        self.box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        self.box.append(self.buttons)
        self.status.set_child(Adw.Clamp(maximum_size=760, child=self.box))
        return self.status

    def show(self, ok, buffer):
        for child in list(self.buttons):
            self.buttons.remove(child)
        if ok:
            self.status.set_icon_name("object-select-symbolic")
            self.status.set_title("All Set")
            self.status.set_description("Remove the USB stick, then restart and log in.\n"
                                        "Apps you picked install in the background after the first start. "
                                        "More apps: GNOME Software. Desktops, tools and theme: the Dev Machines app.")
            b = Gtk.Button(label="Restart", css_classes=["pill", "suggested-action"])
            b.connect("clicked", lambda *_: sh("sudo", "systemctl", "reboot"))
            self.buttons.append(b)
        else:
            self.status.set_icon_name("dialog-error-symbolic")
            self.status.set_title("The Install Stopped")
            self.status.set_description("Nothing is half-used: fix the problem and try again, which starts over. "
                                        "The full log is in /tmp/dm-install.log.")
            again = Gtk.Button(label="Try Again", css_classes=["pill", "suggested-action"])
            again.connect("clicked", lambda *_: self.win.retry())
            off = Gtk.Button(label="Restart", css_classes=["pill"])
            off.connect("clicked", lambda *_: sh("sudo", "systemctl", "reboot"))
            self.buttons.append(again)
            self.buttons.append(off)
            if not self.log:
                view = Gtk.TextView(editable=False, monospace=True, wrap_mode=Gtk.WrapMode.CHAR,
                                    css_classes=["log", "card"], top_margin=8, bottom_margin=8,
                                    left_margin=8, right_margin=8)
                self.log = view
                self.box.append(Gtk.ScrolledWindow(child=view, min_content_height=240))
            lines = buffer.get_text(buffer.get_start_iter(), buffer.get_end_iter(), False).splitlines()
            self.log.get_buffer().set_text("\n".join(lines[-40:]))


class Window(Adw.ApplicationWindow):
    ORDER = ["welcome", "network", "you", "region", "look", "tools", "apps", "disk", "summary", "install", "done"]

    def __init__(self, app, hw):
        super().__init__(application=app, title="Install Dev Machines", default_width=1100, default_height=760)
        self.hw = hw
        self.accent_css = Gtk.CssProvider()
        Gtk.StyleContext.add_provider_for_display(self.get_display(), self.accent_css,
                                                  Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 1)
        self.set_dark(True)
        self.set_accent("blue")

        # Navigation first: pages call update_nav() while they're built
        self.index = 0
        # Alt+B / Alt+N
        self.back = Gtk.Button(label="_Back", use_underline=True, css_classes=["pill"])
        self.next = Gtk.Button(label="_Next", use_underline=True, css_classes=["pill", "suggested-action"])
        self.back.connect("clicked", lambda *_: self.go(-1))
        self.next.connect("clicked", lambda *_: self.on_next())
        self.pages = {}

        self.stack = Gtk.Stack(transition_type=Gtk.StackTransitionType.SLIDE_LEFT_RIGHT, vexpand=True)
        classes = {"welcome": Welcome, "network": Network, "you": You, "region": Region, "look": Look,
                   "tools": Tools, "apps": Apps, "disk": Disk, "summary": Summary, "install": Install,
                   "done": Finished}
        for key in self.ORDER:
            page = classes[key](self)
            self.pages[key] = page
            self.stack.add_named(page.widget, key)

        self.header_title = Adw.WindowTitle()
        header = Adw.HeaderBar(title_widget=self.header_title, show_end_title_buttons=False,
                               show_start_title_buttons=False)
        menu = Gio.Menu()
        menu.append("Restart", "app.reboot")
        menu.append("Power Off", "app.poweroff")
        header.pack_end(Gtk.MenuButton(icon_name="system-shutdown-symbolic", menu_model=menu,
                                       tooltip_text="Restart or power off"))

        self.nav = Gtk.CenterBox(margin_top=12, margin_bottom=18, margin_start=24, margin_end=24)
        self.nav.set_start_widget(self.back)
        self.nav.set_end_widget(self.next)

        view = Adw.ToolbarView()
        view.add_top_bar(header)
        view.set_content(self.stack)
        view.add_bottom_bar(self.nav)
        self.toasts = Adw.ToastOverlay(child=view)
        self.set_content(self.toasts)
        self.show_page()

    # -- look
    def set_dark(self, dark):
        Adw.StyleManager.get_default().set_color_scheme(
            Adw.ColorScheme.FORCE_DARK if dark else Adw.ColorScheme.FORCE_LIGHT)

    def set_accent(self, name):
        color = dict(ACCENTS)[name]
        self.accent_css.load_from_string(f":root {{ --accent-bg-color: {color}; --accent-color: {color}; }}")

    def toast(self, text):
        self.toasts.add_toast(Adw.Toast(title=GLib.markup_escape_text(text), timeout=6))

    # -- navigation
    def current(self):
        return self.pages.get(self.ORDER[self.index])

    def show_page(self):
        page = self.current()
        self.stack.set_visible_child_name(self.ORDER[self.index])
        steps = self.ORDER.index("summary") + 1
        self.header_title.set_title(page.title)
        self.header_title.set_subtitle(f"Step {self.index + 1} of {steps}" if self.index < steps else "")
        self.nav.set_visible(page.show_nav)
        self.back.set_visible(self.index > 0)
        self.next.set_label("_" + page.next_label)
        for cls in ("suggested-action", "destructive-action"):
            self.next.remove_css_class(cls)
        self.next.add_css_class("destructive-action" if page.destructive else "suggested-action")
        page.enter()
        self.update_nav()

    def update_nav(self):
        if self.current():
            self.next.set_sensitive(self.current().can_next())

    def go(self, step):
        self.index = max(0, min(len(self.ORDER) - 1, self.index + step))
        self.show_page()

    def on_next(self):
        if not self.current().can_next():
            return
        if self.ORDER[self.index] == "summary":
            disk = self.pages["disk"].choice
            dialog = Adw.AlertDialog(heading="Erase the disk?",
                                     body=f"Everything on {disk['model'] or disk['name']} ({disk['size']}) "
                                          "is deleted, and Dev Machines is installed in its place.")
            dialog.add_response("cancel", "Cancel")
            dialog.add_response("erase", "Erase and Install")
            dialog.set_response_appearance("erase", Adw.ResponseAppearance.DESTRUCTIVE)
            dialog.set_close_response("cancel")
            dialog.connect("response", lambda _d, r: r == "erase" and self.go(1))
            dialog.present(self)
            return
        self.go(1)

    def install_finished(self, ok, buffer):
        self.pages["done"].show(ok, buffer)
        self.index = self.ORDER.index("done")
        self.show_page()
        return False

    def retry(self):
        self.pages["install"].started = False
        self.pages["install"].buffer.set_text("")
        self.index = self.ORDER.index("summary")
        self.show_page()


class App(Adw.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID, flags=Gio.ApplicationFlags.NON_UNIQUE)
        for name, cmd in (("reboot", "reboot"), ("poweroff", "poweroff")):
            action = Gio.SimpleAction.new(name, None)
            action.connect("activate", lambda *_a, c=cmd: sh("sudo", "systemctl", c))
            self.add_action(action)

    def do_startup(self):
        Adw.Application.do_startup(self)
        css = Gtk.CssProvider()
        css.load_from_string(CSS)
        Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), css,
                                                  Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

    def do_activate(self):
        code, out, err = sh("dm-install", "--detect", timeout=60)
        try:
            hw = json.loads(out)
        except json.JSONDecodeError:
            print(f"dm-install --detect failed: {err}", file=sys.stderr)
            hw = {"disks": [], "gpus": []}
        win = Window(self, hw)
        win.present()
        win.fullscreen()


if __name__ == "__main__":
    sys.exit(App().run(sys.argv))
