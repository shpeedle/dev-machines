# Hotkeys and shortcuts: index

Cheat sheets for everything dev-machines installs, one file per area. Each
table row starts with the task in plain words, then the keys, so searching
for the task ("search history", "split pane", "stage file") finds the row.

To search: `rg -i '<task words>' docs/hotkeys/`

| File | Covers | Keywords |
|---|---|---|
| [paperwm.md](paperwm.md) | Window tiling: focus, move, resize, workspaces | PaperWM, windows, workspaces, Super |
| [niri.md](niri.md) | The niri desktop (scrolling tiling, launcher, dock, clipboard, lock), keys matching PaperWM | niri, Dux Shell, DankMaterialShell, windows, workspaces, Super |
| [gnome.md](gnome.md) | Desktop: app launching, screenshots, lock, clipboard history, emoji, top-bar extensions | GNOME, screenshot, install apps, Get Apps, clipboard, Clipboard Indicator, Caffeine, Vitals, Executor, widgets, dock |
| [extensions.md](extensions.md) | What each GNOME extension does and how to use it: clipboard history, system stats, keep awake, script output in top bar (custom widgets), hiding UI, blur | Clipboard Indicator, Vitals, Caffeine, Executor, Just Perfection, Blur my Shell, widget |
| [shell.md](shell.md) | zsh line editing, history search, fuzzy finding, jumping to folders, aliases | zsh, fzf, zoxide, autosuggestions, ll, cat, bat, eza, dm-apps |
| [tmux.md](tmux.md) | Terminal sessions, panes, windows, save/restore | tmux, prefix, split, pane, detach, resurrect |
| [git.md](git.md) | lazygit and delta (git in the terminal, readable diffs) | git, lazygit, lg, delta, diff, stage, commit |

Conventions: Super is the Windows/⌘ key. "Prefix" is tmux's Ctrl+B.
Bindings listed are the ones set on dev-machines; if a key does nothing,
check whether another tool (usually PaperWM) has claimed it, with
`gsettings list-recursively | grep -i '<key>'`.
