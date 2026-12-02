#!/usr/bin/env bash
# Run the full installer in a throwaway ubuntu container to test a clean install.
#   ./tests/container-test.sh [ubuntu-image] [install.sh options...]
# Defaults: ubuntu:24.04, --headless. Uses podman (or docker if podman is absent).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
image="${1:-docker.io/library/ubuntu:24.04}"; shift || true
[[ $# -gt 0 ]] || set -- --headless
engine=$(command -v podman || command -v docker) || { echo "need podman or docker" >&2; exit 1; }

# GITHUB_TOKEN (optional) avoids GitHub API rate limits when mise resolves versions.
"$engine" run --rm -e GITHUB_TOKEN -v "$root:/src:ro" "$image" bash -euc '
  apt-get update -qq && apt-get install -y -qq sudo ca-certificates >/dev/null
  useradd -m -s /bin/bash dev
  echo "dev ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dev
  cp -r /src /home/dev/dev-machines && chown -R dev: /home/dev/dev-machines
  sudo -u dev -H env GITHUB_TOKEN="${GITHUB_TOKEN:-}" /home/dev/dev-machines/install.sh "$@"
' _ "$@"
