#!/usr/bin/env bash
# balenaEtcher: the newest .deb from GitHub, checked against the release's
# checksums. amd64 only.
# Usage: apps/balena-etcher.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y balena-etcher
  exit
fi
[[ $(deb_arch) == amd64 ]] || die "balenaEtcher isn't available for $(deb_arch)"
install_github_deb balena-io/etcher 'balena-etcher_@V@_amd64.deb' 'SHA256SUMS.Linux.x64.txt'
