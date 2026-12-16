#!/usr/bin/env bash
# Claude Code with Anthropic's own installer (native build in ~/.local/bin,
# updates itself). Per user: no sudo.
# Usage: apps/claude-code.sh install|remove   (run by dm; see lib/catalog.json)
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [[ ${1:-install} == remove ]]; then
  rm -rf "$HOME/.local/bin/claude" "$HOME/.local/share/claude"
  log "Removed Claude Code (your settings in ~/.claude stay)"
  exit
fi
log "Installing Claude Code"
dl https://claude.ai/install.sh | bash
