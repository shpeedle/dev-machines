# niri's config (nix/home/niri.kdl), with the window border in the accent color.
{ lib, osConfig, ... }:
let
  # Dux Shell's dark-theme primary colors, so the border matches its bar
  accentColor = {
    blue = "#42a5f5"; teal = "#00bcd4"; green = "#4caf50"; yellow = "#ffc107";
    orange = "#ff6d00"; red = "#f44336"; pink = "#e91e63"; purple = "#d0bcff";
  }.${osConfig.devMachines.theme.accent};
in
lib.mkIf osConfig.devMachines.desktops.niri {
  xdg.configFile = {
    "niri/config.kdl".text =
      builtins.replaceStrings [ "@accent@" ] [ accentColor ] (builtins.readFile ./niri.kdl);

    # Dux Shell's full-screen first-run wizard ("Welcome to Dux Modular
    # Shell") and its "what's new" popup after updates: skipped, since
    # dev-machines sets the shell up already. They show only while these
    # markers are missing. The popup's marker is per release line (2.1, ...).
    # force: replace the empty marker the shell made itself on machines
    # that already showed them.
    "dms/.firstlaunch" = { text = ""; force = true; };
    "dms/.changelog-${lib.versions.majorMinor osConfig.programs.dux-shell.package.version}" = {
      text = "";
      force = true;
    };
  };
}
