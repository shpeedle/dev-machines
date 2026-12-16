#!/usr/bin/env bash
# One-liner entry point for a fresh machine:
#   curl -fsSL https://raw.githubusercontent.com/shpeedle/dev-machines/ubuntu/bootstrap.sh | bash
# Pass installer options after "bash -s --", e.g. ... | bash -s -- --headless
set -euo pipefail

REPO_URL="${DM_REPO_URL:-https://github.com/shpeedle/dev-machines.git}"
# The Ubuntu setup lives on this branch; main is NixOS.
BRANCH="${DM_BRANCH:-ubuntu}"
DEST="${DM_DEST:-$HOME/repos/shpeedle/dev-machines}"

# git to clone; python3 for dm (both preinstalled on Ubuntu, missing in
# minimal containers).
if ! command -v git >/dev/null 2>&1 || ! command -v python3 >/dev/null 2>&1; then
  echo "==> Installing git and python3"
  sudo apt-get update -qq
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y git ca-certificates python3
fi

if [[ -d $DEST/.git ]]; then
  echo "==> Updating $DEST"
  git -C "$DEST" pull --ff-only
else
  echo "==> Cloning $REPO_URL to $DEST"
  mkdir -p "$(dirname "$DEST")"
  git clone -b "$BRANCH" "$REPO_URL" "$DEST"
fi

# stdin is the curl pipe; give the installer the terminal for sudo prompts.
# First run from a terminal with no options: pick apps and tools in dm's
# dashboard first (dm setup), which then installs everything.
if [[ -r /dev/tty && $# -eq 0 && ! -f $HOME/.config/dev-machines/modules ]]; then
  exec "$DEST/bin/dm" setup < /dev/tty
elif [[ -r /dev/tty ]]; then
  exec "$DEST/install.sh" "$@" < /dev/tty
else
  exec "$DEST/install.sh" "$@"
fi
