# dev-machines

One command to turn a fresh Ubuntu install, desktop or VM, into my dev machine.

```bash
curl -fsSL https://raw.githubusercontent.com/shpeedle/dev-machines/ubuntu/bootstrap.sh | bash
```

That clones this repo's `ubuntu` branch to `~/repos/shpeedle/dev-machines` and
opens **`dm`**, a dashboard in the terminal, with the usual apps and tools
ticked: untick what this machine doesn't need and press `a` to install. You'll
be asked for your sudo password once. Built for Ubuntu 24.04 and 26.04 LTS
(both tested in CI).

## dm: apps, tools, settings and updates

Run **`dm`** for the dashboard (the same one as the NixOS version of
dev-machines): an Overview with the machine's specs, **Apps** and **Tools** to
tick and apply, GNOME **Settings** (accent color, dark style, clock, keyboard,
time zone) and **Update**. Its keys are in
[docs/hotkeys/shell.md](docs/hotkeys/shell.md#the-dm-dashboard). Every action
is also a command, with `--json` for scripts and AI agents:

```bash
dm status            # version, specs, settings, modules, tools, apps
dm list              # apps and tools: * = installed
dm add slack pscale  # install (shows the plan, asks, then sudo)
dm remove steam      # uninstall (a module tool only stops being updated)
dm set theme.accent=teal theme.dark=off
dm update            # git pull + re-run the installer for this machine's modules
dm upgrade           # same, and move every tool to its newest release
dm open slack        # start an installed app
dm log               # what the last change did
dm verify            # installed versions
dm keys split        # search the hotkey cheat sheets
```

What's installed is read from the system (dpkg, Flatpak, mise), so `dm` shows
apps you installed by hand too, if they're in its catalog
(`lib/catalog.json`). The modules a machine runs are saved in
`~/.config/dev-machines/modules`; the mise tools picked in dm, in
`~/.config/mise/conf.d/dev-machines.toml`.

**AI agents:** Claude Code (a skill) and Codex (`~/.codex/AGENTS.md`) learn
`dm` from [docs/agents.md](docs/agents.md), so "install slack and make the
accent teal" works in any folder. They show the plan first, and a password
window asks you before anything changes.

Change the repo, push, then run `dm update` on each machine.

Shell config (`dotfiles/`) is symlinked into `~/.config/dev-machines/`, so
changes to it reach every machine as soon as it pulls.

## What's installed

| Group | Tools |
|---|---|
| CLI (apt) | git, curl, wget, unzip, zip, jq, zsh, tmux, htop |
| CLI (latest, via mise) | ripgrep, fd, fzf, eza, bat, zoxide, btop, shellcheck, starship (prompt), lazygit (`lg`), delta (git diffs) |
| Build | build-essential, cmake, pkg-config, libssl-dev |
| Languages | Python (+ pipx, uv), Node.js LTS and pnpm (mise), Go, Rust (rustup) |
| Security | automatic security updates; optional Ubuntu Pro (`sudo pro attach`) for universe packages like podman |
| VMs | QEMU/KVM, qemu-img, UEFI firmware |
| Containers / cloud | podman, podman-compose, AWS CLI v2, OpenTofu, Terraform, gh, glab |
| Sessions | tmux with tmux-resurrect/continuum (terminal sessions survive reboots; `t` attaches) |
| GNOME (desktop) | PaperWM scrolling tiling, Clipboard Indicator (clipboard history, Super+Shift+V), Vitals, Caffeine, Just Perfection, Blur my Shell, Executor (script output in the top bar), Another Window Session Manager (restores apps, windows, workspaces at login; waiting on a GNOME 50 version) |
| Desktop apps (picked in dm) | VS Code, Chrome, Chromium, Brave, ChatGPT, Slack, Discord, DBeaver, Podman Desktop, OBS, VLC, Flameshot, Steam, Lutris (WoW), Extension Manager, NordVPN, balenaEtcher |
| Other tools (picked in dm) | Claude Code, Codex, opencode, herdr, PlanetScale CLI, PostgreSQL client |
| Prompt | Starship: the catppuccin powerline preset in desktop terminals (Symbols Nerd Font), the plain one over SSH |

Most of these are ticked by default and can be unticked in `dm`; the
catalog says which (`"default": true`). zsh becomes the login shell.
`~/.zshrc` is yours: it just sources the shared config. [docs/decisions.md](docs/decisions.md) explains how each tool is installed.

**Hotkeys and shortcuts** for all of it (PaperWM, GNOME, zsh, tmux, lazygit)
are in [docs/hotkeys/](docs/hotkeys/README.md), one file per area.

## Options

```
./install.sh [--only a,b] [--skip a,b] [--desktop|--headless] [--upgrade]
```

Desktop vs VM is detected automatically: a machine that boots to a GUI counts
as a desktop.

## Adding a tool

- **An app or tool to pick in dm:** add an entry to `lib/catalog.json`: a
  Flathub ID (`"flatpak"`), a mise tool (`"mise"`), apt packages (`"apt"`,
  with `"script": "apps/<key>.sh"` when it needs a vendor repo; the script
  takes `install` or `remove`), or a module. `tests/dm-test.sh` checks it.
- **A CLI tool on every machine:** add it to `dotfiles/mise.toml` (latest
  stable, moved by `dm upgrade`) and a check in `verify.sh`.
- **apt package on every machine:** only for packages from Ubuntu "main" or
  ones that must match the OS. Add it to `packages/apt-base.txt`.
- **GNOME extension:** add its UUID to `packages/gnome-extensions.txt`.
- **New module:** add `modules/<name>.sh` and a row (name, one-line
  description, flags) to `lib/modules.sh`, in run order, and an entry with
  `"module"` to `lib/catalog.json` unless it's `required`. Modules must be
  safe to re-run.

## Layout

```
bootstrap.sh     curl | bash entry: install git and python3, clone, open dm setup
install.sh       runs this machine's modules, in order
bin/dm           dashboard + commands (Python, no libraries; linked to ~/.local/bin/dm)
lib/catalog.json apps and tools dm offers, and how each installs
lib/modules.sh   module list: order, descriptions, required/desktop-only
verify.sh        version table for the modules' tools
modules/         one script per tool group
apps/            install/remove scripts for apps from vendor repos or GitHub
packages/        apt package lists, GNOME extensions
dotfiles/        shared shell and git config (symlinked)
docs/hotkeys/    hotkey cheat sheets, one file per area
keys/            pinned vendor signing keys
tests/           dm and catalog checks, clean-container install test (both in CI)
docs/agents.md   what AI agents learn about dm
```

## Security

All downloads are HTTPS-only. Signatures are verified wherever the vendor
publishes them (apt repos, Flathub, the AWS CLI). Details are in
[docs/decisions.md](docs/decisions.md#security).

## License

MIT
