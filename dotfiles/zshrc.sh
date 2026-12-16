# dev-machines: shared zsh config, symlinked to ~/.config/dev-machines/zshrc.
# Edit it in the repo; `dm update` brings changes to every machine.
# Personal or per-machine settings go in ~/.zshrc, after the line that
# sources this file.

# Toolchain PATH and env first: everything below needs mise's tools on PATH.
[ -f "$HOME/.config/dev-machines/env.sh" ] && . "$HOME/.config/dev-machines/env.sh"

HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space
setopt auto_cd interactive_comments no_beep

bindkey -e                                   # emacs-style line editing
bindkey '^[[1;5C' forward-word               # ctrl-right
bindkey '^[[1;5D' backward-word              # ctrl-left

autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'   # case-insensitive

# Prompt: Starship. The catppuccin powerline prompt in the desktop's
# terminals (needs the Nerd Font the shell module installs); the plain one
# (✓/✗, git info) over SSH and on the text console, where the font is the
# other end's. Set either way, as tmux hands its first shell's value to later panes.
# Fallback if it isn't installed: cwd (git branch) %
if command -v starship >/dev/null; then
  if [[ -n ${WAYLAND_DISPLAY:-$DISPLAY} && -z $SSH_CONNECTION && -f ~/.config/starship-catppuccin.toml ]]; then
    export STARSHIP_CONFIG=~/.config/starship-catppuccin.toml
  else
    export STARSHIP_CONFIG=~/.config/starship.toml
  fi
  eval "$(starship init zsh)"
else
  autoload -Uz vcs_info
  precmd() { vcs_info }
  zstyle ':vcs_info:git:*' formats ' (%b)'
  setopt prompt_subst
  PROMPT='%F{cyan}%~%f%F{yellow}${vcs_info_msg_0_}%f %# '
fi

# Grey suggestions from history as you type; → or ctrl-e accepts, alt-f one word
as=/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -f $as ]] && . $as
unset as

# fzf: ctrl-r history search, ctrl-t file picker
[[ -t 0 ]] && command -v fzf >/dev/null && source <(fzf --zsh)

# zoxide: `z proj` jumps to a frequently used dir, `zi` picks with fzf
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"

# eza for listings and tree, bat for cat (original cat: \cat). Plain `ls`
# stays real ls: eza's options differ (e.g. `ls -t`), so pasted commands
# would break.
if command -v eza >/dev/null; then
  alias ll='eza -lah --git --group-directories-first'
  alias la='eza -a --group-directories-first'
  alias tree='eza --tree --git-ignore'
else
  alias ll='ls -lah'
fi
command -v bat >/dev/null && alias cat='bat --paging=never'

# `t`: attach to the main tmux session, creating (and restoring) it if needed
alias t='tmux new-session -A -s main'

# lazygit: git in the terminal (? shows its keys)
alias lg='lazygit'
