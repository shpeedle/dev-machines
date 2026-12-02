#!/usr/bin/env bash
# Rust via rustup (stable toolchain, default profile + rust-analyzer).
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

rustup="$HOME/.cargo/bin/rustup"
if [[ -x $rustup ]]; then
  if [[ $DM_UPGRADE == 1 ]]; then
    log "Updating Rust toolchain"
    "$rustup" self update || true
    "$rustup" update stable
  else
    log "Rust already installed ($("$HOME/.cargo/bin/rustc" --version))"
  fi
else
  log "Installing rustup + stable toolchain"
  dl https://sh.rustup.rs |
    sh -s -- -y --no-modify-path --profile default --default-toolchain stable
fi
"$rustup" component add rust-analyzer
