# dev-machines: toolchain PATH and env, sourced by bash and zsh.
# shellcheck shell=sh
# Symlinked from the repo: edit it there, and `dm update` (git pull) brings the
# change to every machine.

_dm_prepend() { case ":$PATH:" in *":$1:"*) ;; *) PATH="$1:$PATH" ;; esac; }

# Go (official tarball) and `go install`ed binaries
_dm_prepend /usr/local/go/bin
_dm_prepend "$HOME/go/bin"

# Rust (rustup)
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# Node.js (nvm)
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
if [ -n "${BASH_VERSION:-}" ] && [ -s "$NVM_DIR/bash_completion" ]; then . "$NVM_DIR/bash_completion"; fi

# User binaries: uv, pipx tools, fd symlink, dm (first in PATH)
_dm_prepend "$HOME/.local/bin"

export PATH
unset -f _dm_prepend
