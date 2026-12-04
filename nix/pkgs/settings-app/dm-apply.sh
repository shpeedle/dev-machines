# dm-apply SETTINGS.json: make SETTINGS.json this computer's
# /etc/nixos/settings.json and rebuild. The Dev Machines app runs it through
# pkexec (which asks for the password). If the rebuild fails, the previous
# settings come back. Log: /var/log/dm-apply.log.

export PATH=$PATH:/run/current-system/sw/bin:/run/wrappers/bin
new=${1:?usage: dm-apply SETTINGS.json}
dir=/etc/nixos
log=/var/log/dm-apply.log

[[ -f $dir/settings.json ]] || { echo "dm-apply: $dir/settings.json not found" >&2; exit 1; }
jq -e 'type == "object" and (.user.name | type == "string") and (.hostName | type == "string")' "$new" >/dev/null ||
  { echo "dm-apply: $new isn't a settings file" >&2; exit 1; }

# One change at a time
exec 9>/run/dm-apply.lock
flock 9

cp "$dir/settings.json" "$dir/settings.json.previous"
jq . "$new" >"$dir/settings.json"

echo "== $(date) dm-apply" >>"$log"
if nixos-rebuild switch --flake "$dir" >>"$log" 2>&1; then
  rm -f "$dir/settings.json.previous"
  git -C "$dir" add settings.json
  git -C "$dir" -c user.name=dev-machines -c user.email=dev-machines@localhost \
    commit -qm "Settings changed in the Dev Machines app" >>"$log" 2>&1 || true
else
  mv "$dir/settings.json.previous" "$dir/settings.json"
  echo "The rebuild failed, so the previous settings are back. Last lines of $log:" >&2
  tail -n 15 "$log" >&2
  exit 1
fi
