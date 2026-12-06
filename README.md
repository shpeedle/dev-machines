# dev-machines

My dev machines as a NixOS config: the niri desktop with Dux Shell, the
shell setup, and the tools picked for each machine. One flake
(`flake.nix` + `nix/`) describes every machine; a rebuild makes a machine
match it, and a bad update rolls back from the boot menu.

The Ubuntu version (shell scripts, `dm`) is kept on the
[`ubuntu`](https://github.com/shpeedle/dev-machines/tree/ubuntu) branch.

## Install

- **Any computer:** the installer USB asks a few questions (user, desktops,
  theme, tools, disk) and installs. Build it with `nix build .#iso`; details
  in [nix/installer/README.md](nix/installer/README.md).
- **My own desktop and laptop:** `nix/hosts/desktop`, `nix/hosts/laptop`,
  with shared choices in `nix/hosts/shpeedle.nix`. Manual install steps and
  VM testing: [docs/nixos.md](docs/nixos.md).

## Updating

```bash
# My machines (from this repo)
cd ~/repos/shpeedle/dev-machines
git pull
nixos-rebuild switch --flake .#desktop --sudo   # .#laptop on the laptop

# Newer packages: update the pins, switch, commit flake.lock
nix flake update && nixos-rebuild switch --flake .#desktop --sudo

# Installer machines: the newest release
dm-update
```

Installer machines follow the `stable` branch, which moves only when a
version is released (`VERSION`, `CHANGELOG.md`, `nix/release.sh`); see
[docs/releasing.md](docs/releasing.md). A machine's version is in
`/etc/dev-machines-version` and its boot menu.

Installer machines also get the **Dev Machines** app: checkboxes for
desktops, tools and theme, which edit `/etc/nixos/settings.json` and
rebuild. Apps (Chrome, Slack, Spotify, …) are in **Get Apps**: Super+Shift+A,
or `dm-apps add slack` in a terminal; it opens by itself at the first login.

## What's installed

| Group | Tools |
|---|---|
| Everywhere | zsh (Starship prompt, autosuggestions, fzf), tmux with resurrect/continuum (`t`), git, ripgrep, fd, eza, bat, zoxide, btop, lazygit (`lg`), delta, jq |
| Desktop | niri (scrolling tiling) with Dux Shell (bar, launcher, dock, notifications, clipboard history, lock and login screens); Files, Text Editor, image and PDF viewers, Calculator; Satty screenshots (Super+Shift+S); printing (Print Settings); firmware updates |
| Tools, picked per machine | Python, Node.js, Go, Rust, Java, build tools, Podman, QEMU, Claude Code, Codex CLI, opencode, herdr, AMPM backups, gh, glab, AWS CLI, OpenTofu, kubectl ([catalog](nix/modules/tools.json)) |
| Apps | Firefox from the installer; Chrome, Brave, VS Code, Zed, Slack, Discord, Spotify, OBS and more from Get Apps (`"app": true` in the [catalog](nix/modules/tools.json)); anything else from Flathub via GNOME Software |
| Projects | `dm-devshell python` (node, go, rust, c, java, cloud) gives a project its own tools in `flake.nix`, loaded by direnv on `cd`; `, cmd` runs a command once |

The settings that choose all this are `devMachines.*`, listed in
[nix/modules/default.nix](nix/modules/default.nix).

`~/.zshrc` and `~/.gitconfig` are yours: they include the shared config from
`dotfiles/` and are never overwritten. [docs/decisions.md](docs/decisions.md)
explains how things are set up; [docs/roadmap.md](docs/roadmap.md) lists
ideas for later.

**Hotkeys and shortcuts** (niri, zsh, tmux, lazygit) are in
[docs/hotkeys/](docs/hotkeys/README.md), one file per area.

## Adding things

- **A tool any machine can pick:** an entry in `nix/modules/tools.json`
  (the installer, its text wizard and the Dev Machines app all read it;
  `"app": true` puts it in Get Apps instead).
- **Something every machine gets:** `environment.systemPackages` in the
  matching `nix/modules/*.nix`.
- **Just my machines:** `nix/hosts/shpeedle.nix`.
- **A project dev-shell kind:** `templates/<kind>/flake.nix` and `.envrc`.

New files must be tracked by git (`git add`) before a flake build sees them.

## Layout

```
flake.nix         machines (desktop, laptop, ci), the installer ISO, templates
VERSION           this release's version; CHANGELOG.md says what changed
nix/modules/      the dev-machines NixOS module (devMachines.* settings)
nix/home/         per-user config via home-manager: dotfiles, niri, Dux Shell
nix/hosts/        my machines: hardware and personal choices
nix/installer/    installer USB: graphical app, text wizard, VM test
nix/pkgs/         packages built here (wallpaper, Dev Machines app, Get Apps)
templates/        project dev shells (dm-devshell)
dotfiles/         shared zsh, git, tmux, starship config
docs/             decisions, roadmap, releasing, hotkeys, own-machine setup
```

## License

MIT
