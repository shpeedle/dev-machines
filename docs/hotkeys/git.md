# Git tools: lazygit and delta

Keywords: git, lazygit, lg, delta, diff, log, stage, unstage, commit, push,
pull, branch, rebase, stash, conflict, pager.

Both are installed by mise (dotfiles/mise.toml). Git settings for delta are
in dotfiles/gitconfig, included from ~/.gitconfig.

## lazygit (run `lg` in a repo)

Keys are case-sensitive: `p` pulls, `P` pushes.

| Task | Keys | Notes |
|---|---|---|
| Show every key for the current panel | `?` | |
| Switch panel (status, files, branches, commits, stash) | `1` … `5`, or ← / → | |
| Move in a list | ↑ / ↓ | |
| Stage / unstage a file | `Space` | In the files panel |
| Stage all | `a` | |
| Stage single lines | `Enter` on a file, then `Space` on lines | Esc goes back |
| Commit | `c` | Type message, Enter |
| Push / pull | `P` / `p` | |
| Create a branch | `n` | In the branches panel |
| Check out a branch | `Space` | In the branches panel |
| Stash all changes | `s` | |
| Undo last action | `z` | |
| Search the current list | `/` | |
| Quit | `q` | |

## delta (automatic in git diff, log -p, show)

| Task | Keys / command | Notes |
|---|---|---|
| Jump to next / previous file in a diff | `n` / `N` | In the pager |
| Quit the pager | `q` | |
| Side-by-side diff | `git -c delta.side-by-side=true diff` | |
| Plain git diff without delta | `git --no-pager diff` | |

Merge conflicts show the base version too (`merge.conflictStyle = zdiff3`).
