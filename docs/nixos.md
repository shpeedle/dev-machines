# NixOS (trial)

The same machine setup as the Ubuntu scripts, written as a NixOS config:
`flake.nix` plus `nix/`. Dotfiles in `dotfiles/` are shared by both.

| Ubuntu | NixOS |
|---|---|
| `install.sh`, `dm update` | `sudo nixos-rebuild switch --flake ~/repos/shpeedle/dev-machines#desktop` |
| `dm upgrade` | `nix flake update`, then the switch command (commit `flake.lock`) |
| apt / mise / vendor repos | `nix/modules/*.nix` (`environment.systemPackages`) |
| Flatpaks | nixpkgs apps in `nix/modules/desktop.nix`; Flatpak still enabled |
| gsettings in `modules/desktop.sh` | `nix/home/gnome.nix` (home-manager `dconf.settings`) |
| dotfile symlinks | `nix/home/shpeedle.nix` |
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
