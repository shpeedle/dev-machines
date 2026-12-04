# Decisions

Why each tool is installed the way it is. Add an entry when you add a tool or
change how one is installed.

## General principles

- **Latest stable releases, for security and features.** Ubuntu LTS freezes
  package versions at release. Only packages in Ubuntu **main** get guaranteed
  security fixes from Canonical; **universe** packages are community-maintained,
  with no guarantee. So:
  - **apt (Ubuntu)** is used only for "main" packages (git, curl, zsh, tmux,
    jq, build tools) and things that must match the OS (libssl-dev).
  - **Vendor apt repos or installers** cover languages and cloud tools.
  - **mise** covers other CLI tools (`dotfiles/mise.toml`).
  - **Exception: Podman** stays on Ubuntu's universe package (4.9 on 24.04),
    because Podman's developers publish no Ubuntu packages. Optional Ubuntu
    Pro (esm-apps) provides its security patches.
  - **Exception: zsh-autosuggestions** comes from universe too: a small zsh
    script, not in mise's registry, whose Ubuntu version is upstream's latest
    release (0.7.1).
- **Idempotent modules.** Re-running is always safe. "Install if missing" is
  the default; `--upgrade` opts into moving to the latest version.
- **Change once, update everywhere.** Each machine has a clone of the repo,
  and `dm update` pulls and re-applies it. Shared shell config is *symlinked*
  from the repo rather than copied, so it can't drift. An earlier design
  appended lines to a copied env file; edits there would never reach machines
  that were already set up.
- **One shell hook.** rc files get a single line that sources the repo's
  config. `~/.zshrc` is never overwritten, so personal tweaks don't conflict
  with updates.
- **Latest by default.** Machines set up months apart can differ until
  `dm upgrade`. Set `NODE_VERSION=22` or `GO_VERSION=1.25.4` on the command
  line if a specific version is needed.
- **Keep it simple.** No per-machine config, and no state tracking. Add those
  only when a real need shows up.
- **amd64 and arm64.** Arch-specific downloads use `dpkg --print-architecture`
  or `uname -m`, so ARM VMs (e.g. on Apple Silicon hosts) work too.

- **NixOS installs: languages per project, not system-wide.** Machines set
  up with the installer get only core utilities globally (git, neovim,
  direnv, terminal, plus picked CLIs like gh and Claude Code). Compilers,
  runtimes and cloud CLIs go in each project's `flake.nix` (`dm-devshell`,
  `templates/`), loaded by direnv on `cd`; `, cmd` runs anything once. This
  is the Nix way: projects pin their own versions and the system stays
  small. shpeedle's own two machines keep their global toolchains
  (`projectShells = false`) until moved over on purpose. A "install tools
  after the first start" option was tried and dropped: it saved little,
  since the desktop, not the toolchains, is most of the download.

## Security

- **Trust root: the GitHub repo.** `bootstrap.sh` and `dm update` run `main`
  with sudo, so the GitHub account needs 2FA, and nobody else gets push access.
- **HTTPS only.** Every download goes through `dl()` (`lib/common.sh`), which
  refuses plain-http redirects and requires TLS 1.2 or newer.
- **Signatures wherever the vendor publishes them.** Apt and Flathub verify
  signed repos. Third-party apt keys are scoped with `signed-by` rather than
  trusted globally. The AWS CLI zip is PGP-verified against a pinned key.
- **mise tools** are checked against upstream checksums, and against
  signatures or provenance (cosign, SLSA, GitHub attestations, minisign)
  where the project publishes them.
- **Checksum only:** glab (GitLab's `checksums.txt`) and Go (sha256 from go.dev's release feed). Go's `.asc`
  signatures exist, but the signing key isn't documented anywhere to check it
  against.
- **Vendor install scripts** (rustup, uv, nvm) are fetched over HTTPS and run,
  as each vendor documents. That relies on TLS and the vendor's site, not on a
  signature.

## Per tool

| Tool | Method | Why |
|---|---|---|
| Base CLI and build deps | apt | Stable, fast, updated by `apt upgrade`. |
| Security updates | unattended-upgrades + optional **Ubuntu Pro** (`modules/security.sh`) | Ubuntu applies security patches automatically. Pro's esm-apps adds Canonical patches for universe packages, which covers Podman since it can't be newer on 24.04. Pro is free for personal use on up to 5 machines (VMs count). **Optional, and not attached yet.** The installer attaches only when given `UBUNTU_PRO_TOKEN`; otherwise it prints a reminder. To attach a machine by hand, run `sudo pro attach`. Desktops benefit most (media codecs, Flatpak); save the 5 slots for them. The token is never stored in the repo. On the first desktop, 22 esm-apps-only security fixes were pending (podman, buildah, flatpak, ffmpeg libraries, pip). |
| QEMU | Ubuntu apt (main) | System-level and in main, so Canonical patches it. Installs only this machine's architecture (`qemu-system-x86` or `-arm`), `qemu-utils` and UEFI firmware. The user joins the `kvm` group so KVM acceleration works over SSH too. Cross-architecture container emulation (`qemu-user-static`) is not included. |
| GNOME extensions | extensions.gnome.org, per user (`packages/gnome-extensions.txt`) | Downloaded over HTTPS for the running GNOME version; extensions there are reviewed by GNOME but unsigned. An extension is reinstalled automatically when the installed copy doesn't support the current GNOME version (e.g. after an Ubuntu upgrade). Enabled through `gsettings`, so they load at the next login. A `!uuid` line disables an extension. |
| Auto-tiling | **PaperWM** (trial) | Scrolling tiling, published for GNOME 42–50: windows sit in a horizontal row per workspace, each new window opens beside the focused one at its own width, and the row scrolls. Tiling Shell came first, but it uses fixed layouts: once every tile is full, new windows float. Its settings (autotiling, a 50/50 "Halves" default layout) are still applied if it's installed, so switching back is a change to `packages/gnome-extensions.txt`. Forge (i3-style splits) has no GNOME 50 release yet. Tiling Shell, Forge and Ubuntu's tiling-assistant are listed as disabled so they don't conflict with PaperWM. |
| Session restore | **Another Window Session Manager** + tmux-resurrect/continuum | No GNOME 50 version yet (as of 2026-12-02); the installer skips it until one is published. The extension runs inside GNOME, so it can place windows on Wayland too. It's set to restore the previous session at login, and asks first to avoid duplicates of auto-starting apps. Terminal contents come back through tmux: continuum saves every 10 minutes and restores when tmux starts (`t` alias). |
| NVIDIA driver | `ubuntu-drivers install` (`modules/gpu.sh`) | Runs only when an NVIDIA GPU has no `nvidia-driver-*` installed. Ubuntu picks the recommended, signed driver for the card and kernel. The 24.04 → 26.04 upgrade removed the 595 driver as "obsolete", and this brings a driver back on the next `dm update`. |
| ripgrep, fd, fzf, eza, bat, zoxide, btop, shellcheck | **mise** (from mise's signed apt repo) | Ubuntu's copies are in universe and years behind (fzf 0.44 vs 0.75). mise installs upstream releases, verifies checksums and signatures/provenance where published, and puts them first in PATH via shims. `dm upgrade` runs `mise upgrade`. eza provides `ll`, `la` and `tree`, and bat replaces `cat`, through aliases in `dotfiles/zshrc.sh`. Plain `ls` is left alone, because eza's options differ. |
| Python | system `python3` + **uv** | System Python stays for OS tools. uv handles project venvs, other Python versions (`uv python install 3.13`) and CLI tools (`uv tool install ruff`), and it's far faster than pip. `pipx` is also installed for tools that document it. |
| Node.js | **nvm**, LTS by default | Per-user (no sudo for `npm i -g`), and switching versions per project is easy. Trade-off: sourcing nvm adds roughly 0.3s to shell startup. If that becomes annoying, fnm is the faster drop-in. |
| Go | official tarball in `/usr/local/go` | The official method. Ubuntu's `golang` package is usually a few versions behind. The sha256 is checked against go.dev's JSON release feed. |
| Rust | rustup | The only sensible way to get Rust. Uses the default profile (rustc, cargo, clippy, rustfmt, docs) plus rust-analyzer for editors. |
| Podman | Ubuntu apt (4.9 on 24.04, universe) | Podman's developers publish no Ubuntu packages, so the Ubuntu release decides the version. Accepted, for now, over switching to Docker Engine. A user-level `registries.conf` lets short names like `nginx` resolve to Docker Hub. |
| AWS CLI v2 | AWS's official zip installer, PGP-verified | AWS doesn't publish an apt repo, and Ubuntu's and pip's `awscli` are v1. The `.sig` is checked against `keys/aws-cli.asc` with a pinned fingerprint. When AWS extends the key's expiry, refresh the file from their install docs. |
| OpenTofu | official apt repo (packages.opentofu.org) | Gets updates through apt. |
| Terraform | HashiCorp apt repo | Gets updates through apt. Terraform uses the BSL license; OpenTofu is the open-source fork, and having both lets you work on either kind of project. |
| gh | GitHub's apt repo | Ubuntu's `gh` package is old. |
| glab | GitLab's release `.deb`, sha256-verified | Ubuntu's `glab` is roughly 100 releases behind, and GitLab publishes no apt repo or signature. |
| xclip, wl-clipboard | apt, desktop profile only | Ubuntu 24.04 GNOME runs on Wayland by default (`wl-copy`/`wl-paste`). xclip covers X11 apps and sessions. |
| VS Code | Microsoft apt repo, desktop profile only | Updates through apt. A debconf preseed stops the package from adding a duplicate repo entry. |
| GUI apps | Flathub, desktop profile only | One list file (`packages/flatpak.txt`), sandboxed, auto-updating, and nearly every app is there. `flatpak update` also installs the GL runtime matching the NVIDIA driver. |
| Chromium | Flathub | Ubuntu's apt package only installs the snap. Flathub's build is current and also covers arm64, where Chrome isn't available. |
| Brave | Brave's signed apt repo | Brave's official Linux install; the Flathub build isn't Brave's. amd64 and arm64. `/etc/default/brave-browser` stops the package from adding its own, conflicting repo entry (same mechanism as Chrome). |
| Google Chrome | Google's signed apt repo | apt verifies every package. `/etc/default/google-chrome` stops the package from rewriting the repo entry. The Flathub build is unofficial. amd64 only. |
| WoW / Battle.net | Lutris (Flathub) | Lutris has a Battle.net installer and manages Wine versions, so Wine isn't installed separately. |
| zsh | apt + `usermod -s` + starter `~/.zshrc` | Minimal config with no framework: history, completion, a git branch prompt and fzf keybindings. Opt out with `DM_ZSH_DEFAULT=0`. |

## Not doing (yet)

- **Automatic updates** (a cron job or systemd timer running `dm update`).
  Apt changes need sudo, and desktops prompt for a password, so updates stay
  manual.
- **Uninstalling tools removed from the repo.** Rare enough to do by hand.
- **Ubuntu release upgrades** are handled: `add_apt_repo` rewrites a repo file
  when its content doesn't match (the upgrader comments third-party repos out,
  and the codename changes), so `dm update` after `do-release-upgrade`
  restores them.
- **Docker Engine.** Podman covers most of it. Docker can be added as an
  optional module if something needs the real daemon.
- **Oh My Zsh or another prompt framework.** Kept minimal for now.
- **Dotfiles management** (git config, tmux config, editor config). This could
  become its own module or a separate dotfiles repo.
