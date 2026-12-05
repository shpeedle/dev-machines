# Roadmap

Ideas for later, not commitments. When one is done, move the reasoning to
[decisions.md](decisions.md) and drop it here.

## Faster NixOS installs

1. **Measure the download by component.** Find out what the installed
   system actually pulls (`nix path-info -rS` over the system closure) before
   cutting anything. Likely big: GNOME, Firefox, firmware, kernel, Qt for
   Dux Shell.
2. **Carry the desktop's packages on the ISO.** `nixos-install` would copy
   them from the USB stick instead of downloading them. Speeds up every part
   of the install, at the cost of a bigger ISO.

Already done: niri (and with it Dux Shell and Qt) is optional in the
installer, so GNOME-only machines skip it.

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
