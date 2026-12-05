#!/usr/bin/env python3
"""Get Apps: pick desktop apps with checkboxes, install them in one go.

The apps are the tools.json entries with "app": true (nix/modules/tools.json),
installed from nixpkgs: ticking one adds its key to `tools` in
/etc/nixos/settings.json and rebuilds (dm-apply, through pkexec), unticking
removes it. The same as `dm-apps add/remove` in a terminal.

Keys: type to search, ↓ into the list, Space ticks, Enter installs, Esc
clears the search or closes. Super+Shift+A opens it; it also opens once by
itself at the first login (--first-login).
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
from gi.repository import Adw, Gdk, Gio, GLib, Gtk, Pango  # noqa: E402

APP_ID = "io.github.shpeedle.DevMachinesApps"
SETTINGS = os.environ.get("DM_SETTINGS", "/etc/nixos/settings.json")  # DM_SETTINGS: for tests
LOG = "/var/log/dm-apply.log"
PKEXEC = "/run/wrappers/bin/pkexec"
DM_APPLY = "/run/current-system/sw/bin/dm-apply"
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "dev-machines")
WELCOMED = os.path.join(STATE, "apps-welcomed")

STORE_PATH = re.compile(r"/nix/store/[0-9a-z]{32}-([^/' ]+)")


def load_json(path, default):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


CATALOG = load_json(os.environ.get("DM_TOOLS") or os.path.join(os.path.dirname(__file__), "../../modules/tools.json"),
                    {"tools": [], "legacy": {}})
APPS = [t for t in CATALOG["tools"] if t.get("app")]


def tools_of(settings):
    """The tools this computer has: the list, plus what older group switches stand for."""
    have = list(settings.get("tools", []))
    apps = settings.get("apps", {})
    for group, keys in CATALOG.get("legacy", {}).items():
        if apps.get(group):
            have += [k for k in keys if k not in have]
    return have


def with_apps(settings, picked):
    """Settings with exactly `picked` as this computer's apps; other tools kept."""
    app_keys = {a["key"] for a in APPS}
    new = json.loads(json.dumps(settings))
    kept = [k for k in tools_of(settings) if k not in app_keys]
    new["tools"] = kept + [a["key"] for a in APPS if a["key"] in picked]
    for group in CATALOG.get("legacy", {}):
        new.get("apps", {}).pop(group, None)  # now spelled out in tools
    return new


def in_thread(work, done):
    """Run work() in a thread, then done(result) on the GTK main loop."""
    def run():
        result = work()
        GLib.idle_add(lambda: (done(result), False)[1])
    threading.Thread(target=run, daemon=True).start()


def status_of(line):
    """A short, plain status from a line of the rebuild's log, or None."""
    if "copying path" in line or "building '" in line:
        m = STORE_PATH.search(line)
        if m:
            name = re.sub(r"\.drv$", "", m.group(1))
            name = re.sub(r"-\d.*$", "", name)  # drop the version
            return ("Downloading " if "copying" in line else "Building ") + name + "…"
    if "activating the configuration" in line or "switching to" in line:
        return "Finishing…"
    return None


class Window(Adw.ApplicationWindow):
    def __init__(self, app, first_login):
        super().__init__(application=app, title="Get Apps", default_width=600, default_height=760)
        self.first_login = first_login
        self.settings = load_json(SETTINGS, None)
        self.rows = {}  # key -> (row, check, "Installed" label)
        self.groups = []  # (group, [keys])
        self.proc = None

        self.stack = Gtk.Stack(transition_type=Gtk.StackTransitionType.CROSSFADE)
        self.install = Gtk.Button(label="Install", css_classes=["suggested-action"], sensitive=False)
        self.install.connect("clicked", lambda *_: self.apply())
        header = Adw.HeaderBar()
        header.pack_end(self.install)
        view = Adw.ToolbarView(content=self.stack)
        view.add_top_bar(header)
        self.toasts = Adw.ToastOverlay(child=view)
        self.set_content(self.toasts)

        if self.settings is None:
            self.install.set_visible(False)
            self.stack.add_named(Adw.StatusPage(
                icon_name="system-software-install-symbolic", title="Set Up From a Repo",
                description="This computer's apps are set in its NixOS config rather than "
                            "/etc/nixos/settings.json. Add them there."), "none")
            return

        self.have = {k for k in tools_of(self.settings)} & {a["key"] for a in APPS}
        self.stack.add_named(self.build_list(), "pick")
        self.progress = self.build_progress()
        self.stack.add_named(self.progress, "working")
        self.result = Adw.StatusPage()
        self.result_buttons = Gtk.Box(spacing=12, halign=Gtk.Align.CENTER)
        self.result.set_child(self.result_buttons)
        self.stack.add_named(self.result, "result")

        keys = Gtk.EventControllerKey(propagation_phase=Gtk.PropagationPhase.CAPTURE)
        keys.connect("key-pressed", self.on_key)
        self.add_controller(keys)
        self.update()
        self.search.grab_focus()  # type to search right away

    # ------------------------------------------------------------ the list

    def build_list(self):
        self.search = Gtk.SearchEntry(placeholder_text="Search apps", hexpand=True)
        self.search.connect("search-changed", lambda *_: self.filter())
        self.search.set_key_capture_widget(self)
        top = Adw.Clamp(maximum_size=680, child=self.search, margin_top=12, margin_bottom=6,
                        margin_start=12, margin_end=12)

        page = Adw.PreferencesPage()
        if self.first_login:
            intro = Adw.PreferencesGroup(
                title="Welcome! Pick Your Apps",
                description="Tick the apps you want, then Install. They come from NixOS's own packages. "
                            "Open this again any time with Super+Shift+A, or Get Apps in the app menu.")
            page.add(intro)
        current = None
        for app in APPS:
            if not current or current.get_title() != app["group"]:
                current = Adw.PreferencesGroup(title=app["group"])
                self.groups.append((current, []))
                page.add(current)
            check = Gtk.CheckButton(valign=Gtk.Align.CENTER, active=app["key"] in self.have)
            row = Adw.ActionRow(title=GLib.markup_escape_text(app["name"]),
                                subtitle=GLib.markup_escape_text(app["description"]))
            row.add_prefix(check)
            row.set_activatable_widget(check)
            installed = Gtk.Label(label="Installed", css_classes=["dim-label", "caption"],
                                  visible=app["key"] in self.have)
            row.add_suffix(installed)
            check.connect("toggled", lambda *_: self.update())
            current.add(row)
            self.rows[app["key"]] = (row, check, installed)
            self.groups[-1][1].append(app["key"])

        more = Adw.PreferencesGroup(description="Not listed? GNOME Software has thousands more, from Flathub. "
                                                "Keys: type to search, ↓ to the list, Space to tick, Enter to install.")
        if GLib.find_program_in_path("gnome-software"):
            row = Adw.ActionRow(title="Open GNOME Software", activatable=True)
            row.add_suffix(Gtk.Image(icon_name="go-next-symbolic"))
            row.connect("activated", lambda *_: subprocess.Popen(["gnome-software"]))
            more.add(row)
        page.add(more)

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        box.append(top)
        page.set_vexpand(True)
        box.append(page)
        return box

    def show_page(self, name):
        """Switch pages; the Install button belongs to the list only."""
        self.stack.set_visible_child_name(name)
        self.install.set_visible(name == "pick")
        if name == "pick":
            self.update()

    def picked(self):
        return {k for k, (_, check, _) in self.rows.items() if check.get_active()}

    def update(self):
        add, remove = self.picked() - self.have, self.have - self.picked()
        if add and remove:
            label = f"Apply ({len(add) + len(remove)})"
        elif remove:
            label = f"Remove ({len(remove)})"
        else:
            label = f"Install ({len(add)})" if add else "Install"
        self.install.set_label(label)
        self.install.set_sensitive(bool(add or remove))
        self.install.set_css_classes(["destructive-action" if remove and not add else "suggested-action"])

    def filter(self):
        words = self.search.get_text().lower().split()
        for group, keys in self.groups:
            shown = 0
            for key in keys:
                app = next(a for a in APPS if a["key"] == key)
                text = f"{app['name']} {app['description']} {app['group']} {key}".lower()
                visible = all(w in text for w in words)
                self.rows[key][0].set_visible(visible)
                shown += visible
            group.set_visible(shown > 0)

    def first_visible(self):
        for group, keys in self.groups:
            for key in keys:
                row = self.rows[key][0]
                if group.get_visible() and row.get_visible():
                    return row
        return None

    def on_key(self, _ctrl, keyval, _code, state):
        if self.stack.get_visible_child_name() != "pick":
            return False
        mods = state & (Gdk.ModifierType.CONTROL_MASK | Gdk.ModifierType.ALT_MASK)
        if keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter) and not mods and self.install.get_sensitive():
            self.apply()
            return True
        if keyval == Gdk.KEY_Escape:
            if self.search.get_text():
                self.search.set_text("")
            else:
                self.close()
            return True
        focus = self.get_focus()
        in_search = focus is not None and (focus == self.search or focus.is_ancestor(self.search))
        on_row = next(((r, c) for r, c, _ in self.rows.values() if focus is not None and r.is_visible()
                       and (focus == r or focus.is_ancestor(r))), None)
        if keyval == Gdk.KEY_Down and (in_search or on_row is None):
            row = self.first_visible()
            if row:
                self.set_focus_visible(True)
                row.grab_focus()
            return True
        if keyval == Gdk.KEY_space and not mods and on_row:
            check = on_row[1]
            check.set_active(not check.get_active())
            return True
        if keyval == Gdk.KEY_f and mods == Gdk.ModifierType.CONTROL_MASK:
            self.search.grab_focus()
            return True
        return False

    # ------------------------------------------------------------ installing

    def build_progress(self):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=18, valign=Gtk.Align.CENTER,
                      margin_start=36, margin_end=36)
        self.working_title = Gtk.Label(css_classes=["title-2"], wrap=True)
        self.bar = Gtk.ProgressBar()
        self.step = Gtk.Label(css_classes=["dim-label"], ellipsize=Pango.EllipsizeMode.MIDDLE)
        note = Gtk.Label(label="Downloads can take a few minutes. You can keep working meanwhile.",
                         css_classes=["dim-label", "caption"], wrap=True)
        for w in (self.working_title, self.bar, self.step, note):
            box.append(w)
        return box

    def apply(self):
        add, remove = self.picked() - self.have, self.have - self.picked()
        names = lambda keys: ", ".join(a["name"] for a in APPS if a["key"] in keys)  # noqa: E731
        what = " · ".join(filter(None, [f"Installing {names(add)}" if add else "",
                                         f"Removing {names(remove)}" if remove else ""]))
        self.working_title.set_label(what)
        self.step.set_label("Waiting for your password…")
        self.show_page("working")

        fd, path = tempfile.mkstemp(prefix="get-apps-", suffix=".json")
        with os.fdopen(fd, "w") as f:
            json.dump(with_apps(self.settings, self.picked()), f, indent=2)
        os.chmod(path, 0o644)  # dm-apply runs as root, but keep it readable
        start = os.path.getsize(LOG) if os.path.exists(LOG) else 0
        self.pulse = GLib.timeout_add(120, lambda: (self.bar.pulse(), True)[1])
        self.tail = GLib.timeout_add(400, self.read_log, [start])

        def work():
            try:
                p = subprocess.run([PKEXEC, DM_APPLY, path], capture_output=True, text=True)
                return p.returncode, p.stderr
            except OSError as e:
                return 1, str(e)
            finally:
                os.unlink(path)

        def done(result):
            GLib.source_remove(self.pulse)
            GLib.source_remove(self.tail)
            self.finished(*result, added=names(add), removed=names(remove))

        in_thread(work, done)

    def read_log(self, pos):
        """Show the latest download or build from the rebuild's log."""
        try:
            with open(LOG, errors="replace") as f:
                f.seek(pos[0])
                text = f.read()
                pos[0] = f.tell()
        except OSError:
            return True
        for line in reversed(text.splitlines()):
            s = status_of(line)
            if s:
                self.step.set_label(s)
                break
        else:
            if text and self.step.get_label().startswith("Waiting"):
                self.step.set_label("Working…")
        return True

    def finished(self, code, err, added, removed):
        for child in list(self.result_buttons):
            self.result_buttons.remove(child)
        if code in (126, 127):
            # pkexec: the password dialog was dismissed. Nothing changed.
            self.show_page("pick")
            self.toasts.add_toast(Adw.Toast(title="Cancelled. Nothing changed."))
            return
        if code == 0:
            self.settings = load_json(SETTINGS, self.settings)
            self.have = self.picked()
            for key, (_, _, installed) in self.rows.items():
                installed.set_visible(key in self.have)
            self.result.set_icon_name("object-select-symbolic")
            self.result.set_title("Done")
            self.result.set_description("\n".join(filter(None, [
                f"Installed: {added}. Find {'it' if ', ' not in added else 'them'} in the app menu (Super+A)."
                if added else "",
                f"Removed: {removed}." if removed else ""])))
            more = Gtk.Button(label="Pick More", css_classes=["pill"])
            more.connect("clicked", lambda *_: self.show_page("pick"))
            close = Gtk.Button(label="Close", css_classes=["pill", "suggested-action"])
            close.connect("clicked", lambda *_: self.close())
            self.result_buttons.append(more)
            self.result_buttons.append(close)
            self.show_page("result")
            close.grab_focus()
        else:
            self.result.set_icon_name("dialog-error-symbolic")
            self.result.set_title("Nothing Changed")
            tail = "\n".join(err.strip().splitlines()[-6:]) or "The install didn't finish."
            self.result.set_description(GLib.markup_escape_text(
                f"{tail}\n\nCheck the internet connection and try again. Full log: {LOG}"))
            again = Gtk.Button(label="Try Again", css_classes=["pill", "suggested-action"])
            again.connect("clicked", lambda *_: self.apply())
            back = Gtk.Button(label="Back", css_classes=["pill"])
            back.connect("clicked", lambda *_: self.show_page("pick"))
            self.result_buttons.append(back)
            self.result_buttons.append(again)
            self.show_page("result")
            again.grab_focus()


class App(Adw.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID)
        self.first_login = "--first-login" in sys.argv
        # app.show: the welcome notification's click brings the window up
        show = Gio.SimpleAction.new("show", None)
        show.connect("activate", lambda *_: self.activate())
        self.add_action(show)

    def do_activate(self):
        win = self.props.active_window
        if not win:
            if self.first_login:
                os.makedirs(STATE, exist_ok=True)
                open(WELCOMED, "a").close()
            win = Window(self, self.first_login)
            if self.first_login:
                self.welcome(win)
        elif not win.is_active():
            # Super+Shift+A again with the window behind others: the hotkey
            # brings no focus token, so GNOME ignores present() on a mapped
            # window. Mapping it again is a new window, which gets focus;
            # its state (picks, a running install) stays.
            win.set_visible(False)
        win.present()

    def welcome(self, win):
        # GNOME logs in to its overview, which hides windows that open at
        # login. A notification shows over it, and clicking it leaves the
        # overview with this window up. Withdrawn when the window closes.
        note = Gio.Notification.new("Pick your apps")
        note.set_body("Chrome, VS Code, Slack, Spotify and more. Super+Shift+A opens Get Apps any time.")
        note.set_default_action("app.show")
        self.send_notification("welcome", note)
        win.connect("close-request", lambda *_: self.withdraw_notification("welcome") or False)


if __name__ == "__main__":
    sys.exit(App().run([sys.argv[0]]))
