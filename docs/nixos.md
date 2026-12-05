# My own machines: install and test

`nix/hosts/desktop` and `nix/hosts/laptop` are my two machines, built from
this repo rather than the installer USB. Both share
`nix/hosts/shpeedle.nix`. Other computers use the installer
([nix/installer/README.md](../nix/installer/README.md)).

If an update misbehaves, pick the previous generation in the boot menu.

## Test it in a VM (on an Ubuntu host with Nix)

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

1. **Make the installer USB:**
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
   nix-shell -p git --run 'git clone https://github.com/shpeedle/dev-machines ~/repos/shpeedle/dev-machines'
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
