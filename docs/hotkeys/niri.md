# niri hotkeys

Keywords: niri, tiling, scrolling, windows, workspaces, focus, move window,
width, column, stack, floating, launcher, dock, Dux Shell, simple shell,
waybar, fuzzel, mako, swaylock, ticker, Super key.

niri is the desktop: scrolling tiling, where windows sit in a row of
columns that scrolls sideways. Its keys follow PaperWM's (the GNOME
extension these machines used before) wherever niri has the same action.
Config: `nix/home/niri.kdl`. **Super+Shift+/** shows every binding on
screen.

The top bar, launcher, notifications, clipboard history and lock screen are
Dux Shell (formerly DankMaterialShell), or the simple shell when
`desktopShell` is `"simple"` (see [The simple shell](#the-simple-shell)).
The keys below work in both, except where marked.

The dock shows in the overview (Super+Tab); right-click
an app in the launcher, "Add to dock", to pin it. Super on its own does
nothing: niri can't bind a lone modifier key. To keep the dock on all the
time (or auto-hiding at the screen edge): Dux Shell settings, Dock.

## Apps and shell

| Keys | Does |
|---|---|
| Super+Space or Super+A | App launcher |
| Super+Shift+A | Install or remove apps (Get Apps; installer machines) |
| Super+Enter or Super+T | New terminal (Ptyxis) |
| Super+Shift+V | Clipboard history |
| Super+V | Notifications (simple shell: bring back the last one) |
| Super+L | Lock screen |
| Super+Alt+C | Keep the screen awake (like Caffeine); simple shell: click ☾ in the bar instead |
| Super+Shift+Q | Power menu (log out, restart, shut down) |
| Super+Tab | Overview of all workspaces, with the dock (Dux Shell) |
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

## The simple shell

`devMachines.desktopShell = "simple"` (or the Dev Machines app, Desktop
shell; log out and back in) swaps Dux Shell for small tools, configured in
`nix/home/simple-shell.nix`:

| Part | Tool | Notes |
|---|---|---|
| Top bar | waybar | Workspaces, window title, clock, volume, network, battery, tray, ⏻ power menu |
| Ticker | waybar, `dm-ticker` | Thin bar under the top bar: news headlines (RSS) and stock prices (Yahoo), scrolling. Feeds and symbols: the `custom/ticker` exec line |
| Script in the bar | waybar | Like GNOME's Executor: make `~/.local/bin/bar-status` (executable); the bar shows what it prints, every 30 s |
| Launcher, clipboard, power menu | fuzzel | Super+Space, Super+Shift+V, Super+Shift+Q |
| Notifications | mako | `makoctl dismiss -a` clears them all |
| Lock | swaylock, swayidle | Locks after 10 minutes idle and before sleep; screens off at 15 |

No dock. The login screen stays Dux Shell's.

