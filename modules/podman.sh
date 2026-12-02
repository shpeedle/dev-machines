#!/usr/bin/env bash
# Podman (rootless containers) and podman-compose, from Ubuntu's repos.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

log "Installing podman"
apt_install podman podman-compose

# Ubuntu ships no unqualified-search registries, so `podman pull nginx` fails.
# Let short names resolve to Docker Hub for this user (doesn't override an
# existing config).
conf="$HOME/.config/containers/registries.conf"
if [[ ! -f $conf ]]; then
  mkdir -p "$(dirname "$conf")"
  echo 'unqualified-search-registries = ["docker.io"]' > "$conf"
  log "Wrote $conf (short image names resolve to docker.io)"
fi
