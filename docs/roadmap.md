# Roadmap

Ideas for later, not commitments. When one is done, move the reasoning to
[decisions.md](decisions.md) and drop it here.

## Faster NixOS installs

1. **Measured 2026-12-05** (closure on disk / download from
   cache.nixos.org, no extra tools): GNOME + niri 8.1 GB / 2.6 GB; GNOME
   only 7.6 / 2.5; niri only 6.3 / 2.0. GNOME's core apps (Maps, Weather,
   ...) are ~350 MiB on disk, Maps 6 MiB. Other big items: Firefox with
   onnxruntime/OpenVINO (~600 MiB), Mesa + LLVM (~800 MiB), webkitgtk (two
   copies). niri-only still carries gnome-shell through GDM. Speech voices
   (553 MiB download) are now off, and GNOME is gone (niri only).
2. **Carry the desktop's packages on the ISO.** `nixos-install` would copy
   them from the USB stick instead of downloading them. Speeds up every part
   of the install, at the cost of a bigger ISO.

## A slim Rust shell for niri (side project)

Dux Shell (MIT) stays the default. Measured 2026-12-04: it adds ~530 MiB
unpacked beyond GNOME + niri, about 340 MiB of it Qt 6. A shell written with
gtk4-rs would reuse GNOME's GTK4 and add only its own binary (~10-20 MiB).

Plan, in stages, each usable on its own:

1. **Bar:** workspaces and windows (`niri-ipc` crate), clock, tray,
   volume, battery. Offered as an alternative to Dux Shell, not a
   replacement.
2. **Launcher and dock:** apps from `.desktop` files, pinned apps.
3. **Notifications** (`zbus`, `org.freedesktop.Notifications`) and
   **clipboard history.**
4. **Lock screen:** use an existing one (swaylock or gtklock), not our own;
   a bug there leaves the screen unlocked.

Replace Dux Shell only once it covers daily use. A quicker alternative, if
size matters before then: existing tools (ironbar, anyrun or walker, swaync),
at the cost of configuring several tools instead of one.

## Stronger testing

CI builds a whole installer-style machine (`nix/hosts/ci`) on every push.
Next:

1. **Installer test in CI:** boot the test ISO in QEMU on the runner, run
   `dm-install --answers`, boot the installed disk and check that the
   greeter starts and `dm-update` works. NixOS's test framework
   (`nixosTest`) can drive the VM and take screenshots.
2. **Release builds:** build the ISO for each `v*` tag in CI, so the USB
   stick matches the release exactly.
3. **Hardware checklist** for each release on real machines: Wi-Fi, sound,
   sleep and wake, lid, external monitor, Bluetooth, disk password, NVIDIA.

## Updates for a team

An organization could run its own fork with its own `stable` branch and
push updates to every machine: `system.autoUpgrade` with a deadline
(install at the next reboot, or overnight), a minimum version machines must
reach, and a way to see which machines are on which version. Today every
machine updates only when its owner runs `dm-update`.
