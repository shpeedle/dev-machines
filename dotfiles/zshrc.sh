# dev-machines: shared zsh config, symlinked to ~/.config/dev-machines/zshrc.
# Edit it in the repo; `dm update` brings changes to every machine.
# Personal or per-machine settings go in ~/.zshrc, after the line that
# sources this file.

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

# Prompt: cwd (git branch) %
autoload -Uz vcs_info
precmd() { vcs_info }
zstyle ':vcs_info:git:*' formats ' (%b)'
setopt prompt_subst
PROMPT='%F{cyan}%~%f%F{yellow}${vcs_info_msg_0_}%f %# '

# fzf: ctrl-r history search, ctrl-t file picker
[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ] && . /usr/share/doc/fzf/examples/key-bindings.zsh

alias ll='ls -lah'

# dev-machines: toolchain PATH and env
[ -f "$HOME/.config/dev-machines/env.sh" ] && . "$HOME/.config/dev-machines/env.sh"
