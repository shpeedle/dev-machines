#!/usr/bin/env bash
# zsh as login shell. Shared config lives in the repo (dotfiles/zshrc.sh,
# symlinked to ~/.config/dev-machines/zshrc); ~/.zshrc is user-owned and
# just sources it.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

have zsh || apt_install zsh
# Grey as-you-type suggestions from history (→ or ctrl-e accepts). Universe,
# but a small zsh script whose Ubuntu version is upstream's latest release.
[[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] || apt_install zsh-autosuggestions

link_file "$DM_ROOT/dotfiles/zshrc.sh" "$DM_ENV_DIR/zshrc"
link_file "$DM_ROOT/dotfiles/starship.toml" "$HOME/.config/starship.toml"
zsh_line='[ -f "$HOME/.config/dev-machines/zshrc" ] && . "$HOME/.config/dev-machines/zshrc"'
if [[ ! -f $HOME/.zshrc ]]; then
  cp "$DM_ROOT/dotfiles/zshrc.user" "$HOME/.zshrc"
  log "Created ~/.zshrc (sources the shared config)"
else
  hook_rc "$HOME/.zshrc" 'dev-machines/zshrc' "$zsh_line"
fi

zsh_path=$(command -v zsh)
current=$(getent passwd "$USER" | cut -d: -f7)
if [[ ${DM_ZSH_DEFAULT:-1} == 1 && $current != "$zsh_path" ]]; then
  log "Setting login shell to $zsh_path (takes effect at next login)"
  sudo usermod -s "$zsh_path" "$USER"
fi
