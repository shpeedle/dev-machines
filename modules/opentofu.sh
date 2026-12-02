#!/usr/bin/env bash
# OpenTofu from its official apt repository.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ! -f /etc/apt/sources.list.d/opentofu.list ]]; then
  log "Adding OpenTofu apt repository"
  add_apt_repo opentofu \
    "deb [signed-by=@KEYRINGS@] https://packages.opentofu.org/opentofu/tofu/any/ any main" \
    https://get.opentofu.org/opentofu.gpg \
    https://packages.opentofu.org/opentofu/tofu/gpgkey
fi
log "Installing OpenTofu"
apt_install tofu
