#!/usr/bin/env bash
# GUI desktop apps: apt packages, VS Code, Google Chrome, and Flathub apps.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

new_flatpak=0; have flatpak || new_flatpak=1
mapfile -t pkgs < <(read_pkg_list "$DM_ROOT/packages/apt-desktop.txt")
log "Installing desktop apt packages: ${pkgs[*]}"
apt_install "${pkgs[@]}"

# VS Code from Microsoft's apt repo (updates come with `apt upgrade`).
if [[ ! -f /etc/apt/sources.list.d/vscode.list ]]; then
  log "Adding VS Code apt repository"
  # Stop the package's install script from adding a second, conflicting copy of the repo.
  echo "code code/add-microsoft-repo boolean false" | sudo debconf-set-selections
  add_apt_repo vscode \
    "deb [arch=$(deb_arch) signed-by=@KEYRINGS@] https://packages.microsoft.com/repos/code stable main" \
    https://packages.microsoft.com/keys/microsoft.asc
fi
log "Installing VS Code"
apt_install code

# Google Chrome from Google's signed apt repo, so apt verifies every package.
# amd64 only (Google doesn't build Chrome for arm64 Linux).
if [[ $(deb_arch) == amd64 ]]; then
  if [[ ! -f /etc/apt/sources.list.d/google-chrome.list ]]; then
    log "Adding Google Chrome apt repository"
    # Stop Chrome's package from rewriting the repo entry with its own key setup.
    printf 'repo_add_once="false"\nrepo_reenable_on_distupgrade="false"\n' |
      sudo tee /etc/default/google-chrome >/dev/null
    add_apt_repo google-chrome \
      "deb [arch=amd64 signed-by=@KEYRINGS@] https://dl.google.com/linux/chrome/deb/ stable main" \
      https://dl.google.com/linux/linux_signing_key.pub
  fi
  log "Installing Google Chrome"
  apt_install google-chrome-stable
else
  warn "Skipping Google Chrome: not available for $(deb_arch)"
fi

# Flathub apps (system-wide). `flatpak update` also pulls in the GL runtime
# that matches the NVIDIA driver, which games and GPU apps need.
log "Adding Flathub"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
mapfile -t apps < <(read_pkg_list "$DM_ROOT/packages/flatpak.txt")
log "Installing Flatpak apps: ${apps[*]}"
sudo flatpak install -y --noninteractive flathub "${apps[@]}"
sudo flatpak update -y --noninteractive

# Flatpak's app folder joins the desktop's search path only at login.
if [[ $new_flatpak == 1 ]]; then
  warn "Log out and back in to see the Flatpak apps in the app menu (first install only)."
fi
