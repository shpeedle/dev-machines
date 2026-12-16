#!/usr/bin/env bash
# ChatGPT desktop app from OpenAI's apt repo. amd64 only.
# The key is pinned in keys/chatgpt.gpg (checked against its fingerprint).
# The repo entry is written the way the package writes it itself, so the two
# never conflict.
# Usage: apps/chatgpt.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

list=/etc/apt/sources.list.d/chatgpt.sources
keyring=/usr/share/keyrings/chatgpt-archive-keyring.gpg
fpr=3BFA0E4AE8B8CC16A2D9BA684A3B4A566C4660E4

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y chatgpt
  sudo rm -f "$list" "$keyring"
  exit
fi
[[ $(deb_arch) == amd64 ]] || die "ChatGPT isn't available for $(deb_arch)"
got=$(gpg --show-keys --with-colons "$DM_ROOT/keys/chatgpt.gpg" 2>/dev/null | awk -F: '/^fpr/ {print $10; exit}')
[[ $got == "$fpr" ]] || die "keys/chatgpt.gpg isn't the expected key"
sudo install -m 0644 "$DM_ROOT/keys/chatgpt.gpg" "$keyring"
sudo tee "$list" >/dev/null <<SOURCES
X-Repolib-Name: ChatGPT
Types: deb
URIs: https://persistent.oaistatic.com/codex-app-prod/linux/deb
Suites: stable
Components: main
Architectures: amd64
Signed-By: $keyring
SOURCES
sudo apt-get update -qq
log "Installing ChatGPT"
apt_install chatgpt
