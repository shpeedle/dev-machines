# dm-apply SETTINGS.json: make SETTINGS.json this computer's
# /etc/nixos/settings.json and rebuild. The Dev Machines app runs it through
# pkexec (which asks for the password).
# dm-apply --patch FILE.patch [MESSAGE]: apply a git patch to /etc/nixos,
# rebuild, and commit it with MESSAGE (dm-nixos apply and undo).
# If the rebuild fails, the previous config comes back. Log: /var/log/dm-apply.log.

export PATH=$PATH:/run/current-system/sw/bin:/run/wrappers/bin
dir=/etc/nixos
log=/var/log/dm-apply.log

[[ -f $dir/settings.json ]] || { echo "dm-apply: $dir/settings.json not found" >&2; exit 1; }

# One change at a time
exec 9>/run/dm-apply.lock
flock 9

if [[ ${1-} == --patch ]]; then
  patch=${2:?usage: dm-apply --patch FILE.patch [MESSAGE]}
  message=${3:-Changed with dm-nixos}
  # Check against the files as they are now; git refuses paths outside /etc/nixos
  git -C "$dir" apply --check "$patch" ||
    { echo "dm-apply: the change no longer fits /etc/nixos (it changed since); start over with dm-nixos reset" >&2; exit 1; }
  # Commit only the files the patch touches, not other edits in /etc/nixos
  mapfile -t files < <(git -C "$dir" apply --numstat "$patch" | cut -f3)
  change() { git -C "$dir" apply "$patch"; }
  undo() { git -C "$dir" apply -R "$patch"; }
else
  new=${1:?usage: dm-apply SETTINGS.json}
  jq -e 'type == "object" and (.user.name | type == "string") and (.hostName | type == "string")' "$new" >/dev/null ||
    { echo "dm-apply: $new isn't a settings file" >&2; exit 1; }
  change() { cp "$dir/settings.json" "$dir/settings.json.previous" && jq . "$new" >"$dir/settings.json"; }
  undo() { mv "$dir/settings.json.previous" "$dir/settings.json"; }
  files=(settings.json)
  message="Settings changed in the Dev Machines app"
fi

change
echo "== $(date) dm-apply $*" >>"$log"
# By the name in settings.json, which a change may have just renamed
if nixos-rebuild switch --flake "$dir#$(jq -r .hostName "$dir/settings.json")" >>"$log" 2>&1; then
  rm -f "$dir/settings.json.previous"
  git -C "$dir" add -A -- "${files[@]}"
  git -C "$dir" -c user.name=dev-machines -c user.email=dev-machines@localhost \
    commit -qm "$message" -- "${files[@]}" >>"$log" 2>&1 || true
else
  undo
  echo "The rebuild failed, so the previous config is back. Last lines of $log:" >&2
  tail -n 15 "$log" >&2
  exit 1
fi
