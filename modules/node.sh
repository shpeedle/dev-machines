#!/usr/bin/env bash
# Node.js via nvm. NODE_VERSION defaults to the current LTS line.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

export NVM_DIR="$HOME/.nvm"
NODE_VERSION="${NODE_VERSION:-lts/*}"

if [[ ! -s $NVM_DIR/nvm.sh || $DM_UPGRADE == 1 ]]; then
  tag=$(github_latest_tag nvm-sh/nvm)
  log "Installing/updating nvm $tag"
  # PROFILE=/dev/null: don't let nvm edit rc files; env.sh handles that.
  dl "https://raw.githubusercontent.com/nvm-sh/nvm/$tag/install.sh" | PROFILE=/dev/null bash
else
  log "nvm already installed"
fi


set +u
# shellcheck disable=SC1091
. "$NVM_DIR/nvm.sh"
if [[ $DM_UPGRADE == 1 ]] || ! nvm ls "$NODE_VERSION" >/dev/null 2>&1; then
  log "Installing Node.js $NODE_VERSION"
  nvm install "$NODE_VERSION" --latest-npm
else
  log "Node.js $NODE_VERSION already installed ($(nvm version "$NODE_VERSION"))"
fi
nvm alias default "$NODE_VERSION" >/dev/null
set -u
