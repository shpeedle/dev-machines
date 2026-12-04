# NixOS (trial)

The same machine setup as the Ubuntu scripts, written as a NixOS config:
`flake.nix` plus `nix/`. Dotfiles in `dotfiles/` are shared by both.

| Ubuntu | NixOS |
|---|---|
| `install.sh`, `dm update` | `nixos-rebuild switch --flake ~/repos/shpeedle/dev-machines#desktop --sudo` (`#laptop` on the laptop) |
| `dm upgrade` | `nix flake update`, then the switch command (commit `flake.lock`) |
| apt / mise / vendor repos | `nix/modules/*.nix` (`environment.systemPackages`) |
| Flatpaks | nixpkgs apps in `nix/modules/apps.nix`; Flatpak still enabled |
| gsettings in `modules/desktop.sh` | `nix/home/gnome.nix` (home-manager `dconf.settings`) |
| dotfile symlinks | `nix/home/user.nix` |

## Layout

`nix/modules` is one NixOS module with a few settings (`devMachines.*`,
listed in `nix/modules/default.nix`): user, computer name, GPU, desktops
(GNOME, niri), tools picked one by one (`tools`, catalog in
`nix/modules/tools.json`), project dev shells and editor (`projectShells`,
`editor`: installed machines keep languages per project, see
[nix/installer/README.md](../nix/installer/README.md)), app groups (chat, media, browsers; dev, cloud and
gaming are shorthands for sets of tools) and theme (accent color, dark or
light). `nix/hosts/shpeedle.nix` holds your own
choices; `nix/hosts/desktop` and `nix/hosts/laptop` add each machine's
hardware. Other people's machines use the same module through the
installer USB ([nix/installer/README.md](../nix/installer/README.md)), each
with its own settings in `/etc/nixos/settings.json`.
| a bad update | pick the previous generation in the boot menu |

## Test it in a VM (on Ubuntu, with Nix installed)

```bash
cd ~/repos/shpeedle/dev-machines
./nix/run-vm.sh   # builds the VM, then starts it
```

`nix/run-vm.sh` starts the VM with Ubuntu's QEMU rather than Nix's, so its
3D graphics (which niri needs) can use the NVIDIA driver; a Nix-built QEMU
can't load Ubuntu's graphics libraries.

Log in as `shpeedle`, password `test`. From this machine,
`ssh -p 2222 shpeedle@localhost` gets a shell in the VM (localhost only). The VM's disk is
`shpeedle-AMD.qcow2` in the current folder; delete it to start fresh.
Files must be tracked by git (`git add`) before a flake build sees them.

The VM uses the generic display driver, so it can't test the NVIDIA setup.

**Super key in the VM:** Ubuntu's GNOME catches Super first. Click into
the VM window and press **Ctrl+Alt+G** (or the window's View menu → Grab
Input); if GNOME asks to let the app inhibit shortcuts, allow it. Super and
its shortcuts then go to the VM until you press Ctrl+Alt+G again.

## Install on a laptop (test drive)

`nix/hosts/laptop` is the same setup with the laptop's GPUs and firmware
updates. This **erases the laptop's disk**. (The installer USB in
`nix/installer` does all of this by itself; these are the manual steps.)

1. **Make the installer USB** (on Ubuntu):
   ```bash
   cd ~/Downloads
   curl -LO https://channels.nixos.org/nixos-26.11/latest-nixos-graphical-x86_64-linux.iso
   curl -L https://channels.nixos.org/nixos-26.11/latest-nixos-graphical-x86_64-linux.iso.sha256 | awk '{print $1}'
   sha256sum latest-nixos-graphical-x86_64-linux.iso   # must match the line above
   ```
   Write it to a USB stick with Disks (the stick's ⋮ menu → Restore Disk
   Image) or Startup Disk Creator.
2. **Boot the laptop from the USB** (usually F12, F10 or Esc at power-on).
   Turn Secure Boot off in its firmware settings first: the installer isn't
   signed for it.
3. **Run the installer** (it opens by itself): pick your time zone and
   keyboard, create the user **`shpeedle`** (same name as here, so the
   config's home files land in the right place), choose **GNOME**, tick
   "Allow unfree software", and choose **Erase disk**. Reboot when it's done
   and log in.
4. **Switch to this config.** In a terminal:
   ```bash
   nix-shell -p git --run 'git clone -b nixos https://github.com/shpeedle/dev-machines ~/repos/shpeedle/dev-machines'
   cd ~/repos/shpeedle/dev-machines
   cp /etc/nixos/hardware-configuration.nix nix/hosts/laptop/
   git add nix/hosts/laptop/hardware-configuration.nix
   nixos-rebuild switch --flake .#laptop --sudo --option experimental-features 'nix-command flakes'
   ```
   The first switch downloads a few GB. Then reboot, and pick **GNOME** or
   **Niri** on the login screen (gear icon).
5. **Updating later:** `git pull`, then
   `nixos-rebuild switch --flake .#laptop --sudo`. If an update misbehaves,
   pick the previous entry in the boot menu.

Commit the laptop's `hardware-configuration.nix` when you're happy with it,
so a reinstall can use it.

The laptop host is set up for Intel graphics plus an NVIDIA RTX 4050 (PRIME
offload: Intel runs the desktop, NVIDIA wakes for games or `nvidia-offload
app`). Check the bus IDs in `nix/hosts/laptop/default.nix` match `lspci`
(`nix-shell -p pciutils --run "lspci | grep -iE 'vga|3d'"`): `00:02.0` is
`PCI:0:2:0`, `01:00.0` is `PCI:1:0:0`. For a laptop with no NVIDIA card,
remove the `gpu.nvidia` lines.

## Differences from Ubuntu

- **GNOME 51** (NixOS 26.11) instead of 50. PaperWM comes from its GitHub
  release (`nix/pkgs/paperwm.nix`) because extensions.gnome.org only has
  its GNOME 50 version so far.
- **niri** is installed next to GNOME: pick "Niri" or "GNOME" on the login
  screen (gear icon). Dux Shell (formerly DankMaterialShell) is its top bar,
  launcher and lock screen; keys follow PaperWM's
  ([hotkeys/niri.md](hotkeys/niri.md)). Config: `nix/modules/niri.nix`,
  `nix/home/niri.kdl`.
- **Screenshots:** Flameshot is replaced; it can't capture under niri and
  is unreliable on Wayland generally. **Super+Shift+S** screenshots an area
  and opens it for annotation: Gradia in GNOME, Satty in niri. Plain Print
  is each desktop's own screenshot tool.
- **Another Window Session Manager** is left out: no GNOME 51 version yet.
- **Dash to Dock** and **AppIndicator** stand in for Ubuntu's own dock and
  tray-icon extensions, with the same settings.
- **Executor**'s sample commands aren't removed yet.
- **Node, Go, Rust, Python** come from nixpkgs instead of nvm, tarballs and
  rustup's installer (`rustup` itself is included). Prebuilt binaries in
  `~/.local/bin` run through `nix-ld`.
- **GNOME settings in `nix/home/gnome.nix` win**: one changed in a settings
  window goes back at the next rebuild unless it's changed there too.
- Not set up yet: Secure Boot (lanzaboote), a bootable USB image for testing
  the real hardware, and `hardware-configuration.nix` (a placeholder until
  the real install generates it).
