# tmux hotkeys

Keywords: tmux, terminal multiplexer, session, pane, split, window, tab,
detach, attach, zoom, scroll, copy mode, save, restore, resurrect, continuum.

Config: dotfiles/tmux.conf. **Prefix = Ctrl+B**: press and release it, then
the key. Letters are lowercase unless shown otherwise. Mouse mode is on: click panes, drag borders, scroll with the wheel.

## Sessions

| Task | Keys / command | Notes |
|---|---|---|
| Attach to (or start) the main session | `t` | Alias; restores the last save on start |
| Detach (leave it running) | Prefix, `d` | |
| List / switch sessions | Prefix, `s` | |
| Save sessions now | Prefix, Ctrl+S | tmux-resurrect; also auto-saved every 10 min |
| Restore saved sessions | Prefix, Ctrl+R | Automatic when tmux starts |

## Panes (splits)

| Task | Keys |
|---|---|
| Split left / right | Prefix, `%` |
| Split top / bottom | Prefix, `"` |
| Move to another pane | Prefix, arrow key (or click) |
| Zoom pane to full window (toggle) | Prefix, `z` |
| Close pane | Prefix, `x` (or `exit`) |
| Resize pane | Prefix, Ctrl+arrow (or drag the border) |
| Show pane numbers / jump | Prefix, `q`, then number |

## Windows (tabs)

| Task | Keys |
|---|---|
| New window | Prefix, `c` |
| Next / previous window | Prefix, `n` / Prefix, `p` |
| Go to window 1–9 | Prefix, 1 … 9 |
| Pick from a list | Prefix, `w` |
| Rename window | Prefix, `,` |

## Scrolling and copying

| Task | Keys | Notes |
|---|---|---|
| Scroll back | Mouse wheel, or Prefix, `[` then arrows/PgUp | `q` leaves |
| Search scrollback | Prefix, `[` then Ctrl+R | |
| Copy text | Drag with the mouse | Hold Shift while dragging to use the terminal's own selection |
