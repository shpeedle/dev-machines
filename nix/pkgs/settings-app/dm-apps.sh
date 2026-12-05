# dm-apps: the Get Apps list in a terminal.
#
#   dm-apps                  list the apps; * marks installed ones
#   dm-apps add slack zed    install apps (one rebuild for all of them)
#   dm-apps remove slack     remove apps
#
# Edits `tools` in /etc/nixos/settings.json and rebuilds through dm-apply,
# like Get Apps (Super+Shift+A). Keys are in the first column of the list.

settings=${DM_SETTINGS:-/etc/nixos/settings.json} # DM_SETTINGS: for tests
catalog=@tools@ # nix/modules/tools.json
log=/var/log/dm-apply.log

[[ -r $settings ]] || { echo "dm-apps: no $settings (this computer is set up from a repo)" >&2; exit 1; }

# This computer's tools, including what older group switches stand for
have=$(jq -c --slurpfile c "$catalog" \
  '.apps as $a | (.tools // []) + [$c[0].legacy | to_entries[] | select($a[.key] == true) | .value[]] | unique' \
  "$settings")

cmd=${1:-list}
[[ $# -gt 0 ]] && shift
case $cmd in
  list | ls)
    jq -r --argjson have "$have" '
      [.tools[] | select(.app)] | group_by(.group) | sort_by(.[0].group)[] |
      "\(.[0].group):", (.[] | "  \(if .key | IN($have[]) then "*" else " " end) \(.key | . + " " * (16 - length)) \(.name): \(.description)")
    ' "$catalog"
    exit 0
    ;;
  add | install) op=add ;;
  remove | rm | uninstall) op=remove ;;
  -h | --help | help)
    cat <<'HELP'
dm-apps                  list the apps; * marks installed ones
dm-apps add slack zed    install apps (one rebuild for all of them)
dm-apps remove slack     remove apps
Same as Get Apps (Super+Shift+A).
HELP
    exit 0
    ;;
  *) echo "dm-apps: unknown command '$cmd' (list, add, remove)" >&2; exit 1 ;;
esac

[[ $# -gt 0 ]] || { echo "usage: dm-apps $op APP...   (dm-apps lists them)" >&2; exit 1; }
for key in "$@"; do
  jq -e --arg k "$key" 'any(.tools[]; .app and .key == $k)' "$catalog" >/dev/null ||
    { echo "dm-apps: no app '$key' (dm-apps lists them)" >&2; exit 1; }
done

# Only the apps that change
todo=()
for key in "$@"; do
  installed=$(jq --arg k "$key" 'index($k) != null' <<<"$have")
  [[ ($op == add && $installed == false) || ($op == remove && $installed == true) ]] && todo+=("$key")
done
if ((${#todo[@]} == 0)); then
  echo "Nothing to change: $* $([[ $op == add ]] && echo "already installed" || echo "not installed")."
  exit 0
fi

new=$(mktemp --suffix=.json)
trap 'rm -f "$new"' EXIT
jq --argjson have "$have" --arg op "$op" --args '
  ($ARGS.positional) as $keys
  | .tools = (if $op == "add" then $have + $keys else [$have[] | select(IN($keys[]) | not)] end)
  | del(.apps.dev, .apps.cloud, .apps.gaming)' "${todo[@]}" <"$settings" >"$new"

chmod 644 "$new"
echo "$([[ $op == add ]] && echo Installing || echo Removing) ${todo[*]}: rebuilding (log: $log)"
sudo -v || exit 1
# Show the rebuild's progress while it runs
tail -n0 -F "$log" 2>/dev/null | grep --line-buffered -E "copying path|building '|activating" &
tailer=$!
trap 'kill $tailer 2>/dev/null; rm -f "$new"' EXIT
if sudo /run/current-system/sw/bin/dm-apply "$new"; then
  echo "Done."
else
  exit 1
fi
