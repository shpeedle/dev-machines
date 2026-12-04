# Desktop wallpaper for GNOME and niri: NixOS's "nineish dark gray" (the
# snowflake logo on dark gray, 4K) from nixos-artwork. Installed at
# /run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png.
# Any image there works; other NixOS ones: nixos-artwork.wallpapers.*.
{ nixos-artwork, runCommand }:

runCommand "dev-machines-wallpaper" { } ''
  install -Dm644 ${nixos-artwork.wallpapers.nineish-dark-gray}/share/backgrounds/nixos/nix-wallpaper-nineish-dark-gray.png \
    $out/share/backgrounds/dev-machines/wallpaper.png
''
