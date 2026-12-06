# Started by cage on the installer USB: keeps the installer on one screen,
# picks a display scale for its pixel density (HiDPI laptops get 1.5 or 2),
# then runs the installer. Packaged in nix/installer/iso.nix.
#
# One screen: cage stretches its one window across every screen, which
# splits the installer over two monitors. The others are turned off. The one
# kept: an external monitor over a laptop's built-in screen (its lid may be
# closed), then one on the graphics card the computer booted with, then the
# largest, then the first.
if out=$(wlr-randr --json 2>/dev/null); then
  # Screens on the boot graphics card: /sys/class/drm/card0-HDMI-A-1 is
  # HDMI-A-1 on card0, whose device has boot_vga=1
  boot=()
  for c in /sys/class/drm/card*-*; do
    [[ $c =~ /(card[0-9]+)-(.+)$ ]] || continue
    if [[ $(cat "/sys/class/drm/${BASH_REMATCH[1]}/device/boot_vga" 2>/dev/null) == 1 ]]; then
      boot+=("${BASH_REMATCH[2]}")
    fi
  done
  read -r name scale < <(jq -r --args '
    [.[] | select(.enabled)] as $all
    | ([$all[] | select(.name | test("^(eDP|LVDS|DSI)") | not)] | if length > 0 then . else $all end)
    | sort_by(
        (if .name | IN($ARGS.positional[]) then 0 else 1 end),
        -((.modes[] | select(.current)) as $m | $m.width * $m.height))
    | .[0] as $o
    | ($o.modes[] | select(.current)) as $m
    | ($o.physical_size.width // 0) as $mm
    | (if $mm > 0 then $m.width / ($mm / 25.4) else 96 end) as $dpi
    | "\($o.name) \(if $dpi >= 200 then 2 elif $dpi >= 135 then 1.5 elif $dpi >= 115 then 1.25 else 1 end)"
  ' "${boot[@]}" <<<"$out" 2>/dev/null || echo "")
  if [[ -n ${name-} ]]; then
    while read -r other; do
      wlr-randr --output "$other" --off || true
    done < <(jq -r --arg keep "$name" '.[] | select(.enabled and .name != $keep) | .name' <<<"$out")
    wlr-randr --output "$name" --pos 0,0 || true
    if [[ ${scale-1} != 1 ]]; then wlr-randr --output "$name" --scale "$scale" || true; fi
  fi
fi
exec dev-machines-installer
