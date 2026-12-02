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

# Ubuntu ships fd as "fdfind" because of a name clash; expose it as "fd".
mkdir -p "$HOME/.local/bin"
[[ -e $HOME/.local/bin/fd ]] || ln -s /usr/bin/fdfind "$HOME/.local/bin/fd"

# Shared shell env (symlinked from the repo) and the `dm` command.
link_file "$DM_ROOT/dotfiles/env.sh" "$DM_ENV_FILE"
link_file "$DM_ROOT/bin/dm" "$HOME/.local/bin/dm"
hook_rc "$HOME/.bashrc" 'dev-machines/env.sh' "$DM_RC_LINE"
