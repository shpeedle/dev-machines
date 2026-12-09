# niri's config (nix/home/niri.kdl), with the window border in the accent color.
{ lib, osConfig, ... }:
let
  theme = osConfig.devMachines.theme;
  accentColor = (import ./accent-colors.nix).${theme.accent};
in
lib.mkIf osConfig.devMachines.desktops.niri {
  # Dark style and accent color for GTK apps (Files, Text Editor, ...), which
  # read GNOME's settings through the desktop portal.
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = if theme.dark then "prefer-dark" else "default";
    accent-color = theme.accent;
  };

  xdg.configFile = {
    "niri/config.kdl".text =
      builtins.replaceStrings [ "@accent@" "@getApps@" ] [
        accentColor
        # Super+Shift+A: Get Apps (dm's apps), on installer machines (nix/modules/dm.nix)
        (if osConfig.devMachines.settingsApp
         then ''Mod+Shift+A hotkey-overlay-title="Get Apps" { spawn "ptyxis" "--new-window" "-x" "dm --section apps"; }''
         else "")
      ] (builtins.readFile ./niri.kdl);
  };
}
