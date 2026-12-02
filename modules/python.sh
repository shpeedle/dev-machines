#!/usr/bin/env bash
# Python: system python3 (+ venv/pip/dev headers), pipx, and uv.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

log "Installing system Python packages"
apt_install python3 python3-venv python3-pip python3-dev pipx

# uv manages Python versions, venvs, and tools; it's much faster than pip.
if [[ -x $HOME/.local/bin/uv ]]; then
  if [[ $DM_UPGRADE == 1 ]]; then
    log "Updating uv"
    "$HOME/.local/bin/uv" self update
  else
    log "uv already installed ($("$HOME/.local/bin/uv" --version))"
  fi
else
  log "Installing uv"
  dl https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
fi
