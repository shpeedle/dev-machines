# dev-machines: PATH and env, sourced by bash and zsh.
# shellcheck shell=sh
# Linked from the repo by home-manager (nix/home/user.nix): edit it there,
# and the next `nixos-rebuild switch` brings the change.

_dm_prepend() { case ":$PATH:" in *":$1:"*) ;; *) PATH="$1:$PATH" ;; esac; }

# Binaries installed per user: `go install`, `cargo install`, uv tools, pipx
_dm_prepend "$HOME/go/bin"
_dm_prepend "$HOME/.cargo/bin"
_dm_prepend "$HOME/.local/bin"

export PATH
unset -f _dm_prepend
