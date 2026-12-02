#!/usr/bin/env bash
# Base apt packages (packages/apt-base.txt) and the shell env hook.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# btop, ripgrep, fzf, etc. live in "universe". It's on by default for desktop
# installs but can be missing from minimal/cloud images.
if ! apt-cache policy | grep -q '/universe '; then
  log "Enabling the universe repository"
  apt_install software-properties-common
  sudo add-apt-repository -y universe
fi

log "Refreshing apt package index"
sudo apt-get update -qq

mapfile -t pkgs < <(read_pkg_list "$DM_ROOT/packages/apt-base.txt")
log "Installing base packages: ${pkgs[*]}"
apt_install "${pkgs[@]}"

mkdir -p "$HOME/.local/bin"
# fd now comes from mise; drop the old fdfind symlink that would shadow it.
if [[ $(readlink "$HOME/.local/bin/fd" 2>/dev/null) == /usr/bin/fdfind ]]; then
  rm "$HOME/.local/bin/fd"
fi

# Shared shell env (symlinked from the repo) and the `dm` command.
link_file "$DM_ROOT/dotfiles/env.sh" "$DM_ENV_FILE"
link_file "$DM_ROOT/bin/dm" "$HOME/.local/bin/dm"
hook_rc "$HOME/.bashrc" 'dev-machines/env.sh' "$DM_RC_LINE"
