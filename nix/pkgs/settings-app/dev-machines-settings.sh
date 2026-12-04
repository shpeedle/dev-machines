# The Dev Machines app: desktops, tool groups and theme as checkboxes. Saves
# them to /etc/nixos/settings.json and rebuilds (dm-apply, via pkexec).
# Everyday GUI apps come from GNOME Software (Flathub) instead.

settings=/etc/nixos/settings.json
title="Dev Machines"

if [[ ! -r $settings ]]; then
  zenity --info --title "$title" --no-markup --text \
    "This computer is set up from a repo rather than /etc/nixos/settings.json. Change its devMachines settings there."
  exit 0
fi

is() { [[ $(jq -r "$1" "$settings") == true ]] && echo TRUE || echo FALSE; }

picked=$(zenity --list --checklist --title "$title" --width 600 --height 380 \
  --text "What this computer has. For other apps (Slack, Spotify, VS Code, ...) use GNOME Software." \
  --column "" --column key --column "" --hide-column 2 --print-column 2 --separator " " \
  "$(is '.desktops.gnome != false')" gnome "GNOME desktop with PaperWM" \
  "$(is '.desktops.niri != false')" niri "niri desktop with Dux Shell" \
  "$(is '.apps.dev != false')" dev "Development tools (command line): languages, Podman, QEMU, Claude Code" \
  "$(is '.apps.cloud == true')" cloud "Cloud tools: AWS CLI, OpenTofu, kubectl, gh, glab" \
  "$(is '.apps.gaming == true')" gaming "Gaming: Steam, Lutris, GameMode") || exit 0
has() { [[ " $picked " == *" $1 "* ]] && echo true || echo false; }

if [[ $(has gnome) == false && $(has niri) == false ]]; then
  zenity --error --title "$title" --text "Keep at least one desktop."
  exit 1
fi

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

new=$(mktemp --suffix=.json)
err=$(mktemp)
trap 'rm -f "$new" "$err"' EXIT
jq --argjson gnome "$(has gnome)" --argjson niri "$(has niri)" \
  --argjson dev "$(has dev)" --argjson cloud "$(has cloud)" --argjson gaming "$(has gaming)" \
  --arg accent "$accent" --argjson dark "$([[ $style == Dark ]] && echo true || echo false)" \
  '.desktops.gnome = $gnome | .desktops.niri = $niri
   | .apps.dev = $dev | .apps.cloud = $cloud | .apps.gaming = $gaming
   | .theme.accent = $accent | .theme.dark = $dark' "$settings" >"$new"

if jq -e --slurpfile old "$settings" '. == $old[0]' "$new" >/dev/null; then
  zenity --info --title "$title" --text "Nothing changed."
  exit 0
fi

if pkexec /run/current-system/sw/bin/dm-apply "$new" 2>"$err" |
  zenity --progress --pulsate --no-cancel --auto-close --title "$title" --width 420 \
    --text "Applying the changes. This can take several minutes when new tools download."; then
  zenity --info --title "$title" --text "Done. Desktop and theme changes show fully after logging out and back in."
else
  zenity --error --title "$title" --no-markup --width 600 \
    --text "Nothing changed: $(tail -c 1200 "$err")"
  exit 1
fi
