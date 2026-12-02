#!/usr/bin/env bash
# GPU driver: if there's an NVIDIA card but no NVIDIA driver installed (fresh
# install, or an Ubuntu release upgrade removed it), install the driver
# Ubuntu recommends for the card. Reboot afterwards.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if ! lspci 2>/dev/null | grep -qiE '(vga|3d).*nvidia'; then
  exit 0
fi
if dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'nvidia-driver-*' 2>/dev/null | grep -q '^ii '; then
  log "NVIDIA driver installed: $(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 'nvidia-driver-*' | awk '/^ii /{print $2}' | head -n1)"
  exit 0
fi
have ubuntu-drivers || apt_install ubuntu-drivers-common
log "NVIDIA GPU without a driver: installing Ubuntu's recommended driver"
sudo ubuntu-drivers install
warn "NVIDIA driver installed: reboot to load it."
