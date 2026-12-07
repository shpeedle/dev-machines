# Decisions

Why things are set up the way they are. Add an entry when you add a tool or
change how one is installed. The Ubuntu version's decisions are on the
`ubuntu` branch.

## General principles

- **NixOS, one flake for every machine.** A machine is its settings
  (`devMachines.*`) plus its hardware; `nixos-rebuild switch` makes it match
  the repo, and every rebuild is a boot-menu entry to roll back to. This
  replaced the Ubuntu scripts (2026-12-04): no apt/mise/vendor-repo mix to
  keep in sync, no drift between machines, and updates that can't leave a
  machine half-changed.
- **Pinned, then updated on purpose.** `flake.lock` pins nixpkgs, so
  machines built from the same commit get the same versions. `nix flake
  update` moves everything forward at once.
- **Languages per project, not system-wide.** Installer machines get only
  core utilities globally (git, neovim, direnv, terminal, plus picked CLIs
  like gh and Claude Code). Compilers and runtimes go in each
  project's `flake.nix` (`dm-devshell`, `templates/`), loaded by direnv on
  `cd`; `, cmd` runs anything once. Projects pin their own versions and the
  system stays small. My own two machines keep their global toolchains
  (`projectShells = false`) until moved over on purpose. An "install tools
  after the first start" option was tried and dropped: it saved little,
  since the desktop, not the toolchains, is most of the download.
- **Your files stay yours.** `~/.zshrc` and `~/.gitconfig` are created once
  and only include the shared config from `dotfiles/`; personal settings go
  below that line and are never overwritten.
- **Settings in Nix win.** niri's config (`nix/home/niri.kdl`) and the GTK
  style are applied on every rebuild: one changed elsewhere goes back
  unless it's changed there too. Dux Shell is the exception: dev-machines
  gets its theme and wallpaper once per `devMachines.theme` (home-manager
  writes them into its files, `nix/home/niri.nix`), then is left alone.
- **Keep it simple.** No feature until a real need shows up.

## Security

- **Trust root: the GitHub repo.** Installer machines follow its `stable`
  branch and rebuild as root, so the GitHub account needs 2FA, and nobody else gets
  push access.
- **Signed binary cache.** Packages come from cache.nixos.org, whose
  signatures Nix checks; `flake.lock` pins every input by hash.
- **Disk encryption** (LUKS) is offered by the installer.

## Per tool

| Tool | Method | Why |
|---|---|---|
| CLI tools (ripgrep, fd, fzf, eza, bat, zoxide, btop, lazygit, delta, starship) | nixpkgs, every machine | Current versions without a separate tool manager. eza provides `ll`, `la` and `tree`, and bat replaces `cat`, through aliases in `dotfiles/zshrc.sh`. Plain `ls` is left alone, because eza's options differ. |
| Prebuilt binaries (uv-downloaded Pythons, npm binaries, `~/.local/bin`) | `nix-ld` | They expect the usual library paths, which NixOS doesn't have. |
| Desktop | **niri** with **Dux Shell** (MIT), the only desktop | Scrolling tiling as a compositor: windows sit in a row of columns that scrolls. Dux Shell draws the bar, launcher, notifications, dock and lock screen. Keys follow PaperWM's, the GNOME extension used before. GNOME with PaperWM was the first desktop and niri a second one; GNOME was dropped on 2026-12-05 because it went unused, which cut about 0.6 GB from each install's download. GNOME's everyday apps (Files, Text Editor, Loupe, Papers, Calculator, GNOME Software) stay. |
| Login screen | **Dux Greeter** (greetd) | Dux Shell's own, matching its look and theme. GDM, the login screen before, brought GNOME Shell along even without GNOME. |
| niri dock | Dux Shell's dock, shown in the overview (Super+Tab) | niri can't bind a lone Super key, so the overview stands in for GNOME's Activities. Off otherwise, leaving the screen to windows. |
| Screenshots with annotation | **Satty**, on Super+Shift+S | Flameshot can't capture under niri. Plain Print is niri's own tool. |
| Session restore | tmux-resurrect/continuum | Terminal contents survive reboots: continuum saves every 10 minutes and restores when tmux starts (`t`). |
| NVIDIA | NVIDIA's open kernel modules (`nix/modules/nvidia.nix`), PRIME offload on laptops | GTX 16xx / RTX 20xx and newer; older cards get nouveau. The installer detects the GPUs and bus IDs. |
| GUI apps | nixpkgs, picked in **Get Apps** (Super+Shift+A, opens at the first login) or `dm-apps`; Flathub through GNOME Software for anything not listed | Out of the installer so it reaches the desktop sooner. nixpkgs apps are pinned, rolled back with the system and see Nix tools and dev shells; Flathub builds are often unofficial repackages (VS Code warned about it). Costs a rebuild per change, which Get Apps hides behind one password prompt. |
| VS Code | nixpkgs (`vscode` tool), not Flathub | Flathub's build is unofficial and sandboxed: it warns about that on every start (`flatpak-warning.txt`) and can't see Nix's tools or a project's direnv dev shell. nixpkgs packages Microsoft's own build. |
| Containers | Podman (nixpkgs) | Rootless, no daemon. Docker can be added if something needs the real daemon. |
| Text-to-speech, screen reader | Off (`services.speechd`, `services.orca` in `nix/modules/desktop.nix`) | NixOS turns them on for every desktop; their mbrola voices were 553 MiB of a ~2.6 GB install download (measured 2026-12-05). |
| Swap | zram | Compressed swap in RAM instead of a partition. |
| Wi-Fi after install | the installer copies NetworkManager's saved networks from the USB | Otherwise the password typed in the installer is asked for again at the first login. |
| Releases | `VERSION` (MAJOR.MINOR.PATCH), tags `v<VERSION>`, a `stable` branch installed machines follow, `dm-update` to take the newest ([releasing.md](releasing.md)) | Work in progress on `main` never reaches a machine; a release is a tested, named point that shows in the boot menu, so a rollback says which version it goes back to. A branch rather than tags alone, so `nix flake update` on a machine finds the newest release by itself. |
| Backups | **AMPM** (restic; R2, S3, USB disk, NAS), a tool ticked by default in the installer; `ampm` sets it up | Our own tool, built for this: a terminal dashboard plus a JSON command line agents can drive, secrets in the keyring, and restores onto a new machine. Pinned to an AMPM release tag in `flake.nix` (`ampm` input), so it changes only when a dev-machines release bumps the tag. |
| Printing | CUPS with Avahi (network printers found on their own, driverless IPP Everywhere / AirPrint), Print Settings (`system-config-printer`) for USB and older printers | Covers most printers with no drivers to pick; GNOME's printer settings went with GNOME. |
| Firmware updates | `fwupd` on every machine (GNOME Software, `fwupdmgr update`) | Desktops get BIOS and SSD updates too, not only laptops. |
| Changing a machine with an AI agent | `dm-ai` (`nix/modules/ai.nix`): Claude Code, Codex or opencode from nixpkgs (picked in `tools`), run on a copy of `/etc/nixos` with instructions (`nix/pkgs/dm-ai/AGENTS.md`); the user sees the diff, then `dm-apply --patch` rebuilds. | The agent never has root or touches `/etc/nixos`: it can only edit the copy and build it as the user (it runs in the agent sandbox, below; Claude Code's and opencode's permissions also deny `sudo` and `switch`). Changes stay the Nix way, in `settings.json` and `configuration.nix`, so they roll back like any other rebuild. The instructions list common changes (apps, packages, services, theme, time zone, computer name) and point the agent at the module's own source in the store, so they don't go stale. Agents' logins are left to their own first start. |
| AI agents sandboxed | `claude`, `codex` and `opencode` start inside bubblewrap (`nix/modules/sandbox.nix`, `nix/pkgs/dm-sandbox/dm-sandbox.sh`): the project (git repo) writable, the agent's own login folders writable, the rest of home a throwaway overlay, secrets and other agents' logins hidden, no `/run/user` (D-Bus, `systemd --user`, Wayland, Podman), no system bus or Docker socket, `.git/hooks` and `.git/config` read-only, no privilege gain; network, nix builds and ssh-agent work. `DM_SANDBOX_GH=1` lets the gh login in, `DM_NO_SANDBOX=1` skips it | Agents run commands steered by text they read (web pages, READMEs, issues), so the damage one can do should be limited to the project. One wrapper for all three, rather than Claude Code's, Codex's and opencode's own sandboxes or permission prompts, each different and opencode's absent. Bubblewrap rather than Podman: the same kernel isolation (namespaces) with nothing to build or map, starting instantly; a VM would be stronger but too slow for every start. Home as an overlay rather than read-only, so npm, cargo and nix caches work, and nothing written there outlives the session (`~/.cargo/bin`, `~/.zshrc`). When home has a mount inside it (`~/.gvfs`, sshfs, rclone), the kernel refuses an unprivileged overlay over it, so home becomes a tmpfs with an overlay per top-level folder, top-level files copied in, and folders holding a mount read-only. Hooks and git config read-only because git runs hooks outside the sandbox later. Open network: anything visible could be sent out, hence hiding secrets rather than only making them read-only. Not closed: X11 apps under XWayland are reachable through the abstract X socket (needs a separate network namespace, e.g. pasta). The bar's shield (a Dux Shell plugin in `nix/pkgs/dm-sandbox/bar-plugin`, from `/etc/xdg/quickshell/dms-plugins`) counts agents by mount namespace (`dm-sandbox --list`, which a click on it shows), which an unsandboxed agent can't fake; it places itself on the bar once through the shell's own settings, since writing a bar entry into its settings.json would drop the bar's other defaults. |
| AI agents know the machine | `/etc/dev-machines/AGENTS.md` (`nix/pkgs/dm-ai/context.md`), also `/etc/claude-code/CLAUDE.md`; `~/.codex/AGENTS.md` and `~/.config/opencode/AGENTS.md` link to it when those agents are picked and the user has no file there | An agent asked to install something would otherwise reach for `nix-env`, `apt` or a `curl` script; this tells every agent, in any folder, how this computer changes (`dm-apps`, `dm-ai`, `dm-update`, project dev shells). Claude Code reads a system-wide file; Codex and opencode only one in the home folder, so that is a link (current with every release) made once, like `~/.zshrc`, and never replaces the user's own. Short, because it loads into every session. The hotkey cheat sheets go along in `/etc/dev-machines/hotkeys/`. opencode's system config (`/etc/opencode`) could load it too, but it overrides the user's own settings. |
| Installer machines' config | `/etc/nixos/settings.json` + a small flake following this repo | The installer and the Dev Machines app edit JSON, not Nix code; `configuration.nix` stays free for the user's own additions. |

## Not doing (yet)

- **Automatic updates.** Rebuilds stay manual (`dm-update`), so a broken
  update is never a surprise.
- **Secure Boot** (lanzaboote): the installer needs Secure Boot off.
- **Installing next to Windows:** the installer erases the whole disk.
- **Oh My Zsh or another prompt framework.** Kept minimal.
