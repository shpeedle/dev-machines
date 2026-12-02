# dev-machines

One command to turn a fresh Ubuntu install, desktop or VM, into my dev machine.

```bash
curl -fsSL https://raw.githubusercontent.com/shpeedle/dev-machines/main/bootstrap.sh | bash
```

That clones this repo to `~/repos/shpeedle/dev-machines` and runs `./install.sh`.
You'll be asked for your sudo password once. Built for Ubuntu 24.04 and 26.04 LTS (both tested in CI).

## Updating machines

Change the repo, push, then on each machine run:

```bash
dm update     # git pull + re-run the installer (installs anything new)
dm upgrade    # same, and moves tools to their latest versions
dm verify     # show installed versions
```

Shell config (`dotfiles/`) is symlinked into `~/.config/dev-machines/`, so
changes to it reach every machine as soon as it pulls.

## What's installed

| Group | Tools |
|---|---|
| CLI (apt) | git, curl, wget, unzip, zip, jq, zsh, tmux, htop |
| CLI (latest, via mise) | ripgrep, fd, fzf, eza, bat, zoxide, btop, shellcheck, starship (prompt), lazygit (`lg`), delta (git diffs) |
| Build | build-essential, cmake, pkg-config, libssl-dev |
| Languages | Python (+ pipx, uv), Node.js LTS (nvm), Go, Rust (rustup) |
| Security | automatic security updates; optional Ubuntu Pro (`sudo pro attach`) for universe packages like podman |
| VMs | QEMU/KVM, qemu-img, UEFI firmware |
| Containers / cloud | podman, podman-compose, AWS CLI v2, OpenTofu, Terraform, gh, glab |
| Sessions | tmux with tmux-resurrect/continuum (terminal sessions survive reboots; `t` attaches) |
| GNOME (desktop) | PaperWM scrolling tiling, Clipboard Indicator (clipboard history, Super+Shift+V), Vitals, Caffeine, Desktop Widgets, Just Perfection, Blur my Shell, Executor (script output in the top bar), Another Window Session Manager (restores apps, windows, workspaces at login; waiting on a GNOME 50 version) |
| Desktop apps | VS Code, Chrome, Slack, Discord, DBeaver, Podman Desktop, OBS, VLC, Flameshot, Steam, Lutris (WoW), GNOME Tweaks, Extension Manager |

zsh becomes the login shell. `~/.zshrc` is yours: it just sources the shared
config. [docs/decisions.md](docs/decisions.md) explains how each tool is installed.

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
- **Anything else:** add `modules/<name>.sh`, list it in `MODULES` in
  `install.sh`, and add a check in `verify.sh`. Modules must be safe to re-run.

## Layout

```
bootstrap.sh     curl | bash entry: install git, clone, run install.sh
install.sh       runs modules/ in order
verify.sh        version table for every tool
bin/dm           update / upgrade / verify (linked to ~/.local/bin/dm)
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
