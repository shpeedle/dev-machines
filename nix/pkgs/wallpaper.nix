# Desktop wallpaper for GNOME and niri: the mountain photo used on Ubuntu,
# by Kalen Emsley on Unsplash (https://unsplash.com/photos/Bkci_8qcdvQ,
# Unsplash License). Downloaded at build time rather than kept in the repo.
# Installed at /run/current-system/sw/share/backgrounds/dev-machines/wallpaper.jpg.
#
# If the download ever stops matching the hash (Unsplash re-encodes it),
# download it again from the page above and update `hash`.
{ fetchurl, runCommand }:

let
  photo = fetchurl {
    name = "kalen-emsley-Bkci_8qcdvQ-unsplash.jpg";
    url = "https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?ixlib=rb-4.1.0&q=85&fm=jpg&crop=entropy&cs=srgb&dl=kalen-emsley-Bkci_8qcdvQ-unsplash.jpg";
    hash = "sha256-a5foZ4e+NOFZDGzJHsrBUnHQ8NF5ggZ3LL+8kLXmNlY=";
  };
in
runCommand "dev-machines-wallpaper" { } ''
  install -Dm644 ${photo} $out/share/backgrounds/dev-machines/wallpaper.jpg
''
