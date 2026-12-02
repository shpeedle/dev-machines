#!/usr/bin/env bash
# tmux config (dotfiles/tmux.conf) plus tmux-resurrect and tmux-continuum,
# so terminal sessions (windows, panes, working dirs) survive reboots.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

have tmux || apt_install tmux
plugins="$HOME/.local/share/tmux/plugins"
for p in tmux-resurrect tmux-continuum; do
  if [[ -d $plugins/$p/.git ]]; then
    if [[ $DM_UPGRADE == 1 ]]; then
      log "Updating $p"
      git -C "$plugins/$p" pull -q --ff-only
    fi
  else
    log "Installing $p"
    git clone -q --depth 1 "https://github.com/tmux-plugins/$p" "$plugins/$p"
  fi
done
link_file "$DM_ROOT/dotfiles/tmux.conf" "$HOME/.config/tmux/tmux.conf"
