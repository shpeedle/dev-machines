# dev-machines

One command to turn a fresh Ubuntu install, desktop or VM, into my dev machine.

```bash
curl -fsSL https://raw.githubusercontent.com/shpeedle/dev-machines/main/bootstrap.sh | bash
```

That clones this repo to `~/repos/shpeedle/dev-machines`, shows a checklist of
modules (everything ticked; untick what this machine doesn't need), then runs
`./install.sh`. You'll be asked for your sudo password once. Built for Ubuntu 24.04 and 26.04 LTS (both tested in CI).

## Updating machines

Run **`dm`** for a menu: status, update, upgrade, choose modules, versions,
hotkey cheat sheets. Every item is also a command:

```bash
dm status       # new commits on GitHub, modules, outdated tools, last run
dm update       # git pull + install/configure this machine's modules
dm upgrade      # same, and moves tools to their latest versions
dm select       # checklist of modules for this machine, then install
dm add go rust  # add modules and install them now
dm drop qemu    # stop managing a module (doesn't uninstall it)
dm list         # modules: chosen / installed
dm verify       # installed versions
dm keys split   # search the hotkey cheat sheets
```

Each machine's module choice is saved in `~/.config/dev-machines/modules`
(no file = every module). New modules added to the repo later show up in
`dm status` as available; they're installed only after `dm add` or
`dm select`.

Change the repo, push, then run `dm update` on each machine.

Shell config (`dotfiles/`) is symlinked into `~/.config/dev-machines/`, so
changes to it reach every machine as soon as it pulls.

## What's installed

| Group | Tools |
|---|---|
| CLI (apt) | git, curl, wget, unzip, zip, jq, zsh, tmux, htop |
| CLI (latest, via mise) | ripgrep, fd, fzf, eza, bat, zoxide, btop, shellcheck, starship (prompt), lazygit (`lg`), delta (git diffs), herdr (workspaces for AI coding agents) |
| Build | build-essential, cmake, pkg-config, libssl-dev |
| Languages | Python (+ pipx, uv), Node.js LTS (nvm), Go, Rust (rustup) |
| Security | automatic security updates; optional Ubuntu Pro (`sudo pro attach`) for universe packages like podman |
| VMs | QEMU/KVM, qemu-img, UEFI firmware |
| Containers / cloud | podman, podman-compose, AWS CLI v2, OpenTofu, Terraform, gh, glab |
| Sessions | tmux with tmux-resurrect/continuum (terminal sessions survive reboots; `t` attaches) |
| GNOME (desktop) | PaperWM scrolling tiling, Clipboard Indicator (clipboard history, Super+Shift+V), Vitals, Caffeine, Just Perfection, Blur my Shell, Executor (script output in the top bar), Another Window Session Manager (restores apps, windows, workspaces at login; waiting on a GNOME 50 version) |
| Desktop apps | VS Code, Chrome, Chromium, Brave, Slack, Discord, DBeaver, Podman Desktop, OBS, VLC, Flameshot, Steam, Lutris (WoW), GNOME Tweaks, Extension Manager |

zsh becomes the login shell. `~/.zshrc` is yours: it just sources the shared
config. [docs/decisions.md](docs/decisions.md) explains how each tool is installed;
[docs/roadmap.md](docs/roadmap.md) lists ideas for later.

**Hotkeys and shortcuts** for all of it (PaperWM, GNOME, zsh, tmux, lazygit)
are in [docs/hotkeys/](docs/hotkeys/README.md), one file per area.

## Options

```
./install.sh [--only a,b] [--skip a,b] [--desktop|--headless] [--upgrade]
```

Desktop vs VM is detected automatically: a machine that boots to a GUI counts
as a desktop.

## Adding a tool

- **CLI tool:** add it to `dotfiles/mise.toml` (latest stable, auto-updated by
  `dm upgrade`) and add a check in `verify.sh`.
- **apt package:** only for packages from Ubuntu "main" or ones that must match
  the OS. Add it to `packages/apt-base.txt`.
- **GUI app:** add its Flathub ID to `packages/flatpak.txt` (verify.sh checks it automatically).
- **GNOME extension:** add its UUID to `packages/gnome-extensions.txt`.
- **New module:** add `modules/<name>.sh` and a row (name, one-line
  description, flags) to `lib/modules.sh`, in run order. Machines with a saved
  module choice see it in `dm status` and opt in with `dm add <name>`.
- **Anything else:** add `modules/<name>.sh`, list it in `MODULES` in
  `install.sh`, and add a check in `verify.sh`. Modules must be safe to re-run.

## Layout

```
bootstrap.sh     curl | bash entry: install git, clone, run install.sh
install.sh       runs this machine's chosen modules, in order
lib/modules.sh   module list: order, descriptions, required/desktop-only
verify.sh        version table for every tool
bin/dm           menu (TUI) + commands: status, update, select, add… (linked to ~/.local/bin/dm)
modules/         one script per tool group
packages/        apt package lists
dotfiles/        shared shell and git config (symlinked)
docs/hotkeys/    hotkey cheat sheets, one file per area
keys/            pinned vendor signing keys
tests/           clean-container install test (also run in CI)
```

## Security

All downloads are HTTPS-only. Signatures are verified wherever the vendor
publishes them (apt repos, Flathub, the AWS CLI). Details are in
[docs/decisions.md](docs/decisions.md#security).

## License

MIT
