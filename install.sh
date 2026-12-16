#!/usr/bin/env bash
# dev-machines installer: sets up an Ubuntu dev environment.
# Safe to re-run: each module skips what's already installed.
set -euo pipefail
DM_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DM_ROOT
# shellcheck source=lib/common.sh
source "$DM_ROOT/lib/common.sh"
# shellcheck source=lib/modules.sh
source "$DM_ROOT/lib/modules.sh"   # MODULES (run order) and this machine's selection

usage() {
  cat <<USAGE
Usage: ./install.sh [--only a,b] [--skip a,b] [--desktop|--headless] [--upgrade]

Runs the modules chosen for this machine (picked in dm; all if none chosen).
--only runs just those modules this time, chosen or not.

Modules: ${MODULES[*]}
USAGE
}

only='' skip=''
while [[ $# -gt 0 ]]; do
  case $1 in
    --only) only=$2; shift ;;
    --skip) skip=$2; shift ;;
    --desktop) export DM_PROFILE=desktop ;;
    --headless) export DM_PROFILE=headless ;;
    --upgrade) export DM_UPGRADE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Unknown option: $1" ;;
  esac
  shift
done

[[ $EUID -ne 0 ]] || die "Run as your normal user (not root); the installer uses sudo when it needs to."

profile=$(detect_profile)
export DM_PROFILE=$profile
[[ $profile == desktop ]] || skip="$skip,desktop"

mkdir -p "$DM_STATE_DIR"
log_file="$DM_STATE_DIR/install-$(date +%Y%m%d-%H%M%S).log"
exec > >(tee -a "$log_file") 2>&1
log "dev-machines: profile=$profile log=$log_file"

# Ask for the sudo password once, then keep the ticket alive while we run.
sudo -v
( while kill -0 "$$" 2>/dev/null; do sudo -n true; sleep 50; done ) 2>/dev/null &

mapfile -t chosen < <(selected_modules)
failed=()
for m in "${MODULES[@]}"; do
  if [[ -n $only ]]; then
    [[ ",$only," == *",$m,"* ]] || continue
  else
    [[ " ${chosen[*]} " == *" $m "* ]] || continue
  fi
  [[ ",$skip," != *",$m,"* ]] || continue
  printf '\n'; log "── $m ──"
  load_env
  if ! bash "$DM_ROOT/modules/$m.sh"; then
    [[ $m != base ]] || die "base module failed; stopping."
    failed+=("$m"); warn "module '$m' failed"
  else
    mark_installed "$m"
  fi
done

printf '\n'
"$DM_ROOT/verify.sh" "--$profile" || true
printf '\n'
log "Open a new terminal (log out/in if your shell changed) to pick up PATH changes."
[[ ${#failed[@]} -eq 0 ]] || die "FAILED: ${failed[*]} (see $log_file)"
