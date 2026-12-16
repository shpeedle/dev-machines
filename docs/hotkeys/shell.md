# Shell hotkeys and aliases (zsh)

Keywords: zsh, terminal, command line, history, search history, fzf, fuzzy
find, zoxide, jump to folder, cd, autosuggestions, suggestions, completion,
tab, aliases, ll, la, tree, cat, bat, eza, lg, dm, dashboard, apps, settings.

Config: dotfiles/zshrc.sh. Line editing is emacs-style.

## History and suggestions

| Task | Keys | Notes |
|---|---|---|
| Search shell history (fuzzy) | Ctrl+R | fzf; type words in any order, Enter runs, Tab puts it on the line |
| Accept the grey suggestion | → or Ctrl+E | zsh-autosuggestions, from your history |
| Accept one word of the suggestion | Alt+F | |
| Previous / next command | ↑ / ↓ | |

## Finding files and folders

| Task | Keys / command | Notes |
|---|---|---|
| Insert a file path (fuzzy picker) | Ctrl+T | fzf |
| cd into a subfolder (fuzzy picker) | Alt+C | fzf |
| Fuzzy-complete any argument | `**` then Tab | e.g. `vim **<Tab>`, `cd **<Tab>`, `kill **<Tab>` |
| Jump to a folder you've visited | `z <part of name>` | zoxide, e.g. `z dev-mach` |
| Pick a visited folder from a list | `zi` | zoxide + fzf |
| Complete commands, options, paths | Tab | Menu: arrows to pick; case-insensitive |

## Editing the command line

| Task | Keys |
|---|---|
| Start / end of line | Ctrl+A / Ctrl+E |
| Back / forward one word | Ctrl+← / Ctrl+→ (or Alt+B / Alt+F) |
| Delete word before cursor | Ctrl+W |
| Delete to end of line | Ctrl+K |
| Delete whole line | Ctrl+U |
| Paste what was just deleted | Ctrl+Y |
| Undo | Ctrl+_ |
| Clear screen | Ctrl+L |
| Cancel the line | Ctrl+C |

## Aliases

| Task | Command | Does |
|---|---|---|
| Long listing with git status | `ll` | eza -lah --git |
| List including hidden files | `la` | eza -a |
| Folder tree (respects .gitignore) | `tree` | eza --tree |
| Show a file with highlighting | `cat <file>` | bat; plain cat is `\cat` |
| Attach/create the main tmux session | `t` | see [tmux.md](tmux.md) |
| Git in the terminal | `lg` | lazygit; see [git.md](git.md) |

Plain `ls` is real ls (eza's options differ).

## The `dm` dashboard

`dm` with no command. The bottom line shows the keys for where you are.
Code: bin/dm.

| Task | Keys | Notes |
|---|---|---|
| Move | ↑ ↓ or `j` `k` | PgUp/PgDn jump 10 rows |
| Open a section (Overview, Apps, Tools, Settings, Update) | Enter, → or `l` | |
| Back to the menu | Esc, ← or `h` | In Settings ← → change the value instead, so use Esc |
| Tick an app or tool to add or remove | Space or Enter | Nothing changes until you apply |
| Search apps or tools | `/`, then type | Enter goes to the list; Esc clears |
| Open an installed app | `o` | Apps only |
| Change a setting | ← → (or Space) | Enter types a value for text settings |
| Apply everything picked | `a` | Asks `y` or `n`, then the sudo password once |
| Check for, install or upgrade an update | Enter | In Update |
| Scroll the output of a change | ↑ ↓ | Esc goes back once it's done |
| Quit | `q` (or Esc in the menu) | |

