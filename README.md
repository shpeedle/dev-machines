# dev-machines

A complete developer workstation on NixOS: reproducible, resilient in the
age of AI. Boot the installer USB, answer a few questions, and get a
desktop with the shell, tools and coding agents set up the same way on
every computer. Updates come as tested releases, a bad one rolls back from
the boot menu, and your home folder is backed up.

**Latest release:** see [CHANGELOG.md](CHANGELOG.md) ·
[how releases work](docs/releasing.md)

## What you get

| | |
|---|---|
| **Desktop** | niri (scrolling tiling) with small, plain tools: waybar, fuzzel launcher, mako notifications, clipboard history, swaylock, tuigreet login. Files, Text Editor, image and PDF viewers, Calculator, Satty screenshots (Super+Shift+S), printing, firmware updates |
| **Shell** | zsh with Starship, autosuggestions and fzf; tmux that survives reboots (`t`); git, ripgrep, fd, eza, bat, zoxide, btop, lazygit (`lg`), delta, jq |
| **Coding agents** | Claude Code, Codex CLI, opencode, herdr: pick them in the installer |
| **Backups** | [AMPM](https://github.com/shpeedle/AMPM): the home folder to Cloudflare R2, S3, a USB disk or a NAS with restic, and restores onto a new machine (on by default) |
| **Other tools** | GitHub and GitLab CLIs, Podman, QEMU ([catalog](nix/modules/tools.json)) |
| **Apps** | Firefox; Chrome, Brave, VS Code, Zed, Slack, Discord, Spotify, OBS and more from **Get Apps** (Super+Shift+A, in `dm`); anything else from Flathub |
| **Projects** | Each project gets its own languages and versions: `dm-devshell python` (or node, go, rust, c) writes a `flake.nix` that direnv loads on `cd`; `, cmd` runs any command once without installing it |

Why each piece is set up the way it is: [docs/decisions.md](docs/decisions.md).
Hotkeys and shortcuts: [docs/hotkeys/](docs/hotkeys/README.md).

## Install

You need a 64-bit PC that boots in UEFI mode, with Secure Boot off, and a
USB stick of 2 GB or more. **The install erases the whole disk.**

1. Download `dev-machines-installer-<version>.iso` from the
   [latest release](https://github.com/shpeedle/dev-machines/releases/latest)
   (about 1.8 GB). To check the download, put `SHA256SUMS` from the same
   page next to it and run `sha256sum -c SHA256SUMS`.
2. Write it to the USB stick with [balenaEtcher](https://etcher.balena.io)
   (Windows, macOS, Linux) or GNOME Disks (Restore Disk Image).
3. Boot the computer from the stick (its boot menu key is usually F12, F11
   or Esc). The installer covers Wi-Fi, your account, time zone, look,
   tools, the disk and disk encryption, then installs. It needs internet:
   it downloads the system as it installs.

To build the same image from source instead, on a machine with Nix:
`nix build github:shpeedle/dev-machines/stable#iso` (it lands in
`result/iso/`).

Details, the text installer and testing in a VM:
[nix/installer/README.md](nix/installer/README.md).

## After installing

| To | Do |
|---|---|
| Apps, tools, theme, login screen, updates | `dm` (or **Dev Machines** in the launcher; **Get Apps**, Super+Shift+A, opens it at Apps) |
| The same from the command line or an AI agent | `dm add slack`, `dm set theme.accent=teal`, `dm update`; Claude Code and Codex know `dm` already |
| Set up backups | `ampm` |
| Undo a bad update | pick the previous entry in the boot menu |

A machine follows the `stable` branch, which moves only when a version is
released, so work in progress never reaches it. Its version is in
`/etc/dev-machines-version` and in the boot menu. Its settings are in
`/etc/nixos/settings.json`; `/etc/nixos/configuration.nix` takes any
other NixOS option. `~/.zshrc` and `~/.gitconfig` stay yours: they include
the shared config from `dotfiles/` and are never overwritten.

## Working on this repo

```bash
nix flake check --no-build            # every machine, the installer and templates evaluate
nix build .#iso                       # the installer image
nix/installer/test-vm.sh iso          # try the installer in a VM
nix/release.sh                        # release VERSION (docs/releasing.md)
```

- **A tool any machine can pick:** an entry in `nix/modules/tools.json`
  (`"app": true` puts it in Get Apps instead). The installer, `dm` and CI
  all read it.
- **Something every machine gets:** the matching `nix/modules/*.nix`.
- **A project dev-shell kind:** `templates/<kind>/`.
- New files must be `git add`ed before a flake build sees them.

CI evaluates everything and builds a whole installed machine on every push.
Ideas for later: [docs/roadmap.md](docs/roadmap.md).

My own desktop and laptop are configured straight from this repo
(`nix/hosts/`, rebuilt with `nixos-rebuild switch --flake .#desktop --sudo`);
see [docs/nixos.md](docs/nixos.md). The old Ubuntu setup is on the
[`ubuntu`](https://github.com/shpeedle/dev-machines/tree/ubuntu) branch.

```
flake.nix         machines (desktop, laptop, ci), the installer image, templates
VERSION           the release version; CHANGELOG.md says what changed
nix/modules/      the NixOS module (devMachines.* settings) and tools.json
nix/home/         per-user config via home-manager: dotfiles, niri, bar and launcher
nix/installer/    installer USB: graphical app, text wizard, VM test
nix/pkgs/         dm (apps, settings, updates; AGENTS.md for AI agents), wallpaper
nix/hosts/        my own machines, and the CI machine
templates/        project dev shells (dm-devshell)
dotfiles/         shared zsh, git, tmux, starship config
docs/             decisions, releasing, roadmap, hotkeys
```

## License

MIT. Built on [NixOS](https://nixos.org),
[home-manager](https://github.com/nix-community/home-manager),
[niri](https://github.com/YaLTeR/niri), [waybar](https://github.com/Alexays/Waybar),
[fuzzel](https://codeberg.org/dnkl/fuzzel), [mako](https://github.com/emersion/mako)
and [swaylock](https://github.com/swaywm/swaylock).
