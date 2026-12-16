#!/usr/bin/env bash
# Google Chrome from Google's signed apt repo, so apt verifies every package.
# amd64 only (Google doesn't build Chrome for arm64 Linux).
# Usage: apps/chrome.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get remove -y google-chrome-stable
  remove_apt_repo google-chrome
  sudo rm -f /etc/default/google-chrome
  exit
fi
[[ $(deb_arch) == amd64 ]] || die "Google Chrome isn't available for $(deb_arch)"
# Stop Chrome's package from rewriting the repo entry with its own key setup,
# and drop the entry a hand-installed .deb leaves (it would conflict).
printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' |
  sudo tee /etc/default/google-chrome >/dev/null
sudo rm -f /etc/apt/sources.list.d/google-chrome.sources
add_apt_repo google-chrome \
  "deb [arch=amd64 signed-by=@KEYRINGS@] https://dl.google.com/linux/chrome/deb/ stable main" \
  https://dl.google.com/linux/linux_signing_key.pub
log "Installing Google Chrome"
apt_install google-chrome-stable
