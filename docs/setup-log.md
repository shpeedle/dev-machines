# Setup log

Notes from real machine setups: what broke, what was missing, and what got
added. Newest entries go first.

## 2026-12-01: first machine (Ubuntu 24.04.5 desktop, GNOME on X11, x86_64, RTX 5070)

**Starting state:** a fresh install. Already present: curl, wget, unzip, tmux,
htop, jq, ripgrep, python3 3.12. Missing: git, zsh, btop, tree, build tools,
and every language toolchain and cloud tool.

**Result:** every tool installed, and `verify.sh` reports all present.

**Issues hit:**
- Running VS Code before the full install: `./install.sh --only desktop`.
- Flatpak apps didn't show in the app grid until a logout and login (Flatpak
  was new to this session). The desktop module now prints a reminder on the
  first Flatpak install.
- The base module failed on a leftover `hook_rc` call with the old signature
  (`set -u` caught it). Fixed, and shellcheck now runs in CI.
- Flatpak Steam warned about missing controller udev rules. Added
  `steam-devices` to the desktop apt list.

- `unknown option: --zsh` in new terminals: the zsh config loaded fzf before
  the PATH, so it found Ubuntu's old fzf 0.44 instead of mise's. Fixed by
  loading `env.sh` first.
- 25-second app launches after a logout/login: `xdg-desktop-portal` was asked
  for before GNOME marked the session ready, and its GNOME backend refused to
  start ("Dependency failed"), so every portal call waited out a timeout. That
  happens when user processes survive the logout (here a tmux-style server,
  Claude sessions and podman's pause process). Fix:
  `systemctl --user restart xdg-desktop-portal-gnome xdg-desktop-portal`, or a
  full reboot. Not caused by the installer.

**Added beyond the first tool list:** fd, fzf, zip, pkg-config, shellcheck,
gh, pipx, uv, podman-compose, wl-clipboard, plus the desktop apps (VS Code,
Chrome, Slack, Discord, DBeaver, Podman Desktop, OBS, VLC, Flameshot, Steam,
Lutris, GNOME Tweaks, Extension Manager).

**Hardening:** HTTPS-only downloads, AWS CLI signature check (verified on this
machine), Chrome from Google's signed apt repo.
