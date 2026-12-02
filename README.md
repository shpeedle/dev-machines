# dev-machines

One command to turn a fresh Ubuntu install, desktop or VM, into my dev machine.

```bash
curl -fsSL https://raw.githubusercontent.com/shpeedle/dev-machines/main/bootstrap.sh | bash
```

That clones this repo to `~/repos/shpeedle/dev-machines` and runs `./install.sh`.
You'll be asked for your sudo password once. Built for Ubuntu 24.04.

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
| CLI | git, curl, wget, unzip, zip, tree, jq, ripgrep, fd, fzf, zsh, tmux, htop, btop |
| Build | build-essential, cmake, pkg-config, libssl-dev, shellcheck |
| Languages | Python (+ pipx, uv), Node.js LTS (nvm), Go, Rust (rustup) |
| Containers / cloud | podman, podman-compose, AWS CLI v2, OpenTofu, Terraform, gh, glab |
| Desktop apps | VS Code, Chrome, Slack, Discord, DBeaver, Podman Desktop, OBS, VLC, Flameshot, Steam, Lutris (WoW), GNOME Tweaks, Extension Manager |

zsh becomes the login shell. `~/.zshrc` is yours: it just sources the shared
config. [docs/decisions.md](docs/decisions.md) explains how each tool is installed.

## Options

```
./install.sh [--only a,b] [--skip a,b] [--desktop|--headless] [--upgrade]
```

Desktop vs VM is detected automatically: a machine that boots to a GUI counts
as a desktop.

## Adding a tool

- **apt package:** add it to `packages/apt-base.txt` and add a check in `verify.sh`.
- **GUI app:** add its Flathub ID to `packages/flatpak.txt` (verify.sh checks it automatically).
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
dotfiles/        shared shell config (symlinked)
keys/            pinned vendor signing keys
tests/           clean-container install test (also run in CI)
```

## Security

All downloads are HTTPS-only. Signatures are verified wherever the vendor
publishes them (apt repos, Flathub, the AWS CLI). Details are in
[docs/decisions.md](docs/decisions.md#security).

## License

MIT
