# Shell hotkeys and aliases (zsh)

Keywords: zsh, terminal, command line, history, search history, fzf, fuzzy
find, zoxide, jump to folder, cd, autosuggestions, suggestions, completion,
tab, aliases, ll, la, tree, cat, bat, eza, lg, dm, dashboard, Get Apps,
settings, apply.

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

## Project tools (NixOS installs)

On machines set up with the installer, languages and runtimes live in each
project, not on the system (see
[nix/installer/README.md](../../nix/installer/README.md)).

| Task | Command |
|---|---|
| Give a project its tools (loaded on `cd`) | `dm-devshell python` (node, go, rust, c) |
| Run a command once without installing it | `, <cmd>` e.g. `, cowsay hi` |
| Which package has a command | type it: a missing command says |
| Allow a project's `.envrc` after editing it | `direnv allow` |
| Apps, tools, settings, updates (dashboard) | `dm` |
| Update the computer to the newest release | `dm update` (or `dm-update`) |
| Back up or restore the home folder | `ampm` (dashboard; first run sets up storage), `ampm --help` |
| List apps and tools (`*` = installed) | `dm list` |
| Install / remove apps or tools | `dm add slack zoom` / `dm remove zoom` (same list as Get Apps, Super+Shift+A) |
| Open an installed app | `dm open slack`, or `o` on it in `dm`'s Apps list |
| Change a setting | `dm settings` lists them; `dm set theme.accent=teal greeter.battery=on` |
| Why did the last change fail | `dm log` |

## The `dm` dashboard

`dm` with no command (Dev Machines in the launcher; Get Apps,
Super+Shift+A, opens it at Apps). The bottom line shows the keys for where
you are. Code: nix/pkgs/dm/dm.py.

| Task | Keys | Notes |
|---|---|---|
| Move | ↑ ↓ or `j` `k` | PgUp/PgDn jump 10 rows |
| Open a section (Overview, Apps, Tools, Settings, Update) | Enter, → or `l` | |
| Back to the menu | Esc, ← or `h` | In Settings ← → change the value instead, so use Esc |
| Tick an app or tool to add or remove | Space or Enter | Nothing changes until you apply |
| Search apps or tools | `/`, then type | Enter goes to the list; Esc clears |
| Open an installed app | `o` | Apps only |
| Change a setting | ← → (or Space) | Enter types a value for text settings |
| Apply everything picked | `a` | One rebuild and one password prompt; answer `y` or `n` |
| Check for or install an update | Enter | In Update |
| Scroll the rebuild's output | ↑ ↓ | Esc goes back once it's done |
| Quit | `q` (or Esc in the menu) | |
