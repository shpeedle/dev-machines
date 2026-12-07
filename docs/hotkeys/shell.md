# Shell hotkeys and aliases (zsh)

Keywords: zsh, terminal, command line, history, search history, fzf, fuzzy
find, zoxide, jump to folder, cd, autosuggestions, suggestions, completion,
tab, aliases, ll, la, tree, cat, bat, eza, lg.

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
| Update the computer to the newest release | `dm-update` |
| Back up or restore the home folder | `ampm` (dashboard; first run sets up storage), `ampm --help` |
| List apps (`*` = installed) | `dm-apps` |
| Install / remove apps | `dm-apps add slack zoom` / `dm-apps rm zoom` (same list as Get Apps, Super+Shift+A) |
| Change the computer by asking an AI (Claude Code, Codex or opencode) | `dm-ai "install tailscale"`: it edits a copy of the config, then shows the diff and asks before applying |
| Pick the AI agent when several are installed | `DM_AI_AGENT=opencode dm-ai "..."` (claude, codex, opencode) |
| AI agents are sandboxed: what they can reach | the project folder and their own login; the rest of home is a throwaway copy, secrets (`~/.ssh`, gh, cloud, browsers) hidden, no `sudo` (`dm-sandbox`) |
| Let an AI agent use the GitHub CLI (push over https, open PRs) | `DM_SANDBOX_GH=1 claude` (codex, opencode) |
| Run an AI agent without the sandbox | `DM_NO_SANDBOX=1 claude` |
| Sandbox another program the same way | `dm-sandbox <cmd>` |
| Review / apply / drop AI changes not applied yet | `dm-ai diff` / `dm-ai apply` / `dm-ai reset` |
