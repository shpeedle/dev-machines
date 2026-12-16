#!/usr/bin/env bash
# Brave from Brave's signed apt repo (amd64 and arm64). Like Chrome's, its
# package would add a second, conflicting repo entry; the defaults file
# stops that.
# Usage: apps/brave.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y brave-browser
  remove_apt_repo brave-browser
  sudo rm -f /etc/default/brave-browser
  exit
fi
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' |
  sudo tee /etc/default/brave-browser >/dev/null
add_apt_repo brave-browser \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://brave-browser-apt-release.s3.brave.com/ stable main" \
  https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
log "Installing Brave"
apt_install brave-browser
