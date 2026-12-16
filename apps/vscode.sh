#!/usr/bin/env bash
# VS Code from Microsoft's apt repo (updates come with `apt upgrade`).
# Usage: apps/vscode.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y code
  remove_apt_repo vscode
  exit
fi
# Stop the package's install script from adding a second, conflicting copy of the repo.
echo "code code/add-microsoft-repo boolean false" | sudo debconf-set-selections
add_apt_repo vscode \
  "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://packages.microsoft.com/repos/code stable main" \
  https://packages.microsoft.com/keys/microsoft.asc
log "Installing VS Code"
apt_install code
