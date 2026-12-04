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
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings [ "@accent@" ] [ accentColor ] (builtins.readFile ./niri.kdl);
}
