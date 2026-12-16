#!/usr/bin/env bash
# PlanetScale CLI: the newest .deb from GitHub, checked against the release's
# checksums. `dm upgrade` doesn't move it; run this again (dm remove, dm add).
# Usage: apps/pscale.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y pscale
  exit
fi
install_github_deb planetscale/cli 'pscale_@V@_linux_@A@.deb' 'pscale_@V@_checksums.txt'
