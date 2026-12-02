# GNOME desktop hotkeys (Ubuntu 26.04, GNOME 50)

Keywords: GNOME, Ubuntu, desktop, apps, launcher, search, screenshot, screen
recording, lock, log out, clipboard history, Clipboard Indicator, emoji,
dock, terminal, display, monitor.

Window tiling and workspace keys are PaperWM's: see [paperwm.md](paperwm.md).
PaperWM replaces some GNOME defaults (Super+V, Ctrl+Alt+←/→, Super+arrows).

## Launching and finding apps

| Task | Keys | Notes |
|---|---|---|
| Search apps, files, settings | Super, then type | Activities overview |
| Show all apps | Super+A | |
| Open a dock app (1st, 2nd, …) | Super+1 … Super+9 | Focuses it if already open |
| Open a new window of a dock app | Super+Ctrl+1 … 9 | |
| Open a terminal | Ctrl+Alt+T | |
| Run a command | Alt+F2 | |

## Clipboard history (Clipboard Indicator extension)

| Task | Keys | Notes |
|---|---|---|
| Open clipboard history | Super+Shift+V | Or click the clipboard icon in the top bar; type to search |
| Paste an older item | Super+Shift+V, pick it, then Ctrl+V | Picking copies it back to the clipboard |
| Cycle to previous / next item | Ctrl+F11 / Ctrl+F12 | |
| Private mode (stop recording) | Ctrl+F8 | Use before copying passwords |
| Clear history | Ctrl+F10 | |

History is kept on disk (50 items). Pin items to keep them across clears.

## Top bar and desktop extensions

Settings for each: Extension Manager app (or the Extensions app) → the gear.

| Task | Where | Extension |
|---|---|---|
| Keep the screen awake (no sleep/lock) | Super+S → Caffeine toggle, or the cup icon | Caffeine |
| See CPU, memory, temperature, network | Top bar; click for details | Vitals |
| Add a clock, calendar or weather to the desktop | Extension's settings → add widget | Desktop Widgets |
| Show a script's output in the top bar | Extension's settings → add a command and interval | Executor |
| Hide top-bar items, speed up animations | Extension's settings | Just Perfection |
| Change blur on the top bar / overview | Extension's settings | Blur my Shell |

## Screenshots and recording

| Task | Keys | Notes |
|---|---|---|
| Screenshot / recording tool (pick area, window, screen) | Print | Saves to ~/Pictures/Screenshots and the clipboard |
| Screenshot whole screen at once | Shift+Print | |
| Screenshot current window | Alt+Print | |
| Start/stop screen recording | Ctrl+Shift+Alt+R | Saves to ~/Videos/Screencasts |
| Screenshot with arrows/text/blur | open Flameshot | Installed as a Flatpak app; no hotkey set |

## Session and system

| Task | Keys | Notes |
|---|---|---|
| Lock screen | Super+L | |
| Log out / power menu | Ctrl+Alt+Delete | |
| Quick settings (Wi-Fi, sound, dark mode) | Super+S | |
| Switch display mode (mirror, extend) | Super+P | |
| Switch keyboard layout | Super+Space | |
| Show desktop | Super+D | |
| Minimize window | Super+H | |
| Close window | Alt+F4 | Or PaperWM's Super+Backspace |
| Window menu | Alt+Space | |

## In apps (GTK apps such as Files, Settings, Text Editor)

| Task | Keys | Notes |
|---|---|---|
| Emoji picker | Ctrl+. or Ctrl+; | In text fields of GTK apps |
| Show the app's shortcuts | Ctrl+? | Most GNOME apps |
