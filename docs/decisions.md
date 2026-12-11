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
  unless it's changed there too. The same goes for the bar, launcher,
  notifications and lock screen (`nix/home/desktop.nix`).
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
| CLI tools (ripgrep, fd, fzf, eza, bat, zoxide, btop, lazygit, delta, starship) | nixpkgs, every machine | Current versions without a separate tool manager. eza provides `ll`, `la` and `tree`, and bat replaces `cat`, through aliases in `dotfiles/zshrc.sh`. Plain `ls` is left alone, because eza's options differ. Starship shows the catppuccin powerline preset in local terminals, with Symbols Nerd Font as a fallback for its icons, so the terminal font stays Adwaita Mono. Over SSH and on the text console it shows the plain prompt instead, because the font there belongs to the other end. |
| Prebuilt binaries (uv-downloaded Pythons, npm binaries, `~/.local/bin`) | `nix-ld` | They expect the usual library paths, which NixOS doesn't have. |
| Desktop | **niri**, the only desktop | Scrolling tiling as a compositor: windows sit in a row of columns that scrolls. Keys follow PaperWM's, the GNOME extension used before. GNOME with PaperWM was the first desktop and niri a second one; GNOME was dropped on 2026-12-05 because it went unused, which cut about 0.6 GB from each install's download. GNOME's everyday apps (Files, Text Editor, Loupe, Papers, Calculator, GNOME Software) stay. |
| Bar, launcher, notifications, lock | **waybar**, **fuzzel**, **mako**, **swaylock** + swayidle, plus cliphist (clipboard history) and swaybg (wallpaper) | Lightweight, minimal and reliable: the tools niri's own default config expects, each small with one config (`nix/home/desktop.nix`), and one failing leaves the rest working. Dux Shell (formerly DankMaterialShell) did all of it in one Qt app and looked great, but was a lot going on and ~530 MiB; it was replaced on 2026-12-08. waybar's script modules give back GNOME's Executor (`~/.local/bin/bar-status`). No dock: niri's overview (Super+Tab) shows every window. |
| Super key alone | **keyd**: a tap of left Super under 200 ms sends Super+Space (the launcher) | niri can't bind a lone modifier. keyd's `overload` with `overload_tap_timeout` leaves Super combos and slow presses alone, with no typing delay. It remaps every keyboard system-wide, so the tap also reaches a VM or the login prompt as Super+Space. |
| Login screen | **tuigreet** (greetd), in the accent color, with the computer's name, time and (laptops) battery | A text prompt: little to break, no Qt. Its colors are the text screen's 16 (`console.colors`), with blue set to the accent. Dux Greeter before it, and GDM before that, which brought GNOME Shell along. |
| Screenshots with annotation | **Satty**, on Super+Shift+S | Flameshot can't capture under niri. Plain Print is niri's own tool. |
| Session restore | tmux-resurrect/continuum | Terminal contents survive reboots: continuum saves every 10 minutes and restores when tmux starts (`t`). |
| NVIDIA | NVIDIA's open kernel modules (`nix/modules/nvidia.nix`), PRIME offload on laptops | GTX 16xx / RTX 20xx and newer; older cards get nouveau. The installer detects the GPUs and bus IDs. |
| GUI apps | nixpkgs, picked in **Get Apps** (Super+Shift+A, `dm` at Apps; opens at the first login) or `dm add`; Flathub through GNOME Software for anything not listed | Out of the installer so it reaches the desktop sooner. nixpkgs apps are pinned, rolled back with the system and see Nix tools and dev shells; Flathub builds are often unofficial repackages (VS Code warned about it). Costs a rebuild per change, which `dm` batches into one rebuild and one password prompt. |
| VS Code | nixpkgs (`vscode` tool), not Flathub | Flathub's build is unofficial and sandboxed: it warns about that on every start (`flatpak-warning.txt`) and can't see Nix's tools or a project's direnv dev shell. nixpkgs packages Microsoft's own build. |
| Containers | Podman (nixpkgs) | Rootless, no daemon. Docker can be added if something needs the real daemon. |
| Text-to-speech, screen reader | Off (`services.speechd`, `services.orca` in `nix/modules/desktop.nix`) | NixOS turns them on for every desktop; their mbrola voices were 553 MiB of a ~2.6 GB install download (measured 2026-12-05). |
| Swap | zram | Compressed swap in RAM instead of a partition. |
| Wi-Fi after install | the installer copies NetworkManager's saved networks from the USB | Otherwise the password typed in the installer is asked for again at the first login. |
| Releases | `VERSION` (MAJOR.MINOR.PATCH), tags `v<VERSION>`, a `stable` branch installed machines follow, `dm-update` to take the newest ([releasing.md](releasing.md)) | Work in progress on `main` never reaches a machine; a release is a tested, named point that shows in the boot menu, so a rollback says which version it goes back to. A branch rather than tags alone, so `nix flake update` on a machine finds the newest release by itself. |
| Backups | **AMPM** (restic; R2, S3, USB disk, NAS), a tool ticked by default in the installer; `ampm` sets it up | Our own tool, built for this: a terminal dashboard plus a JSON command line agents can drive, secrets in the keyring, and restores onto a new machine. Pinned to an AMPM release tag in `flake.nix` (`ampm` input), so it changes only when a dev-machines release bumps the tag. |
| Printing | CUPS with Avahi (network printers found on their own, driverless IPP Everywhere / AirPrint), Print Settings (`system-config-printer`) for USB and older printers | Covers most printers with no drivers to pick; GNOME's printer settings went with GNOME. |
| Firmware updates | `fwupd` on every machine (GNOME Software, `fwupdmgr update`) | Desktops get BIOS and SSD updates too, not only laptops. |
| Machine settings app | **`dm`**: one terminal app (Python, no libraries) with a dashboard for people and `dm COMMAND --json` for scripts and AI agents; a Claude Code skill and `/etc/nixos/AGENTS.md` teach agents to use it | Replaced the Dev Machines app (zenity), Get Apps (GTK 4) and `dm-apps`: one place, the terminal look the desktop has, and built the way AMPM is. Agents use the same commands, which show a plan and change nothing without `--yes`, and applying asks the person for the password (pkexec), so an agent can't change the machine on its own. |
| Installer machines' config | `/etc/nixos/settings.json` + a small flake following this repo | The installer and `dm` edit JSON, not Nix code; `configuration.nix` stays free for the user's own additions. |

## Not doing (yet)

- **Automatic updates.** Rebuilds stay manual (`dm-update`), so a broken
  update is never a surprise.
- **Secure Boot** (lanzaboote): the installer needs Secure Boot off.
- **Installing next to Windows:** the installer erases the whole disk.
- **Oh My Zsh or another prompt framework.** Kept minimal.
