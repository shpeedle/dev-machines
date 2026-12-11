# Changelog

What changed for someone using a dev-machines computer, newest first.
`dm-update` installs the newest release; how releases work:
[docs/releasing.md](docs/releasing.md).

## 1.3.0

- **A new prompt:** terminals on the desktop show the catppuccin
  powerline prompt (directory, git branch, languages, command time).
  Over SSH and on the text console you get the plain prompt as before,
  because the other end's font can't draw its icons. If your `~/.zshrc`
  sets `STARSHIP_CONFIG`, remove that line to get this behaviour.

## 1.2.0

- **Your computer's specs in `dm`:** the Overview shows the model, CPU,
  memory, graphics, disk, battery and system version (also in
  `dm status`).

## 1.1.0

- **Open apps from `dm`:** press `o` on an installed app in the Apps
  list, or run `dm open slack`.

## 1.0.0

**After updating, log out and back in once** so the new bar starts (the
old Dux bar keeps running until then). Settings, apps and keys stay as
they were.

- **A simpler desktop:** Dux Shell is replaced by small, plain tools:
  waybar (top bar), fuzzel (launcher, clipboard history, power menu),
  mako (notifications), swaylock (lock screen, also after 10 minutes
  idle) and a text login (tuigreet) in your accent color, showing the
  computer's name, the time and, on laptops, the battery. Same keys, except Super+V brings back
  the last notification and keep-awake is the ☾ button in the bar. No
  dock; Super+Tab still shows every window.
- **Super opens the launcher:** a quick tap of Super on its own, like
  GNOME (Super+Space and Super+A still work).
- **A script in the bar:** whatever `~/.local/bin/bar-status` prints
  shows in the top bar every 30 seconds, like GNOME's Executor did. A
  starter shows load and memory; right-click it to edit.
- **`dm`, one app for the computer:** apps, tools, settings (accent,
  style, login screen, time zone, keyboard) and updates in one terminal
  dashboard; pick several changes and apply them in one go. It replaces
  the Dev Machines app, Get Apps (Super+Shift+A now opens `dm` at Apps)
  and `dm-apps`.
- **AI agents know the computer:** Claude Code and Codex can change
  settings, install apps and update through `dm` (`dm commands`). They
  show what will change first, and you enter the password to apply.
- **Login screen settings:** a greeting and the battery level, in `dm`.
- **Bar clicks open terminal tools** in a small floating window: Wi-Fi
  (nmtui), volume (wiremix), Bluetooth (bluetui, new in the bar), the
  clock (calcurse calendar) and the status script (btop; right-click to
  edit it).

## 0.2.4

- **Faster Wi-Fi:** Wi-Fi power saving is off, on installed machines and
  in the installer. Many Wi-Fi cards turn it on, and it made the
  connection very slow.

## 0.2.3

- **Installer with two or more monitors:** it shows on one screen instead
  of being split across all of them; the others stay dark until the
  installed system starts. It picks an external monitor over a laptop's
  own screen, then the main graphics card's, then the largest.

## 0.2.2

- **Download the installer:** each release now has the installer ISO and
  its checksum on its GitHub release page.
- Project dev shells offer python, node, go, rust and c; the Java and cloud
  ones are gone for now (ask if you need them back).

## 0.2.1

- **Dev Machines app:** the password prompt no longer opens behind the
  "Applying the changes" window; that window now opens once the password
  is accepted. Cancelling the prompt just closes the app.

## 0.2.0

- **AMPM backups:** back up the home folder with restic to Cloudflare R2,
  S3, a USB disk or a NAS, and restore onto a new machine. Ticked by
  default in the installer; on an installed machine, tick it in the Dev
  Machines app. Run `ampm` to set it up.

## 0.1.0

The first release.

- niri with Dux Shell, Dux Greeter login screen, everyday GNOME apps
- Installer USB (graphical, with a text fallback): Wi-Fi, disk encryption,
  Intel/AMD/NVIDIA graphics including laptop PRIME offload
- Tools picked per machine: GitHub and GitLab CLIs, Claude Code, Codex CLI,
  opencode, herdr, Podman, QEMU; apps from Get Apps (Super+Shift+A)
- Project dev shells (`dm-devshell python`), `, cmd` for one-off commands
- Printing (network printers found on their own; Print Settings for USB
  ones) and firmware updates on every machine
- `dm-update` installs new releases; older ones stay in the boot menu
