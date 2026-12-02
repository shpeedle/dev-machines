#!/usr/bin/env bash
# mise (from its signed apt repo) + the latest-stable CLI tools listed in
# dotfiles/mise.toml. mise verifies checksums, and signatures/provenance
# (cosign, SLSA, GitHub attestations, minisign) where a project publishes them.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ! -f /etc/apt/sources.list.d/mise.list ]]; then
  log "Adding mise apt repository"
  add_apt_repo mise \
    "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://mise.jdx.dev/deb stable main" \
    https://mise.jdx.dev/gpg-key.pub
fi
log "Installing mise"
apt_install mise

link_file "$DM_ROOT/dotfiles/mise.toml" "$HOME/.config/mise/config.toml"

# A GitHub token avoids API rate limits when resolving "latest" versions.
if [[ -z ${GITHUB_TOKEN:-} ]] && have gh; then
  GITHUB_TOKEN=$(gh auth token 2>/dev/null || true)
  export GITHUB_TOKEN
fi

log "Installing CLI tools from dotfiles/mise.toml"
mise install --yes
if [[ $DM_UPGRADE == 1 ]]; then
  log "Upgrading CLI tools to latest"
  mise upgrade --yes
fi
