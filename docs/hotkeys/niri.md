# niri hotkeys

Keywords: niri, tiling, scrolling, windows, workspaces, focus, move window,
width, column, stack, floating, launcher, bar, waybar, fuzzel, mako,
swaylock, Super key.

niri is the desktop: scrolling tiling, where windows sit in a row of
columns that scrolls sideways. Its keys follow PaperWM's (the GNOME
extension these machines used before) wherever niri has the same action.
Config: `nix/home/niri.kdl`. **Super+Shift+/** shows every binding on
screen.

The top bar, launcher, notifications, clipboard history and lock screen are
small separate tools (see [Bar, launcher and lock](#bar-launcher-and-lock)).
A quick tap of Super on its own opens the launcher (keyd turns it into
Super+Space, since niri can't bind a lone modifier key).

## Apps and shell

| Keys | Does |
|---|---|
| Super (tap), Super+Space or Super+A | App launcher; the same key again closes it |
| Super+Shift+A | Install or remove apps (Get Apps: `dm` at Apps; installer machines) |
| Super+Enter or Super+T | New terminal (Ptyxis) |
| Super+Shift+V | Clipboard history |
| Super+V | Bring back the last notification |
| Super+L | Lock screen |
| Super+Shift+Q | Power menu (log out, restart, shut down) |
| Super+Tab | Overview of all workspaces |
| Super+Backspace or Super+Q | Close the window |

## Focus and move

| Keys | Does |
|---|---|
| Super+← / → or Super+, / . | Focus the column to the left or right |
| Super+↑ / ↓ | Focus the window above or below; past the end, the next workspace |
| Super+Home / End | First or last column |
| Super+Ctrl+← / → or Super+Ctrl+, / . | Move the column left or right |
| Super+Ctrl+↑ / ↓ | Move the window up or down within its column |
| Super+i | Pull the window on the right into this column, stacked underneath |
| Super+o | Push the window out of its column into its own |
| Super+W | Show the column's windows as tabs |

## Workspaces

Workspaces are stacked vertically; an empty one is always waiting at the bottom.

| Keys | Does |
|---|---|
| Super+Page Up / Page Down | Switch workspace |
| Super+Ctrl+Page Up / Page Down | Send the column to the workspace above or below |
| Super+1 … 5 | Go to workspace 1-5 |
| Super+Ctrl+1 … 5 | Send the column to workspace 1-5 |
| Super+mouse wheel | Scroll workspaces (up/down) or columns (left/right) |

## Sizing

New windows open at half width, so two fill the screen.

| Keys | Does |
|---|---|
| Super+r | Cycle width (38%, 50%, 62%) |
| Super+Shift+r | Cycle height of a stacked window |
| Super+f | Full width |
| Super+Ctrl+f | Fill the remaining width |
| Super+Shift+f | Fullscreen |
| Super+c | Center the column |
| Super+- / Super+= | Narrower or wider |
| Super+Escape | Float the window, or put it back |

## Other

| Keys | Does |
|---|---|
| Super+Shift+S | Screenshot an area and annotate it in Satty (arrows, boxes, text, blur); Ctrl+C copies, Ctrl+S saves |
| Print / Ctrl+Print / Alt+Print | Screenshot: pick an area / whole screen / window (saved to ~/Pictures/Screenshots and copied) |
| Super+Ctrl+Escape | Let a VM or game window take every key (press again to undo) |
| Ctrl+. or Ctrl+; | Emoji picker, in text fields of GTK apps (Files, Text Editor, ...) |
| Ctrl+? | Show a GTK app's own shortcuts |
| Super+Shift+E | Log out of niri |

## Bar, launcher and lock

Small tools, each doing one job, configured in `nix/home/desktop.nix`:

| Part | Tool | Notes |
|---|---|---|
| Top bar | waybar | Workspaces, window title, clock, volume, Bluetooth, network, battery, tray, ⏻ power menu. Click ☾ to keep the screen awake (like Caffeine) |
| Bar clicks | small floating terminals | Wi-Fi: nmtui · volume: wiremix · bt: bluetui · clock: calcurse (calendar) · status script: btop. Close with q or Esc as each tool says |
| Script in the bar | waybar | Like GNOME's Executor: the bar shows what `~/.local/bin/bar-status` prints, every 30 s. A starter one shows load and memory; right-click it in the bar to edit, delete it to hide it |
| Launcher, clipboard, power menu | fuzzel | Super+Space, Super+Shift+V, Super+Shift+Q |
| Notifications | mako | `makoctl dismiss -a` clears them all |
| Lock | swaylock, swayidle | Locks after 10 minutes idle and before sleep; screens off at 15 |

No dock: the overview (Super+Tab) shows every window. Login is tuigreet, a
text prompt (greetd).

