#!/usr/bin/env bash
# Security updates: automatic security patches (unattended-upgrades), plus
# optional Ubuntu Pro, which adds patches for "universe" packages such as
# podman, flatpak and the ffmpeg libraries. Pro is free for personal use on up
# to 5 machines (https://ubuntu.com/pro). To attach: run `sudo pro attach`, or
# install with UBUNTU_PRO_TOKEN=<token> (never commit the token).
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

apt_install unattended-upgrades
if [[ ! -f /etc/apt/apt.conf.d/20auto-upgrades ]]; then
  log "Enabling automatic security updates"
  printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' |
    sudo tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null
fi

have pro || exit 0
if [[ $(pro status --format json | jq -r .attached) != true ]]; then
  if [[ -z ${UBUNTU_PRO_TOKEN:-} ]]; then
    log "Ubuntu Pro not attached (optional): 'sudo pro attach' adds security patches for universe packages."
    exit 0
  fi
  log "Attaching Ubuntu Pro with UBUNTU_PRO_TOKEN"
  sudo pro attach "$UBUNTU_PRO_TOKEN"
fi

# esm-apps is the part that patches universe packages (podman etc.).
if [[ $(pro status --format json | jq -r '.services[] | select(.name == "esm-apps") | .status') != enabled ]]; then
  log "Enabling esm-apps (security patches for universe packages)"
  sudo pro enable esm-apps
fi
log "Ubuntu Pro attached; esm-apps enabled"
