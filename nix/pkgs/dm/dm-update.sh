# dm-update: move this computer to the newest dev-machines release.
# /etc/nixos/flake.nix follows the repo's `stable` branch; this re-locks it
# to the branch's newest commit and rebuilds. If the rebuild fails, the old
# lock comes back and nothing changes. Older versions stay in the boot menu.
# Log: /var/log/dm-update.log.

export PATH=$PATH:/run/current-system/sw/bin:/run/wrappers/bin
dir=/etc/nixos
log=/var/log/dm-update.log

if [[ ! -f $dir/settings.json ]]; then
  echo "dm-update: this computer is set up from a repo, not the installer." >&2
  echo "Update it there: git pull, then nixos-rebuild switch --flake .#<host> --sudo" >&2
  exit 1
fi
((EUID == 0)) || exec sudo "$0" "$@"

# One change at a time (shared with dm-apply)
exec 9>/run/dm-apply.lock
flock 9

old=$(cat /etc/dev-machines-version 2>/dev/null || echo unknown)
cp "$dir/flake.lock" "$dir/flake.lock.previous"
trap 'rm -f "$dir/flake.lock.previous"' EXIT

echo "Checking for a new release..."
echo "== $(date) dm-update from $old" >>"$log"
if ! nix flake update --flake "$dir" >>"$log" 2>&1; then
  cp "$dir/flake.lock.previous" "$dir/flake.lock"
  echo "dm-update: couldn't reach the release (no internet?). Last lines of $log:" >&2
  tail -n 5 "$log" >&2
  exit 1
fi
if cmp -s "$dir/flake.lock" "$dir/flake.lock.previous"; then
  echo "Up to date: dev-machines $old."
  exit 0
fi

echo "Installing the update (the log is $log)..."
if nixos-rebuild switch --flake "$dir" >>"$log" 2>&1; then
  git -C "$dir" add flake.lock
  git -C "$dir" -c user.name=dev-machines -c user.email=dev-machines@localhost \
    commit -qm "dm-update: $old -> $(cat /etc/dev-machines-version)" >>"$log" 2>&1 || true
  echo "Updated: dev-machines $old -> $(cat /etc/dev-machines-version)."
  echo "What's new: https://github.com/shpeedle/dev-machines/blob/stable/CHANGELOG.md"
else
  cp "$dir/flake.lock.previous" "$dir/flake.lock"
  echo "The update failed, so nothing changed. Last lines of $log:" >&2
  tail -n 15 "$log" >&2
  exit 1
fi
