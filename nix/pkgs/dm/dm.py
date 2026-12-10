# dm: this computer's dev-machines settings, apps and updates, in one place.
#
#   dm                 the dashboard (arrow keys or j/k, enter, space, esc, q)
#   dm COMMAND         the command line, for people, scripts and AI agents
#   dm commands        lists the commands; add --json for machine-readable output
#
# Every change edits /etc/nixos/settings.json and rebuilds through dm-apply
# (updates: dm-update), both run with pkexec, which asks for the password in
# a window. Nothing here does anything you couldn't do by hand.

import json
import os
import re
import select
import shlex
import shutil
import signal
import subprocess
import sys
import tempfile
import termios
import textwrap
import threading
import time
import tty
import urllib.request

SETTINGS = os.environ.get("DM_SETTINGS", "/etc/nixos/settings.json")
CATALOG = os.environ.get("DM_CATALOG", "@tools@")
ACCENTS = json.loads(os.environ.get("DM_ACCENTS") or '@accents@')
ORDER = ["blue", "teal", "green", "yellow", "orange", "red", "pink", "purple"]
ACCENTS = {k: ACCENTS[k] for k in sorted(ACCENTS, key=lambda k: ORDER.index(k) if k in ORDER else 99)}
GIT = "@git@"
LSPCI = os.environ.get("DM_LSPCI", "@lspci@")
FLAKE_LOCK = os.path.join(os.path.dirname(SETTINGS), "flake.lock")
SW = "/run/current-system/sw/bin"
APPLY = os.environ.get("DM_APPLY", f"{SW}/dm-apply")
UPDATE = os.environ.get("DM_UPDATE", f"{SW}/dm-update")
PKEXEC = os.environ.get("DM_PKEXEC", "/run/wrappers/bin/pkexec")
LOGS = {"apply": "/var/log/dm-apply.log", "update": "/var/log/dm-update.log"}
VERSION_FILE = "/etc/dev-machines-version"
APPS = os.environ.get("DM_APPS", "/etc/dev-machines/apps.json")   # app key -> its packages (store paths)
CHANGELOG = "https://github.com/shpeedle/dev-machines/blob/stable/CHANGELOG.md"

EXIT = {"ok": 0, "failed": 1, "usage": 2, "confirmation_required": 3, "not_found": 4,
        "not_configured": 5, "not_authorized": 6, "cancelled": 130}


class Fail(Exception):
    def __init__(self, code, message, hint=None, **extra):
        super().__init__(message)
        self.code, self.message, self.hint, self.extra = code, message, hint, extra


# --- Settings ----------------------------------------------------------------

def load_settings():
    if not os.path.exists(SETTINGS):
        raise Fail("not_configured", f"no {SETTINGS}: this computer is set up from a repo, not the installer",
                   "change its devMachines settings in that repo instead")
    with open(SETTINGS) as f:
        return json.load(f)


def load_catalog():
    with open(CATALOG) as f:
        return json.load(f)


def get_path(d, key, default=None):
    for part in key.split("."):
        if not isinstance(d, dict) or part not in d:
            return default
        d = d[part]
    return d


def set_path(d, key, value):
    parts = key.split(".")
    for part in parts[:-1]:
        d = d.setdefault(part, {})
    d[parts[-1]] = value


def zone_ok(tz):
    return any(os.path.isfile(os.path.join(z, tz)) for z in ("/etc/zoneinfo", "/usr/share/zoneinfo"))


# The settings dm changes. Anything else in settings.json stays as it is.
SCHEMA = [
    {"key": "theme.accent", "label": "Accent color", "kind": "choice", "choices": list(ACCENTS), "default": "blue",
     "help": "Color of the bar, launcher, notifications, niri's window border and the login screen."},
    {"key": "theme.dark", "label": "Dark style", "kind": "bool", "default": True,
     "help": "Dark or light style for the bar, launcher and GTK apps."},
    {"key": "greeter.greeting", "label": "Login greeting", "kind": "text", "default": "",
     "help": "Text above the login prompt. Empty: the computer's name."},
    {"key": "greeter.battery", "label": "Battery on login screen", "kind": "bool", "default": None,
     "help": "Show the battery level on the login screen. Not set: on for laptops."},
    {"key": "timeZone", "label": "Time zone", "kind": "text", "default": "America/Denver",
     "help": "Like Europe/Berlin or America/New_York.", "check": zone_ok},
    {"key": "keyboardLayout", "label": "Keyboard layout", "kind": "text", "default": "us",
     "help": "XKB layout name, like us, de, gb or fr."},
    {"key": "editor", "label": "Terminal editor", "kind": "choice", "choices": ["neovim", "none"], "default": "neovim",
     "help": "Installed and set as $EDITOR (none: NixOS's nano)."},
    {"key": "projectShells", "label": "Project dev shells", "kind": "bool", "default": True,
     "help": "direnv loads a project's flake.nix on cd; `, cmd` runs any command without installing it."},
]
SCHEMA_BY_KEY = {s["key"]: s for s in SCHEMA}


def setting_value(settings, s):
    v = get_path(settings, s["key"])
    if v is None and s["key"] == "greeter.battery":
        return bool(settings.get("laptop", False))
    return s["default"] if v is None else v


def parse_value(s, raw):
    """Turn typed text into a setting's value, or raise usage."""
    if s["kind"] == "bool":
        if isinstance(raw, bool):
            return raw
        t = str(raw).strip().lower()
        if t in ("true", "on", "yes", "1", "dark"):
            return True
        if t in ("false", "off", "no", "0", "light"):
            return False
        raise Fail("usage", f"{s['key']} is on or off, not '{raw}'")
    raw = str(raw).strip()
    if s["kind"] == "choice" and raw not in s["choices"]:
        raise Fail("usage", f"{s['key']} must be one of: {', '.join(s['choices'])}")
    if s.get("check") and not s["check"](raw):
        raise Fail("usage", f"'{raw}' isn't a valid {s['label'].lower()}", s["help"])
    return raw


def show(v):
    if isinstance(v, bool):
        return "on" if v else "off"
    return "(computer's name)" if v == "" else str(v)


# --- Tools and apps --------------------------------------------------------------

def installed(settings, catalog):
    """Tool keys this computer has, including what old group switches stand for."""
    have = list(settings.get("tools") or [])
    for group, keys in catalog.get("legacy", {}).items():
        if get_path(settings, f"apps.{group}") is True:
            have += keys
    return sorted(set(have))


def entries(catalog, have, kind):
    """Catalog entries of a kind ('apps' or 'tools') that can be shown."""
    want_app = kind == "apps"
    return [t for t in catalog["tools"]
            if bool(t.get("app")) == want_app and (not t.get("hidden") or t["key"] in have)]


def with_tools(settings, keys):
    new = json.loads(json.dumps(settings))
    new["tools"] = sorted(set(keys))
    for g in ("dev", "cloud", "gaming"):
        (new.get("apps") or {}).pop(g, None)
    return new


def tidy(settings):
    """Keys older versions left behind, dropped whenever settings are saved."""
    (settings.get("desktops") or {}).pop("gnome", None)
    settings.pop("desktopShell", None)
    return settings


# --- Applying ---------------------------------------------------------------------

def run_privileged(cmd, on_line=None):
    """Run cmd through pkexec, passing each new log line to on_line.
    Returns (status, stderr)."""
    log = LOGS["update" if cmd[0] == UPDATE else "apply"]
    start = os.path.getsize(log) if os.path.exists(log) else 0
    proc = subprocess.Popen([PKEXEC, *cmd], stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    out_lines = []

    def pump(stream, sink):
        for line in stream:
            sink.append(line.rstrip("\n"))
            if on_line and stream is proc.stdout:
                on_line(line.rstrip("\n"))

    err = []
    threads = [threading.Thread(target=pump, args=(proc.stdout, out_lines), daemon=True),
               threading.Thread(target=pump, args=(proc.stderr, err), daemon=True)]
    for t in threads:
        t.start()
    pos = start
    while proc.poll() is None:
        pos = tail(log, pos, on_line)
        time.sleep(0.3)
    for t in threads:
        t.join(timeout=2)
    tail(log, pos, on_line)
    return proc.returncode, "\n".join(err[-15:])


def tail(path, pos, on_line):
    try:
        with open(path, errors="replace") as f:
            f.seek(pos)
            for line in f:
                if on_line:
                    on_line(line.rstrip("\n"))
            return f.tell()
    except OSError:
        return pos


STORE = re.compile(r"/nix/store/[0-9a-z]{32}-([^/' ]+?)(?:\.drv)?'")


def progress(line):
    """A rebuild log line in plain words, or None for the noise."""
    m = STORE.search(line)
    if "copying path" in line and m:
        return f"downloading {m.group(1)}"
    if line.startswith("building '") and m:
        return f"building {m.group(1)}"
    if "activating the configuration" in line:
        return "switching to the new system"
    if re.search(r"\berror\b", line, re.I) or line.startswith(("Up to date", "Updated", "Checking", "Installing")):
        return line
    return None


def friendly(on_line):
    if not on_line:
        return None
    return lambda line: (lambda t: t and on_line(t))(progress(line))


def apply_settings(new, on_line=None):
    fd, path = tempfile.mkstemp(suffix=".json")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(tidy(new), f, indent=2)
            f.write("\n")
        os.chmod(path, 0o644)
        status, err = run_privileged([APPLY, path], friendly(on_line))
    finally:
        os.unlink(path)
    check_status(status, err, "Nothing changed")


def check_status(status, err, what):
    if status in (126, 127):
        raise Fail("not_authorized", f"{what}: the password prompt was dismissed or refused",
                   "run it again and enter the password in the window that opens")
    if status != 0:
        raise Fail("failed", f"{what}. {err.strip()}", "dm log apply --json shows the rebuild's log")


# --- Updates ------------------------------------------------------------------------

def version():
    try:
        with open(VERSION_FILE) as f:
            return f.read().strip()
    except OSError:
        return "unknown"


def source():
    """Where this computer's dev-machines comes from (flake.lock)."""
    try:
        with open(FLAKE_LOCK) as f:
            node = json.load(f)["nodes"]["dev-machines"]
    except (OSError, KeyError, ValueError):
        return None
    orig, locked = node.get("original", {}), node.get("locked", {})
    return {"type": orig.get("type"), "owner": orig.get("owner"), "repo": orig.get("repo"),
            "ref": orig.get("ref"), "rev": locked.get("rev"), "lastModified": locked.get("lastModified")}


def check_update():
    src = source()
    if not src or src["type"] != "github":
        raise Fail("failed", "can't tell where updates come from (no github dev-machines input in flake.lock)")
    url = f"https://github.com/{src['owner']}/{src['repo']}"
    ref = f"refs/heads/{src['ref']}" if src["ref"] else "HEAD"
    try:
        out = subprocess.run([GIT, "ls-remote", url, ref], capture_output=True, text=True, timeout=20).stdout
    except subprocess.TimeoutExpired:
        out = ""
    if not out.strip():
        raise Fail("failed", f"couldn't reach {url} (no internet?)")
    latest = out.split()[0]
    latest_version = None
    try:
        raw = f"https://raw.githubusercontent.com/{src['owner']}/{src['repo']}/{latest}/VERSION"
        with urllib.request.urlopen(raw, timeout=10) as r:
            latest_version = r.read().decode().strip()
    except Exception:
        pass
    return {"current": version(), "current_rev": src["rev"], "latest_version": latest_version,
            "latest_rev": latest, "update_available": latest != src["rev"],
            "source": f"{url}/tree/{src['ref'] or 'HEAD'}", "changelog": CHANGELOG}


# --- Command line --------------------------------------------------------------

COMMANDS = {
    "status": {"args": "", "does": "Version, where updates come from, settings, tools and apps."},
    "settings": {"args": "", "does": "Every setting dm can change: value, allowed values, what it does."},
    "get": {"args": "KEY", "does": "One setting's value."},
    "set": {"args": "KEY=VALUE...", "does": "Change settings (one rebuild). Needs --yes.", "changes": True},
    "list": {"args": "[apps|tools]", "does": "Apps and tools: key, name, installed or not."},
    "open": {"args": "APP", "does": "Start an installed app (dm open slack)."},
    "add": {"args": "KEY...", "does": "Install apps or tools (one rebuild). Needs --yes.", "changes": True},
    "remove": {"args": "KEY...", "does": "Remove apps or tools (one rebuild). Needs --yes.", "changes": True},
    "update": {"args": "[--check]", "does": "Check for or install the newest release. Installing needs --yes.",
               "changes": True},
    "log": {"args": "[apply|update] [-n N]", "does": "The last lines of the rebuild or update log."},
    "commands": {"args": "", "does": "This list."},
}


def plan_or_go(args, plan, go):
    """Stop with the plan unless --yes (or the person says yes at a prompt)."""
    if args["dry_run"]:
        return {"dry_run": True, **plan}
    if not args["yes"]:
        if not args["json"] and sys.stdin.isatty():
            print(render_plan(plan))
            if input("Apply? [y/N] ").strip().lower() not in ("y", "yes"):
                raise Fail("cancelled", "Nothing was changed.")
        else:
            raise Fail("confirmation_required", "rerun with --yes to apply (after the person agrees)",
                       "show the plan to the person first", plan=plan)
    progress = None if args["json"] else lambda line: print(line, file=sys.stderr)
    go(progress)
    return {"applied": True, **plan}


def render_plan(plan):
    lines = ["This will:"] + [f"  · {c}" for c in plan["changes"]]
    if plan.get("note"):
        lines.append(plan["note"])
    return "\n".join(lines)


REBUILD_NOTE = "It rebuilds the system (minutes when something new downloads) and asks for the password."


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def specs():
    """What this computer is: label -> text, for people (dm status, the dashboard)."""
    out = {}
    dmi = {k: read(f"/sys/class/dmi/id/{k}") for k in
           ("sys_vendor", "product_name", "product_version", "board_vendor", "board_name")}
    junk = re.compile(r"default string|to be filled|system product name|^none$|^$|o\.e\.m", re.I)
    vendor, product = dmi["sys_vendor"], dmi["product_name"]
    if vendor.upper() == "LENOVO" and not junk.search(dmi["product_version"]):
        product = dmi["product_version"]   # ThinkPad X1 Carbon, not 21KC...
    if junk.search(product):
        vendor, product = dmi["board_vendor"], dmi["board_name"]
    model = " ".join(x for x in (vendor, product) if not junk.search(x))
    if model:
        out["Machine"] = model
    cpu = next((l.split(":", 1)[1] for l in read("/proc/cpuinfo").splitlines() if l.startswith("model name")), "")
    cpu = re.sub(r"\((R|TM)\)|\bCPU\b|\s\d+-Core Processor|\s@.*", "", cpu)
    out["CPU"] = " ".join((cpu + f" · {os.cpu_count()} threads").split())
    mem = {l.split(":")[0]: int(l.split()[1]) for l in read("/proc/meminfo").splitlines() if l.split()[1:2]}
    if "MemTotal" in mem:
        gb = lambda kb: f"{kb / 1024 ** 2:.0f} GB"
        out["Memory"] = f"{gb(mem['MemTotal'])}, {gb(mem['MemTotal'] - mem.get('MemAvailable', 0))} in use"
    try:
        pci = subprocess.run([LSPCI], capture_output=True, text=True, timeout=3).stdout
    except (OSError, subprocess.TimeoutExpired):
        pci = ""
    gpus = []
    for l in pci.splitlines():
        if re.search(r"VGA compatible|3D controller|Display controller", l):
            name = re.sub(r"\s*\(rev \w+\)", "", l.split(": ", 1)[-1])
            brand = next((b for b in ("NVIDIA", "AMD", "Intel") if b.lower() in name.lower()), "")
            names = [x for x in re.findall(r"\[([^]]+)\]", name) if x != "AMD/ATI"]
            name = names[-1] if names else name
            gpus.append(name if not brand or name.startswith(brand) else f"{brand} {name}")
    if gpus:
        out["Graphics"] = ", ".join(gpus)
    try:
        st = os.statvfs("/")
        out["Disk"] = f"{st.f_blocks * st.f_frsize / 1e9:.0f} GB, {st.f_bavail * st.f_frsize / 1e9:.0f} GB free"
    except OSError:
        pass
    for bat in sorted(os.listdir("/sys/class/power_supply")) if os.path.isdir("/sys/class/power_supply") else []:
        if bat.startswith("BAT"):
            d = f"/sys/class/power_supply/{bat}"
            out["Battery"] = f"{read(d + '/capacity', '?')}%, {read(d + '/status', '').lower()}".rstrip(", ")
            break
    osr = dict(l.split("=", 1) for l in read("/etc/os-release").splitlines() if "=" in l)
    up = float(read("/proc/uptime", "0").split()[0]) // 60
    out["System"] = (f"{osr.get('NAME', 'Linux').strip(chr(34))} {osr.get('VERSION_ID', '').strip(chr(34))}"
                     f" · Linux {os.uname().release} · up "
                     + (f"{up // 1440:.0f} d {up % 1440 // 60:.0f} h" if up >= 1440 else
                        f"{up // 60:.0f} h {up % 60:.0f} min" if up >= 60 else f"{up:.0f} min"))
    return out


def cmd_status(args):
    s, c = load_settings(), load_catalog()
    have = installed(s, c)
    app_keys = {t["key"] for t in c["tools"] if t.get("app")}
    return {"version": version(), "hostName": s.get("hostName"), "user": get_path(s, "user.name"),
            "source": source(), "specs": specs(),
            "settings": {x["key"]: setting_value(s, x) for x in SCHEMA},
            "tools": [k for k in have if k not in app_keys], "apps": [k for k in have if k in app_keys],
            "logs": LOGS}


def cmd_settings(args):
    s = load_settings()
    return {"settings": [{"key": x["key"], "label": x["label"], "value": setting_value(s, x), "kind": x["kind"],
                          **({"choices": x["choices"]} if "choices" in x else {}), "help": x["help"]}
                         for x in SCHEMA]}


def cmd_get(args):
    if len(args["rest"]) != 1:
        raise Fail("usage", "usage: dm get KEY   (dm settings lists them)")
    key = args["rest"][0]
    if key not in SCHEMA_BY_KEY:
        raise Fail("not_found", f"no setting '{key}'", "dm settings lists them")
    return {"key": key, "value": setting_value(load_settings(), SCHEMA_BY_KEY[key])}


def settings_change(settings, pairs):
    """pairs: [(key, value)] -> (new settings, change descriptions)"""
    new, changes = json.loads(json.dumps(settings)), []
    for key, raw in pairs:
        if key not in SCHEMA_BY_KEY:
            raise Fail("not_found", f"no setting '{key}'", "dm settings lists them")
        s = SCHEMA_BY_KEY[key]
        value = parse_value(s, raw)
        old = setting_value(settings, s)
        if value != old:
            set_path(new, key, value)
            changes.append(f"{s['label']}: {show(old)} → {show(value)}")
    return new, changes


def cmd_set(args):
    pairs = []
    for a in args["rest"]:
        if "=" not in a:
            raise Fail("usage", f"'{a}' isn't KEY=VALUE", "like: dm set theme.accent=teal greeter.battery=on")
        pairs.append(tuple(a.split("=", 1)))
    if not pairs:
        raise Fail("usage", "usage: dm set KEY=VALUE...   (dm settings lists them)")
    settings = load_settings()
    new, changes = settings_change(settings, pairs)
    if not changes:
        return {"changes": [], "message": "Nothing to change."}
    return plan_or_go(args, {"changes": changes, "note": REBUILD_NOTE},
                      lambda p: apply_settings(new, p))


def cmd_list(args):
    s, c = load_settings(), load_catalog()
    have = installed(s, c)
    kinds = args["rest"] or ["apps", "tools"]
    out = {}
    for kind in kinds:
        if kind not in ("apps", "tools"):
            raise Fail("usage", "usage: dm list [apps|tools]")
        out[kind] = [{"key": t["key"], "name": t["name"], "group": t["group"], "description": t["description"],
                      "installed": t["key"] in have} for t in entries(c, have, kind)]
    return out


def desktop_entries(key):
    """The launcher entries (.desktop files) of an installed app, best first."""
    try:
        with open(APPS) as f:
            paths = json.load(f).get(key) or []
    except (OSError, ValueError):
        paths = []
    found = []
    for p in paths:
        d = os.path.join(p, "share", "applications")
        for name in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            if not name.endswith(".desktop"):
                continue
            entry, group = {}, None
            with open(os.path.join(d, name), errors="replace") as f:
                for line in f:
                    line = line.strip()
                    if line.startswith("["):
                        group = line
                    elif group == "[Desktop Entry]" and "=" in line:
                        k, v = line.split("=", 1)
                        entry.setdefault(k.strip(), v.strip())
            if entry.get("Exec") and entry.get("NoDisplay") != "true" and entry.get("Hidden") != "true":
                found.append(entry)
    return found


def open_app(key):
    c = load_catalog()
    app = next((t for t in c["tools"] if t["key"] == key and t.get("app")), None)
    if not app:
        raise Fail("not_found", f"no app '{key}'", "dm list apps shows them")
    found = desktop_entries(key)
    if not found:
        if key in installed(load_settings(), c):
            raise Fail("not_found", f"{app['name']} isn't installed yet", "apply your changes first")
        raise Fail("not_found", f"{app['name']} isn't installed", f"dm add {key}")
    # The entry named like the app (LibreOffice's start center, not Writer)
    entry = next((e for e in found if e.get("Name", "").lower() == app["name"].lower()), found[0])
    # Exec= minus its field codes (%U, %f, ...), which are for opening files
    argv = [a.replace("%%", "%") for a in shlex.split(entry["Exec"]) if not re.fullmatch(r"%[a-zA-Z]", a)]
    subprocess.Popen(argv, cwd=os.path.expanduser("~"), start_new_session=True, stdin=subprocess.DEVNULL,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return {"opened": key, "name": app["name"], "message": f"Opened {app['name']}."}


def cmd_open(args):
    if len(args["rest"]) != 1:
        raise Fail("usage", "usage: dm open APP   (dm list apps shows them)")
    return open_app(args["rest"][0])


def tools_change(settings, catalog, add=(), remove=()):
    have = installed(settings, catalog)
    by_key = {t["key"]: t for t in catalog["tools"]}
    for k in (*add, *remove):
        if k not in by_key or (by_key[k].get("hidden") and k not in have and k in add):
            raise Fail("not_found", f"no app or tool '{k}'", "dm list shows them")
    want = (set(have) | set(add)) - set(remove)
    changes = [f"install {by_key[k]['name']} ({k})" for k in sorted(want - set(have))]
    changes += [f"remove {by_key[k]['name']} ({k})" for k in sorted(set(have) - want)]
    return with_tools(settings, want), changes


def cmd_add_remove(args, op):
    if not args["rest"]:
        raise Fail("usage", f"usage: dm {op} KEY...   (dm list shows them)")
    s, c = load_settings(), load_catalog()
    new, changes = tools_change(s, c, **{op: args["rest"]})
    if not changes:
        return {"changes": [], "message": "Nothing to change: " +
                ("already installed." if op == "add" else "not installed.")}
    return plan_or_go(args, {"changes": changes, "note": REBUILD_NOTE},
                      lambda p: apply_settings(new, p))


def cmd_update(args):
    info = check_update()
    if args["check"] or not info["update_available"]:
        if not info["update_available"]:
            info["message"] = f"Up to date: dev-machines {info['current']}."
        return info
    plan = {"changes": [f"update dev-machines {info['current']} → {info['latest_version'] or info['latest_rev'][:7]}"],
            "note": f"What's new: {CHANGELOG}. Older versions stay in the boot menu."}

    def go(p):
        status, err = run_privileged([UPDATE], friendly(p))
        check_status(status, err, "The update didn't install; nothing changed")

    return plan_or_go(args, plan, go)


def cmd_log(args):
    which, n = "apply", 40
    rest = list(args["rest"])
    while rest:
        a = rest.pop(0)
        if a in LOGS:
            which = a
        elif a == "-n" and rest:
            n = int(rest.pop(0))
        else:
            raise Fail("usage", "usage: dm log [apply|update] [-n N]")
    try:
        with open(LOGS[which], errors="replace") as f:
            lines = f.read().splitlines()[-n:]
    except OSError:
        lines = []
    return {"log": LOGS[which], "lines": lines}


def cmd_commands(args):
    return {"commands": [{"name": k, "args": v["args"], "does": v["does"], "changes": v.get("changes", False)}
                         for k, v in COMMANDS.items()],
            "flags": {"--json": "one JSON document on stdout", "--yes": "apply a change",
                      "--dry-run": "show the plan, change nothing"},
            "exit_codes": {str(v): k for k, v in EXIT.items()},
            "settings": "dm settings --json"}


def text_out(cmd, r):
    """The human-readable form of a command's result."""
    if "message" in r and not r.get("changes"):
        return r["message"]
    if cmd == "status":
        src = r["source"] or {}
        lines = [f"dev-machines {r['version']} on {r['hostName']} ({r['user']})",
                 f"updates from github:{src.get('owner')}/{src.get('repo')}/{src.get('ref')} "
                 f"at {(src.get('rev') or '')[:7]}", ""]
        lines += [f"  {k:<18} {show(v)}" for k, v in r["settings"].items()]
        lines += ["", "tools: " + (" ".join(r["tools"]) or "none"), "apps:  " + (" ".join(r["apps"]) or "none")]
        return "\n".join(lines)
    if cmd == "settings":
        return "\n".join(f"{x['key']:<18} {show(x['value']):<16} {x['help']}" for x in r["settings"])
    if cmd == "get":
        return show(r["value"])
    if cmd == "list":
        out = []
        for kind, items in r.items():
            out.append(f"{kind.capitalize()} (* installed):")
            out += [f"  {'*' if t['installed'] else ' '} {t['key']:<16} {t['name']}: {t['description']}"
                    for t in items]
        return "\n".join(out)
    if cmd == "update" and "update_available" in r:
        return (f"Update available: {r['current']} → {r['latest_version'] or r['latest_rev'][:7]}"
                f" (dm update --yes). What's new: {r['changelog']}")
    if cmd == "log":
        return "\n".join(r["lines"])
    if cmd == "commands":
        return "\n".join(f"dm {c['name']} {c['args']}".ljust(34) + c["does"] for c in r["commands"])
    if r.get("dry_run"):
        return render_plan(r)
    if r.get("applied"):
        return "Done." + (" Desktop and theme changes show fully after logging out and back in."
                          if cmd == "set" else "")
    return json.dumps(r, indent=2)


def cli(argv):
    args = {"json": False, "yes": False, "dry_run": False, "check": False, "rest": []}
    for a in argv[1:]:
        if a == "--json":
            args["json"] = True
        elif a in ("--yes", "-y"):
            args["yes"] = True
        elif a == "--dry-run":
            args["dry_run"] = True
        elif a == "--check":
            args["check"] = True
        elif a in ("-h", "--help", "help"):
            args["rest"].insert(0, "commands") if not args["rest"] else None
        else:
            args["rest"].append(a)
    if os.environ.get("DM_JSON") == "1":
        args["json"] = True
    cmd = args["rest"].pop(0) if args["rest"] else "commands"
    aliases = {"launch": "open", "run": "open", "ls": "list", "install": "add", "rm": "remove", "uninstall": "remove"}
    cmd = aliases.get(cmd, cmd)
    handlers = {"status": cmd_status, "settings": cmd_settings, "get": cmd_get, "set": cmd_set,
                "list": cmd_list, "add": lambda a: cmd_add_remove(a, "add"),
                "remove": lambda a: cmd_add_remove(a, "remove"), "update": cmd_update, "log": cmd_log,
                "open": cmd_open, "commands": cmd_commands}
    try:
        if cmd not in handlers:
            raise Fail("usage", f"unknown command '{cmd}'", "dm commands lists them")
        result = handlers[cmd](args)
        if args["json"]:
            print(json.dumps({"ok": True, **result}, indent=2, ensure_ascii=False))
        else:
            print(text_out(cmd, result))
        return 0
    except Fail as e:
        if args["json"]:
            err = {"code": e.code, "message": e.message}
            if e.hint:
                err["hint"] = e.hint
            print(json.dumps({"ok": False, "error": err, **e.extra}, indent=2, ensure_ascii=False))
        else:
            if e.extra.get("plan"):
                print(render_plan(e.extra["plan"]), file=sys.stderr)
            print(f"dm: {e.message}" + (f" ({e.hint})" if e.hint else ""), file=sys.stderr)
        return EXIT[e.code]
    except KeyboardInterrupt:
        return EXIT["cancelled"]


# --- Dashboard -----------------------------------------------------------------------

E = "\x1b"


def rgb(hexcolor, bg=False):
    h = hexcolor.lstrip("#")
    r, g, b = int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)
    return f"{E}[{48 if bg else 38};2;{r};{g};{b}m"


BG = f"{E}[0;48;2;12;12;12m"
FG = rgb("#d0d0d0")
DIM = rgb("#787878")
FAINT = rgb("#3a3a3a")
WARM = rgb("#ffb347")
RED = rgb("#f44336")
GREEN = rgb("#57e389")
BOLD = f"{E}[1m"
SEL_BG = rgb("#1e1e1e", bg=True)
MENU_W = 26


def fit(text, width):
    if width <= 0:
        return ""
    if len(text) > width:
        return text[:width - 1] + "…"
    return text + " " * (width - len(text))


class Dashboard:
    MENU = [("Overview", "overview"), ("Apps", "apps"), ("Tools", "tools"), ("Settings", "settings"),
            ("Update", "update"), ("", None), ("Apply changes", "apply"), ("Quit", "quit")]

    def __init__(self, section=None):
        self.settings = load_settings()
        self.catalog = load_catalog()
        self.accent = rgb(ACCENTS.get(get_path(self.settings, "theme.accent", "blue"), "#42a5f5"))
        self.sel = 0
        self.focus = "menu"     # menu | panel | input | confirm | run
        self.row = 0            # selected row in the panel
        self.offset = 0
        self.want = set(installed(self.settings, self.catalog))   # tools and apps after applying
        self.pending = {}       # setting key -> new value
        self.input = ""
        self.search = ""
        self.flash = ""
        self.job_lines, self.job_done, self.job_title, self.job_error = [], True, "", ""
        self.update_info, self.update_error, self.checking = None, "", False
        self.lock = threading.Lock()
        self.specs, self.specs_at = {}, 0
        self.resized = True
        if section:
            for i, (_, key) in enumerate(self.MENU):
                if key == section:
                    self.sel, self.focus = i, "panel"

    # -- state --
    @property
    def section(self):
        return self.MENU[self.sel][1]

    def have(self):
        return set(installed(self.settings, self.catalog))

    def changes(self):
        _, tool_changes = tools_change(self.settings, self.catalog, add=sorted(self.want - self.have()),
                                       remove=sorted(self.have() - self.want))
        _, set_changes = settings_change(self.settings, list(self.pending.items()))
        return set_changes + tool_changes

    def new_settings(self):
        new, _ = settings_change(self.settings, list(self.pending.items()))
        new, _ = tools_change(new, self.catalog, add=sorted(self.want - self.have()),
                              remove=sorted(self.have() - self.want))
        return new

    def rows(self):
        """The selectable rows of the current section's panel."""
        if self.section in ("apps", "tools"):
            q = self.search.lower()
            return [t for t in entries(self.catalog, self.have() | self.want, self.section)
                    if q in f"{t['key']} {t['name']} {t['group']} {t['description']}".lower()]
        if self.section == "settings":
            return SCHEMA
        if self.section == "update":
            return ["check", "install"] if self.update_info and self.update_info["update_available"] else ["check"]
        return []

    def value(self, s):
        return self.pending.get(s["key"], setting_value(self.settings, s))

    # -- actions --
    def say(self, text):
        self.flash, self.flash_until = text, time.time() + 4

    def start_job(self, title, work):
        self.focus, self.job_title, self.job_lines, self.job_done, self.job_error = "run", title, [], False, ""

        def line(text):
            with self.lock:
                self.job_lines.append(text)

        def run():
            try:
                work(line)
                line("")
                line("Done.")
            except Fail as e:
                self.job_error = e.message
            except Exception as e:  # keep the dashboard alive
                self.job_error = str(e)
            self.job_done = True

        if os.environ.get("WAYLAND_DISPLAY"):
            threading.Thread(target=run, daemon=True).start()
        else:
            # No desktop: pkexec asks for the password in this terminal
            self.leave()
            print(f"{title}…")
            run()
            print(self.job_error or "Done.")
            input("Press enter to go back. ")
            self.enter()

    def apply(self):
        changes = self.changes()
        if not changes:
            self.say("Nothing to apply: pick apps, tools or settings first.")
            return
        self.confirm_lines = ["Apply these changes?", ""] + [f"  · {c}" for c in changes] + [
            "", REBUILD_NOTE, "Desktop changes show fully after logging out and back in."]
        self.on_yes = self.do_apply
        self.focus = "confirm"

    def do_apply(self):
        new = self.new_settings()
        added = [t["name"] for t in entries(self.catalog, self.want, "apps") if t["key"] in self.want - self.have()]

        def work(line):
            apply_settings(new, line)
            if added:
                line(f"Installed {', '.join(added)}: open it from Apps with o, or from the launcher.")
            self.settings = load_settings()
            self.pending.clear()
            self.want = set(installed(self.settings, self.catalog))
            self.accent = rgb(ACCENTS.get(get_path(self.settings, "theme.accent", "blue"), "#42a5f5"))

        self.start_job("Applying changes", work)

    def check(self):
        self.checking, self.update_error = True, ""

        def run():
            try:
                self.update_info = check_update()
            except Fail as e:
                self.update_error = e.message
            self.checking = False

        threading.Thread(target=run, daemon=True).start()

    def install_update(self):
        info = self.update_info
        self.confirm_lines = ["Install the update?", "",
                              f"  dev-machines {info['current']} → {info['latest_version'] or info['latest_rev'][:7]}",
                              "", f"What's new: {CHANGELOG}", "Older versions stay in the boot menu."]

        def go():
            def work(line):
                status, err = run_privileged([UPDATE], friendly(line))
                check_status(status, err, "The update didn't install; nothing changed")
                self.update_info = None

            self.start_job("Updating", work)

        self.on_yes, self.focus = go, "confirm"

    # -- keys --
    def key(self, k):
        if self.focus == "confirm":
            if k in ("y", "Y"):
                self.focus = "panel"
                self.on_yes()
            elif k in ("n", "N", "esc", "q"):
                self.focus = "menu" if self.section == "apply" else "panel"
                self.say("Cancelled. Nothing was changed.")
            return
        if self.focus == "run":
            if self.job_done and k in ("esc", "enter", "q"):
                self.focus = "menu"
            elif k == "up":
                self.offset += 1
            elif k == "down":
                self.offset = max(0, self.offset - 1)
            return
        if self.focus == "search":
            if k in ("enter", "down"):
                self.focus, self.row = "panel", 0
            elif k == "esc":
                self.focus, self.search, self.row = "panel", "", 0
            elif k == "backspace":
                self.search, self.row = self.search[:-1], 0
            elif len(k) == 1 and k.isprintable():
                self.search, self.row = self.search + k, 0
            return
        if self.focus == "input":
            s = self.rows()[self.row]
            if k == "enter":
                try:
                    v = parse_value(s, self.input)
                    if v == setting_value(self.settings, s):
                        self.pending.pop(s["key"], None)
                    else:
                        self.pending[s["key"]] = v
                    self.focus = "panel"
                except Fail as e:
                    self.say(e.message)
            elif k == "esc":
                self.focus = "panel"
            elif k == "backspace":
                self.input = self.input[:-1]
            elif len(k) == 1 and k.isprintable():
                self.input += k
            return
        if k == "q" and self.focus in ("menu", "panel"):
            raise SystemExit
        if k == "a" and self.focus in ("menu", "panel"):
            self.apply()
            return
        if self.focus == "menu":
            if k in ("up", "k"):
                self.move(-1)
            elif k in ("down", "j"):
                self.move(1)
            elif k in ("enter", "right", "l"):
                self.open()
            elif k == "esc":
                raise SystemExit
            return
        # panel
        rows = self.rows()
        if k == "/" and self.section in ("apps", "tools"):
            self.focus = "search"
        elif k == "esc" and self.search:
            self.search, self.row = "", 0
        elif k in ("esc", "left", "h") and not (k in ("left", "h") and self.section == "settings"):
            self.focus = "menu"
        elif k in ("up", "k"):
            self.row = max(0, self.row - 1)
        elif k in ("down", "j"):
            self.row = min(len(rows) - 1, self.row + 1)
        elif k == "pgup":
            self.row = max(0, self.row - 10)
        elif k == "pgdn":
            self.row = min(len(rows) - 1, self.row + 10)
        elif self.section == "apps" and k == "o" and rows:
            try:
                self.say(open_app(rows[self.row]["key"])["message"])
            except Fail as e:
                self.say(e.message + (f": {e.hint}" if e.hint else "") + ".")
        elif self.section in ("apps", "tools") and k in (" ", "enter") and rows:
            key = rows[self.row]["key"]
            self.want ^= {key}
        elif self.section == "settings" and rows:
            s = rows[self.row]
            if k in ("left", "right", "h", "l", " ", "enter"):
                if s["kind"] == "text":
                    if k == "enter":
                        self.focus, self.input = "input", str(self.value(s))
                    return
                if s["kind"] == "bool":
                    v = not self.value(s)
                else:
                    ch = s["choices"]
                    step = -1 if k in ("left", "h") else 1
                    v = ch[(ch.index(self.value(s)) + step) % len(ch)]
                if v == setting_value(self.settings, s):
                    self.pending.pop(s["key"], None)
                else:
                    self.pending[s["key"]] = v
        elif self.section == "update" and k == "enter" and rows:
            if rows[self.row] == "check":
                self.check()
            else:
                self.install_update()

    def move(self, step):
        n = len(self.MENU)
        i = self.sel
        while True:
            i = (i + step) % n
            if self.MENU[i][1]:
                break
        self.sel, self.row = i, 0

    def open(self):
        sec = self.section
        if sec == "quit":
            raise SystemExit
        if sec == "apply":
            self.apply()
        elif sec == "update":
            self.focus = "panel"
            if not self.update_info and not self.checking:
                self.check()
        elif self.rows():
            self.focus = "panel"

    # -- drawing --
    def panel(self, w, h):
        """Lines for the right-hand panel: (color, text) pairs."""
        sec, out = self.section, []

        def add(text, color=FG):   # long lines wrap at word boundaries
            for part in textwrap.wrap(text, w - 2, subsequent_indent="  ") or [""]:
                out.append((color, part))
        if self.focus == "confirm":
            for i, l in enumerate(self.confirm_lines):
                add(l, BOLD + self.accent if i == 0 else FG)
            return out
        if self.focus == "run":
            add(self.job_title + ("" if self.job_done else " …"), BOLD + self.accent)
            add("")
            with self.lock:
                lines = list(self.job_lines)
            if self.job_error:
                lines += ["", "Nothing changed: " + self.job_error]
            room = h - 3
            end = max(0, len(lines) - self.offset)
            for l in lines[max(0, end - room):end]:
                add(l, RED if l.startswith("Nothing changed") else DIM)
            return out
        if sec == "overview":
            s = self.settings
            src = source() or {}
            add("This computer", BOLD + self.accent)
            add("")
            add(f"{s.get('hostName')} · user {get_path(s, 'user.name')} · {self.value(SCHEMA_BY_KEY['timeZone'])}")
            add("")
            if not self.specs or time.time() - self.specs_at > 30:   # memory, uptime, battery change
                self.specs, self.specs_at = specs(), time.time()
            for label, text in self.specs.items():
                add(f"{label:<9} {text}")
            add(f"{'Release':<9} dev-machines {version()}, from github:{src.get('owner')}/{src.get('repo')}"
                f"/{src.get('ref')}")
            add("")
            add("Ask an AI agent", BOLD + self.accent)
            add("Claude Code and Codex know dm: ask them, in any folder,", DIM)
            add('"make the accent teal and show the battery at login"', FG)
            add('"what does project dev shells do?"  "install slack"', FG)
            add("They show the plan first; you enter the password to apply.", DIM)
            return out
        if sec in ("apps", "tools"):
            rows, have = self.rows(), self.have()
            add("Desktop apps, from nixpkgs" if sec == "apps" else "Command-line tools", BOLD + self.accent)
            if self.focus == "search" or self.search:
                add(f"search: {self.search}" + ("▏" if self.focus == "search" else ""), WARM)
            else:
                add("✓ installed" + ("  (o opens it)" if sec == "apps" else "") +
                    "   + to install   − to remove   / search", DIM)
            if not rows:
                add("")
                add("Nothing matches.", DIM)
            room = h - 3
            top = min(max(0, self.row - room // 2), max(0, len(rows) - room))
            for i, t in list(enumerate(rows))[top:top + room]:
                k = t["key"]
                mark, mc = ("✓", GREEN) if k in have and k in self.want else \
                    ("+", WARM) if k in self.want else ("−", RED) if k in have else (" ", DIM)
                text = f" {mark} {t['name']:<22} {t['group']}: {t['description']}"
                color = mc if mark != " " else FG
                if self.focus in ("panel", "search") and i == self.row:
                    out.append(("SEL", text, mc))
                else:
                    out.append((color, text))
            return out
        if sec == "settings":
            add("Settings", BOLD + self.accent)
            add("")
            for i, s in enumerate(SCHEMA):
                v = self.value(s)
                changed = s["key"] in self.pending
                val = show(v)
                if self.focus == "input" and i == self.row:
                    val = self.input + "▏"
                elif s["kind"] in ("choice", "bool"):
                    val = f"‹ {val} ›"
                text = f" {s['label']:<26} {val}{'  (changed)' if changed else ''}"
                if self.focus in ("panel", "input") and i == self.row:
                    out.append(("SEL", text, WARM if changed else FG))
                else:
                    out.append((WARM if changed else FG, text))
            if self.rows():
                add("")
                add(SCHEMA[self.row]["help"], DIM)
            return out
        if sec == "update":
            add("Update", BOLD + self.accent)
            add("")
            add(f"This computer: dev-machines {version()}")
            info = self.update_info
            if self.checking:
                add("Checking for a new release…", WARM)
            elif self.update_error:
                add(self.update_error, RED)
            elif info:
                if info["update_available"]:
                    add(f"New: {info['latest_version'] or info['latest_rev'][:7]}", GREEN)
                else:
                    add("Up to date.", GREEN)
                add(f"What's new: {CHANGELOG}", DIM)
            add("")
            for i, r in enumerate(self.rows()):
                text = " Check again" if r == "check" else " Install the update"
                if self.focus == "panel" and i == self.row:
                    out.append(("SEL", text, self.accent))
                else:
                    out.append((FG, text))
            add("")
            add("Older versions stay in the boot menu, if one ever misbehaves.", DIM)
            return out
        if sec == "apply":
            ch = self.changes()
            add("Apply changes", BOLD + self.accent)
            add("")
            if not ch:
                add("Nothing picked yet.", DIM)
            for c in ch:
                add(f"  · {c}")
            add("")
            add("Enter (or a, anywhere) applies them in one rebuild.", DIM)
            return out
        if sec == "quit":
            add("Leave dm. Changes you haven't applied are dropped.", DIM)
        return out

    def footer(self):
        f = self.focus
        if f == "confirm":
            keys = [("y", "yes"), ("n", "no")]
        elif f == "run":
            keys = [("↑↓", "scroll")] + ([("esc", "back")] if self.job_done else [])
        elif f == "input":
            keys = [("enter", "ok"), ("esc", "cancel")]
        elif f == "search":
            keys = [("type", "to search"), ("enter", "to the list"), ("esc", "clear")]
        elif f == "menu":
            keys = [("↑↓", "move"), ("enter", "open"), ("a", "apply"), ("q", "quit")]
        elif self.section == "apps":
            keys = [("↑↓", "move"), ("space", "tick"), ("o", "open"), ("/", "search"), ("a", "apply"),
                    ("esc", "back")]
        elif self.section == "tools":
            keys = [("↑↓", "move"), ("space", "tick"), ("/", "search"), ("a", "apply"), ("esc", "back")]
        elif self.section == "settings":
            keys = [("↑↓", "move"), ("←→", "change"), ("enter", "type"), ("a", "apply"), ("esc", "back")]
        else:
            keys = [("↑↓", "move"), ("enter", "select"), ("esc", "back")]
        return keys

    def draw(self):
        cols, rows = shutil.get_terminal_size((100, 30))
        out = [BG]
        if self.resized:
            out.append(f"{E}[2J")
            self.resized = False
        if cols < 78 or rows < 22:
            out.append(f"{E}[H{WARM}" + fit(f"  dm needs a bigger window: at least 78×22 (now {cols}×{rows})", cols))
            out.append(f"{E}[J")
            sys.stdout.write("".join(out))
            sys.stdout.flush()
            return
        rule = FAINT + "─" * cols
        lines = []
        gap = rows >= 28
        s = self.settings
        # Header: logo, then the computer on the right
        right = f"{s.get('hostName')}  ·  dev-machines {version()}  "
        if gap:
            lines.append(" " * cols)
        lines.append(f"  {self.accent}█▀▄ █▀▄▀█{BG}" + " " * (cols - 11 - len(right)) + FG + right)
        lines.append(f"  {self.accent}█▄▀ █ ▀ █{BG}   {DIM}" + fit("dev machines", cols - 12))
        if gap:
            lines.append(" " * cols)
        lines.append(rule)
        # Cards
        pend = len(self.changes())
        info = self.update_info
        upd = "checking…" if self.checking else ("new release" if info and info["update_available"] else
                                                   "up to date" if info else "–")
        have = self.have()
        apps = {t["key"] for t in self.catalog["tools"] if t.get("app")}
        look = f"{self.value(SCHEMA_BY_KEY['theme.accent'])} · {'dark' if self.value(SCHEMA_BY_KEY['theme.dark']) else 'light'}"
        n = lambda k, word: f"{k} {word}{'' if k == 1 else 's'}"
        cards = [("LOOK", look, self.accent), ("INSTALLED", f"{n(len(have - apps), 'tool')} · {n(len(have & apps), 'app')}", FG),
                 ("UPDATES", upd, GREEN if upd == "up to date" else WARM if upd == "new release" else DIM),
                 ("PENDING", f"{pend} change{'s' if pend != 1 else ''}" if pend else "none", WARM if pend else DIM)]
        cw = (cols - 4) // 4
        if gap:
            lines.append(" " * cols)
        lines.append("  " + "".join(DIM + fit(l, cw) for l, _, _ in cards) + " " * ((cols - 4) % 4 + 2))
        lines.append("  " + "".join(c + fit(v, cw - 2) + "  " for _, v, c in cards) + " " * ((cols - 4) % 4 + 2))
        if gap:
            lines.append(" " * cols)
        lines.append(rule)
        # Body
        ph = rows - len(lines) - 2
        pw = cols - MENU_W - 2
        panel = [(None, "")] + self.panel(pw, ph)
        for r in range(ph):
            i = r - 1
            if 0 <= i < len(self.MENU):
                label, key = self.MENU[i]
                if key == "apply" and pend:
                    label = f"Apply changes ({pend})"
                if not key:
                    m = " " * MENU_W
                elif i == self.sel:
                    m = (RED + "▌" + SEL_BG + (BOLD + self.accent if self.focus == "menu" else FG)
                         + fit(" " + label, MENU_W - 2) + BG + " ")
                else:
                    m = (FG if self.focus == "menu" else DIM) + fit("  " + label, MENU_W)
            else:
                m = " " * MENU_W
            p = panel[r] if r < len(panel) else (None, "")
            if p[0] == "SEL":
                body = SEL_BG + p[2] + fit(" " + p[1], pw) + BG
            else:
                body = (p[0] or FG) + fit(" " + p[1], pw)
            lines.append(m + BG + FAINT + "│" + BG + body + BG + " ")
        lines.append(rule)
        if self.flash and time.time() < self.flash_until:
            foot = "  " + WARM + fit(self.flash, cols - 4)
        else:
            self.flash = ""
            plain = "  " + "   ".join(f"{k} {w}" for k, w in self.footer())
            foot = "  " + "   ".join(f"{WARM}{k} {DIM}{w}" for k, w in self.footer()) + " " * max(0, cols - len(plain))
        lines.append(foot)
        for r, line in enumerate(lines[:rows]):
            out.append(f"{E}[{r + 1};1H{line}{BG}{E}[K")
        sys.stdout.write("".join(out))
        sys.stdout.flush()

    # -- terminal --
    def enter(self):
        tty.setcbreak(self.fd)
        attrs = termios.tcgetattr(self.fd)
        attrs[3] &= ~termios.ECHO
        termios.tcsetattr(self.fd, termios.TCSANOW, attrs)
        sys.stdout.write(f"{E}[?1049h{E}[?25l{E}[?7l{BG}{E}[2J")
        sys.stdout.flush()
        self.resized = True

    def leave(self):
        sys.stdout.write(f"{E}[0m{E}[?7h{E}[?25h{E}[2J{E}[?1049l")
        sys.stdout.flush()
        termios.tcsetattr(self.fd, termios.TCSADRAIN, self.saved)

    def read_key(self):
        data = os.read(self.fd, 64).decode(errors="ignore")
        seqs = {f"{E}[A": "up", f"{E}[B": "down", f"{E}[C": "right", f"{E}[D": "left",
                f"{E}OA": "up", f"{E}OB": "down", f"{E}OC": "right", f"{E}OD": "left",
                f"{E}[5~": "pgup", f"{E}[6~": "pgdn", E: "esc", "\r": "enter", "\n": "enter",
                "\x7f": "backspace", "\x08": "backspace"}
        keys = []
        while data:
            for seq in sorted(seqs, key=len, reverse=True):
                if data.startswith(seq):
                    keys.append(seqs[seq])
                    data = data[len(seq):]
                    break
            else:
                if data.startswith(E):   # an unknown escape sequence: drop it
                    m = re.match(r"\x1b\[[0-9;]*[~A-Za-z]", data)
                    data = data[m.end():] if m else data[1:]
                else:
                    keys.append(data[0])
                    data = data[1:]
        return keys

    def run(self):
        self.fd = sys.stdin.fileno()
        self.saved = termios.tcgetattr(self.fd)
        signal.signal(signal.SIGWINCH, lambda *_: setattr(self, "resized", True))
        self.enter()
        try:
            while True:
                self.draw()
                busy = self.checking or (self.focus == "run" and not self.job_done) or self.flash
                ready, _, _ = select.select([self.fd], [], [], 0.2 if busy else 1.0)
                if ready:
                    for k in self.read_key():
                        self.key(k)
        except SystemExit:
            pass
        finally:
            self.leave()


def main():
    argv = sys.argv
    if len(argv) > 1 and argv[1] != "--section":
        sys.exit(cli(argv))
    if not (sys.stdin.isatty() and sys.stdout.isatty()):
        print("dm with no command opens the dashboard, which needs a terminal.\n"
              "For scripts and agents, use a command: dm commands --json lists them.", file=sys.stderr)
        sys.exit(2)
    section = argv[2] if len(argv) > 2 else None
    try:
        Dashboard(section).run()
    except Fail as e:
        print(f"dm: {e.message}" + (f" ({e.hint})" if e.hint else ""), file=sys.stderr)
        sys.exit(EXIT[e.code])


if __name__ == "__main__":
    main()
