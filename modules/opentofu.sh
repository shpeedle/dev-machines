#!/usr/bin/env bash
# OpenTofu from its official apt repository.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

add_apt_repo opentofu \
  "deb [signed-by=@KEYRINGS@] https://packages.opentofu.org/opentofu/tofu/any/ any main" \
  https://get.opentofu.org/opentofu.gpg \
  https://packages.opentofu.org/opentofu/tofu/gpgkey
log "Installing OpenTofu"
apt_install tofu
