#!/usr/bin/env bash
# Security updates: automatic security patches (unattended-upgrades) and
# Ubuntu Pro, which adds patches for "universe" packages such as podman.
# Pro is free for personal use on up to 5 machines: https://ubuntu.com/pro
# Desktops get an interactive sign-in. VMs attach only when given
# UBUNTU_PRO_TOKEN=<token> (never commit it), to save the 5 slots.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

apt_install unattended-upgrades
if [[ ! -f /etc/apt/apt.conf.d/20auto-upgrades ]]; then
  log "Enabling automatic security updates"
  printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' |
    sudo tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null
fi

if ! have pro; then
  warn "Ubuntu Pro client not found; skipping Pro (security patches for universe packages)."
  exit 0
fi

if [[ $(pro status --format json | jq -r .attached) != true ]]; then
  if [[ -n ${UBUNTU_PRO_TOKEN:-} ]]; then
    log "Attaching Ubuntu Pro with UBUNTU_PRO_TOKEN"
    sudo pro attach "$UBUNTU_PRO_TOKEN"
  elif [[ $(detect_profile) == desktop && -t 0 ]]; then
    log "Attaching Ubuntu Pro: open the link below, sign in, and enter the code shown."
    # Talk to the terminal directly: through the installer's log pipe, pro
    # (Python) buffers its output and the link/code never appear.
    # shellcheck disable=SC2024  # redirects target the user's own terminal
    sudo pro attach </dev/tty >/dev/tty 2>&1
  else
    warn "Ubuntu Pro not attached (VMs need UBUNTU_PRO_TOKEN). 'sudo pro attach' adds security patches for universe packages."
    exit 0
  fi
fi

# esm-apps is the part that patches universe packages (podman etc.).
if [[ $(pro status --format json | jq -r '.services[] | select(.name == "esm-apps") | .status') != enabled ]]; then
  log "Enabling esm-apps (security patches for universe packages)"
  sudo pro enable esm-apps
fi
log "Ubuntu Pro attached; esm-apps enabled"
