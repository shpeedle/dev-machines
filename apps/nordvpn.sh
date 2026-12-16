#!/usr/bin/env bash
# NordVPN's app from NordVPN's apt repo. Named nordvpn-app, like the entry
# NordVPN's own installer writes, so the two never conflict.
# Usage: apps/nordvpn.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y nordvpn-gui
  remove_apt_repo nordvpn-app
  sudo rm -f /etc/apt/trusted.gpg.d/nordvpn_public.asc
  exit
fi
sudo rm -f /etc/apt/trusted.gpg.d/nordvpn_public.asc   # the installer's unscoped key
add_apt_repo nordvpn-app \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://repo.nordvpn.com/deb/nordvpn/debian stable main" \
  https://repo.nordvpn.com/gpg/nordvpn_public.asc
log "Installing NordVPN"
apt_install nordvpn-gui
