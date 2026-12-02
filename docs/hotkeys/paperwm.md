# PaperWM hotkeys (window tiling, workspaces)

Keywords: PaperWM, tiling, windows, workspaces, focus, move window, resize,
width, column, stack, scratch, floating, Super key.

PaperWM's default bindings, as installed. Change any of them in the
Extensions app → PaperWM → settings.

Each workspace is one horizontal row of windows. A new window opens beside
the focused one, and the row scrolls when it's wider than the screen.

New windows open at **half the screen width**, so two fill the screen side
by side. Set by dev-machines as a catch-all window rule (`*`, 50%); change
it, or add per-app widths, in PaperWM settings → Window rules (Winprops).

## Switching between windows and apps

| Keys | Does |
|---|---|
| Super+← / → | Focus the window to the left or right |
| Super+, / Super+. | Same, previous or next window |
| Super+Home / End | Jump to the first or last window in the row |
| Super+Tab or Alt+Tab | Switch windows across all workspaces, with a live preview |
| Super+Page Up / Page Down | Switch workspace |
| Super+↑ / ↓ | Focus the window above or below, when windows are stacked in a column |

## Moving windows

| Keys | Does |
|---|---|
| Super+Ctrl+← / → | Move the window left or right in the row (also Super+Ctrl+, / .) |
| Super+Ctrl+Page Up / Page Down | Send the window to another workspace |
| Super+i | Pull the window on the right into this column, stacked underneath |
| Super+o | Push the bottom window out of this column into its own |

Super+Shift+, / . is also bound to move left/right, but on US keyboards
Shift+comma is read as `<`, so it often doesn't fire. Use Super+Ctrl instead.

## Focus mode and open position

Both have no top-bar icon (hidden by dev-machines); use the keys.

| Keys | Does |
|---|---|
| Super+Shift+C | Switch focus mode: **default** (row scrolls just enough to show the focused window) or **center** (focused window always slides to the middle) |
| Super+Shift+W | Cycle where new windows open: right of the current one (default), left, start or end of the row, or stacked below |

To bring the icons back: PaperWM settings → "Show focus mode icon" / "Show open
window position icon".

## Sizing

| Keys | Does |
|---|---|
| Super+r | Cycle width (fractions of the screen) |
| Super+Shift+r | Cycle height |
| Super+f | Toggle full width |
| Super+Shift+f | Toggle fullscreen |
| Super+c | Center the window on screen |
| Super+- / Super++ | Shrink or grow the width a little |

## Other

| Keys | Does |
|---|---|
| Super+Enter or Super+n | Open a new window of the current app |
| Super+Backspace | Close the window |
| Super+Escape | Float the window above the row ("scratch" layer); press again to put it back |

## Side-by-side split, like before

Super+r to make two windows half width each, and Super+i to stack a third
under one of them.
