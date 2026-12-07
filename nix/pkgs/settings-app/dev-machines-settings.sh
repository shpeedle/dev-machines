# The Dev Machines app: tools, theme and desktop shell as checkboxes. Saves
# them to /etc/nixos/settings.json and rebuilds (dm-apply, via pkexec).
# Desktop apps (tools.json entries with app: true) are Get Apps' job; they're
# left as they are here.

settings=/etc/nixos/settings.json
catalog=@tools@ # the tool catalog (nix/modules/tools.json)
title="Dev Machines"

if [[ ! -r $settings ]]; then
  zenity --info --title "$title" --no-markup --text \
    "This computer is set up from a repo rather than /etc/nixos/settings.json. Change its devMachines settings there."
  exit 0
fi

# Tools this computer has: the tools list, plus the sets older settings'
# apps.dev/cloud/gaming switches stand for
have=$(jq -c --slurpfile c "$catalog" \
  '.apps as $apps | (.tools // []) + [$c[0].legacy | to_entries[] | select($apps[.key] == true) | .value[]]' \
  "$settings")
rows=()
while IFS=$'\t' read -r key label; do
  rows+=("$(jq -e --arg k "$key" 'index($k) != null' <<<"$have" >/dev/null && echo TRUE || echo FALSE)" "$key" "$label")
done < <(jq -r --argjson have "$have" \
  '.tools[] | select(.app != true) | select(.hidden != true or (.key | IN($have[]))) | [.key, "\(.group): \(.name) (\(.description))"] | @tsv' "$catalog")

picked=$(zenity --list --checklist --title "$title" --width 640 --height 620 \
  --text "What this computer has. Only new picks download. Languages and runtimes go in each project (dm-devshell python). Apps: Get Apps (Super+Shift+A)." \
  --column "" --column key --column "" --hide-column 2 --print-column 2 --separator " " \
  "${rows[@]}") || exit 0
has() { [[ " $picked " == *" $1 "* ]] && echo true || echo false; }


accent_now=$(jq -r '.theme.accent // "blue"' "$settings")
rows=()
for a in blue teal green yellow orange red pink purple; do
  rows+=("$([[ $a == "$accent_now" ]] && echo TRUE || echo FALSE)" "$a")
done
accent=$(zenity --list --radiolist --title "$title" --width 300 --height 400 --text "Accent color" \
  --column "" --column Color "${rows[@]}") || exit 0

dark=$(jq -r '.theme.dark != false' "$settings")
style=$(zenity --list --radiolist --title "$title" --width 300 --height 220 --text "Style" --column "" --column Style \
  "$([[ $dark == true ]] && echo TRUE || echo FALSE)" Dark \
  "$([[ $dark == true ]] && echo FALSE || echo TRUE)" Light) || exit 0

dux=$(jq -r '(.desktopShell // "dux") == "dux"' "$settings")
shell=$(zenity --list --radiolist --title "$title" --width 520 --height 240 --text "Desktop shell (bar, launcher, notifications, lock screen)" \
  --column "" --column key --column Shell --hide-column 2 --print-column 2 \
  "$([[ $dux == true ]] && echo TRUE || echo FALSE)" dux "Dux Shell: one polished app" \
  "$([[ $dux == true ]] && echo FALSE || echo TRUE)" simple "Simple: waybar with a news and stocks ticker, fuzzel, mako") || exit 0

new=$(mktemp --suffix=.json)
err=$(mktemp)
trap 'rm -f "$new" "$err"' EXIT
# Saves the tools one by one (and drops the older group switches); apps stay
jq --argjson tools "$(jq -c --arg picked "$picked" --argjson have "$have" '($picked | split(" ")) as $p
    | [.tools[] | select((.app != true and (.key | IN($p[]))) or (.app == true and (.key | IN($have[])))) | .key]' "$catalog")" \
  --arg accent "$accent" --arg shell "$shell" --argjson dark "$([[ $style == Dark ]] && echo true || echo false)" \
  'del(.desktops.gnome)
   | .tools = $tools | del(.apps.dev, .apps.cloud, .apps.gaming)
   | .theme.accent = $accent | .theme.dark = $dark
   | .desktopShell = $shell' "$settings" >"$new"

if jq -e --slurpfile old "$settings" '. == $old[0]' "$new" >/dev/null; then
  zenity --info --title "$title" --text "Nothing changed."
  exit 0
fi

# The password prompt comes first, on its own: the progress window opens only
# once dm-apply runs (its first log line), or it would cover the prompt.
log=/var/log/dm-apply.log
size() { stat -c %s "$log" 2>/dev/null || echo 0; }
start=$(size)
pkexec /run/current-system/sw/bin/dm-apply "$new" 2>"$err" &
pid=$!
while kill -0 "$pid" 2>/dev/null && (($(size) <= start)); do sleep 0.3; done
if kill -0 "$pid" 2>/dev/null; then
  # Pulsates until dm-apply exits and the pipe closes
  while kill -0 "$pid" 2>/dev/null; do sleep 1; done |
    zenity --progress --pulsate --no-cancel --auto-close --title "$title" --width 420 \
      --text "Applying the changes. This can take several minutes when new tools download."
fi
status=0
wait "$pid" || status=$?
if ((status == 126 || status == 127)); then
  exit 0 # the password prompt was dismissed: nothing changed
fi
if ((status == 0)); then
  zenity --info --title "$title" --text "Done. Desktop and theme changes show fully after logging out and back in."
else
  zenity --error --title "$title" --no-markup --width 600 \
    --text "Nothing changed: $(tail -c 1200 "$err")"
  exit 1
fi
