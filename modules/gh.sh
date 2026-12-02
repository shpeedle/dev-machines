#!/usr/bin/env bash
# GitHub CLI from GitHub's official apt repository.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

add_apt_repo github-cli \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://cli.github.com/packages stable main" \
  https://cli.github.com/packages/githubcli-archive-keyring.gpg
log "Installing GitHub CLI"
apt_install gh
