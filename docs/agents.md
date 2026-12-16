# This computer, for AI agents

This is a dev-machines computer: Ubuntu with GNOME, set up from the
dev-machines repo's `ubuntu-next` branch (a checkout on this machine; `dm status`
shows where). `dm` installs and removes apps and tools, changes GNOME
settings and updates the setup. Use `dm` for anything below: don't run apt,
flatpak or the repo's scripts yourself for these.

## Start here

```bash
dm commands --json   # every command, flags and exit codes
dm status --json     # version, specs (CPU, memory, graphics, disk, battery), settings, modules, tools, apps
dm settings --json   # every setting: value, allowed values, what it does
dm list --json       # apps and tools: key, name, how it installs, installed or not
```

`dm` with no command is the dashboard for people (it needs a terminal); you
can suggest it: "run `dm` in a terminal".

## Rules

- **Output.** With `--json`, stdout is one JSON document: `{"ok": true, ...}` or
  `{"ok": false, "error": {"code", "message", "hint"}}`.
- **Show the plan, then ask.** `dm set`, `dm add`, `dm remove`, `dm update` and
  `dm upgrade` change nothing without `--yes`: they exit 3
  (`confirmation_required`) with `plan.changes`. Tell the person what will
  change, and rerun with `--yes` only after they agree. `--dry-run` shows the
  plan and exits 0.
- **Batch.** One command can carry several changes (`dm set a=1 b=2`,
  `dm add slack pscale`): one password prompt, one run.
- **The password is the person's.** Installing runs sudo. Without a
  terminal (as you run it), a password window opens on their screen. If it's
  cancelled, dm exits 6 (`not_authorized`) and nothing changed.
- **If a step fails**, the others still ran: dm exits 1. Read
  `dm log --json` (dm's own steps) or `dm log install --json` (the
  installer) to explain why.
- **Removing a module tool** (installs_with: `module`, like go or podman) only
  stops dm from updating it; it stays installed. Say so.
- **New Flatpak apps and GNOME extensions** show in the app grid after
  logging out and back in; tell the person.

## Exit codes

0 ok · 1 failed · 2 usage · 3 confirmation_required · 4 not_found ·
6 not_authorized · 130 cancelled

## Settings `dm set` changes

| Key | Values | What it does |
|---|---|---|
| `theme.accent` | blue teal green yellow orange red pink purple slate brown | GNOME's accent color and the matching Yaru theme |
| `theme.dark` | on / off | Dark or light style |
| `clock.24h` | on / off | 24-hour clock in the top bar |
| `battery.percentage` | on / off | Battery level as a number in the top bar |
| `keyboardLayout` | XKB name like `us`, `de` | Keyboard layout (replaces the input sources) |
| `timeZone` | like `Europe/Berlin` | Time zone (asks for the password) |

`dm settings --json` is the source of truth; on a machine without GNOME only
the time zone is there.

## Common tasks

```bash
dm set theme.accent=teal theme.dark=off --json        # plan (exit 3)
dm set theme.accent=teal theme.dark=off --yes --json  # after the person agrees
dm list apps --json
dm add slack pscale --yes --json      # desktop apps and command-line tools alike
dm remove steam --yes --json
dm open slack --json                  # start an installed app (no --yes needed: it changes nothing)
dm update --check --json              # new commits for this machine's setup?
dm update --yes --json                # pull them and re-run the installer
dm log -n 60 --json                   # why did the last change fail?
dm keys clipboard --json              # look up hotkeys (docs/hotkeys)
```

## The desktop, if asked

- GNOME with PaperWM (scrolling tiling), Clipboard Indicator (Super+Shift+V),
  Caffeine (Super+Alt+C) and other extensions: `dm keys WORDS` searches the
  cheat sheets in the repo's `docs/hotkeys/`.
- Anything not covered by `dm`: explain the change (apt, gsettings, a file
  in the home folder) and let the person run it. To offer something to every
  dev-machines computer, it belongs in the repo: `lib/catalog.json` for an
  app or tool, `modules/` for setup.
