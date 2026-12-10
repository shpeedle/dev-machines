# This computer, for AI agents

This is a dev-machines computer: NixOS with the niri desktop, set up by the
dev-machines installer (https://github.com/shpeedle/dev-machines). Its settings
live in `/etc/nixos/settings.json`; `dm` changes them and rebuilds the system.
Use `dm` for anything below: don't edit settings.json or the Nix files by hand,
and don't run nixos-rebuild yourself.

## Start here

```bash
dm commands --json   # every command, flags and exit codes
dm status --json     # version, specs (CPU, memory, graphics, disk, battery), settings, tools, apps
dm settings --json   # every setting: value, allowed values, what it does
dm list --json       # apps and tools: key, name, installed or not
```

`dm` with no command is the dashboard for people (it needs a terminal); you
can suggest it: "run `dm`, or open Dev Machines from the launcher".

## Rules

- **Output.** With `--json`, stdout is one JSON document: `{"ok": true, ...}` or
  `{"ok": false, "error": {"code", "message", "hint"}}`.
- **Show the plan, then ask.** `dm set`, `dm add`, `dm remove` and `dm update`
  change nothing without `--yes`: they exit 3 (`confirmation_required`) with
  `plan.changes`. Tell the person what will change, and rerun with `--yes`
  only after they agree. `--dry-run` shows the plan and exits 0.
- **Batch.** One command can carry several changes (`dm set a=1 b=2`,
  `dm add slack zoom`): each applying command is one rebuild, which takes
  from seconds to several minutes when new things download.
- **The password is the person's.** Applying runs pkexec, which opens a
  password window on their screen. If it's dismissed, dm exits 6
  (`not_authorized`) and nothing changed.
- **If a rebuild fails**, nothing changed (the old settings come back). Read
  `dm log apply --json` to explain why.
- **Desktop changes** (accent, style, bar) show fully after logging out and
  back in; tell the person.
- **Going back.** Every rebuild is a boot menu entry; picking an older one at
  boot undoes a change for that boot.

## Exit codes

0 ok · 1 failed · 2 usage · 3 confirmation_required · 4 not_found ·
5 not_configured (set up from a repo, not the installer: no settings.json) ·
6 not_authorized · 130 cancelled

## Settings `dm set` changes

| Key | Values | What it does |
|---|---|---|
| `theme.accent` | blue teal green yellow orange red pink purple | Bar, launcher, notifications, window border, login screen |
| `theme.dark` | on / off | Dark or light style |
| `greeter.greeting` | text (empty: the computer's name) | Line above the login prompt |
| `greeter.battery` | on / off | Battery level on the login screen (default: on for laptops) |
| `timeZone` | like `Europe/Berlin` | Time zone |
| `keyboardLayout` | XKB name like `us`, `de` | Keyboard layout |
| `editor` | neovim / none | Terminal editor and $EDITOR |
| `projectShells` | on / off | direnv dev shells per project, `, cmd` to run anything |

`dm settings --json` is the source of truth; it may list more.

## Common tasks

```bash
dm set theme.accent=teal greeter.battery=on --json        # plan (exit 3)
dm set theme.accent=teal greeter.battery=on --yes --json  # after the person agrees
dm list apps --json
dm add slack zoom --yes --json        # desktop apps and command-line tools alike
dm remove steam --yes --json
dm open slack --json                  # start an installed app (no --yes needed: it changes nothing)
dm update --check --json              # is there a newer release? (changelog link included)
dm update --yes --json                # install it
dm log apply -n 60 --json             # why did the last change fail?
```

## The desktop, if asked

- niri (scrolling tiling). Keys: Super+Shift+/ shows them all; Super (tap) or
  Super+Space opens the launcher (fuzzel); Super+Shift+A opens Get Apps (`dm`).
- Top bar: waybar. Its first entry runs `~/.local/bin/bar-status` every 30
  seconds and shows what it prints; that script is the person's to edit (you
  may edit it when asked; no rebuild needed). Clicking the bar opens small
  terminal tools in floating windows: Wi-Fi nmtui, volume wiremix,
  Bluetooth bluetui, clock calcurse, the status script btop.
- Notifications: mako. Lock: swaylock. Login: tuigreet.
- Anything not covered by `dm` (other NixOS options): `/etc/nixos/configuration.nix`,
  applied with `sudo nixos-rebuild switch --flake /etc/nixos`. Explain the change
  and let the person run it.
- Per-project compilers and runtimes go in the project's `flake.nix`
  (`dm-devshell python` starts one), not in system settings.
