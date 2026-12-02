#!/usr/bin/env bash
# Terraform from HashiCorp's official apt repository.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

add_apt_repo hashicorp \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://apt.releases.hashicorp.com $(os_codename) main" \
  https://apt.releases.hashicorp.com/gpg
log "Installing Terraform"
apt_install terraform
