# Started by cage on the installer USB: picks a display scale for the
# screen's pixel density (HiDPI laptops get 1.5 or 2), then runs the
# installer. Packaged in nix/installer/iso.nix.
if out=$(wlr-randr --json 2>/dev/null); then
  read -r name scale < <(jq -r '
    [.[] | select(.enabled)][0] as $o
    | ($o.modes[] | select(.current)) as $m
    | ($o.physical_size.width // 0) as $mm
    | (if $mm > 0 then $m.width / ($mm / 25.4) else 96 end) as $dpi
    | "\($o.name) \(if $dpi >= 200 then 2 elif $dpi >= 135 then 1.5 elif $dpi >= 115 then 1.25 else 1 end)"
  ' <<<"$out" 2>/dev/null || echo "")
  if [[ -n ${name-} && ${scale-1} != 1 ]]; then wlr-randr --output "$name" --scale "$scale" || true; fi
fi
exec dev-machines-installer
