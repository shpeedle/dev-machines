# Hotkeys and shortcuts: index

Cheat sheets for everything dev-machines installs, one file per area. Each
table row starts with the task in plain words, then the keys, so searching
for the task ("search history", "split pane", "stage file") finds the row.

To search: `rg -i '<task words>' docs/hotkeys/`

| File | Covers | Keywords |
|---|---|---|
| [niri.md](niri.md) | The desktop: windows, workspaces, launcher, dock, clipboard history, screenshots, lock, Get Apps, emoji | niri, Dux Shell, DankMaterialShell, windows, workspaces, screenshot, install apps, Get Apps, clipboard, keep awake, Super |
| [shell.md](shell.md) | zsh line editing, history search, fuzzy finding, jumping to folders, aliases | zsh, fzf, zoxide, autosuggestions, ll, cat, bat, eza, dm-apps, dm-update, ampm, backup, restore, dm-ai, AI, Claude, Codex, opencode, sandbox, change settings |
| [tmux.md](tmux.md) | Terminal sessions, panes, windows, save/restore | tmux, prefix, split, pane, detach, resurrect |
| [git.md](git.md) | lazygit and delta (git in the terminal, readable diffs) | git, lazygit, lg, delta, diff, stage, commit |

Conventions: Super is the Windows/⌘ key. "Prefix" is tmux's Ctrl+B.
Bindings listed are the ones set on dev-machines; if a key does nothing,
check whether niri has claimed it: Super+Shift+/ lists niri's bindings
(`nix/home/niri.kdl`).
