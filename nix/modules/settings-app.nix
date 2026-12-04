# The Dev Machines app (devMachines.settingsApp): desktops, tools and
# theme as checkboxes, for machines set up by the installer. Scripts:
# nix/pkgs/settings-app.
{ config, lib, pkgs, ... }:
let
  dm-apply = pkgs.writeShellApplication {
    name = "dm-apply";
    runtimeInputs = with pkgs; [ jq git util-linux ];
    text = builtins.readFile ../pkgs/settings-app/dm-apply.sh;
  };
  settings-app = pkgs.writeShellApplication {
    name = "dev-machines-settings";
    runtimeInputs = with pkgs; [ zenity jq ];
    excludeShellChecks = [ "SC2016" ]; # jq programs are single-quoted on purpose
    text = builtins.replaceStrings [ "@tools@" ] [ "${./tools.json}" ]
      (builtins.readFile ../pkgs/settings-app/dev-machines-settings.sh);
  };
  desktop-entry = pkgs.makeDesktopItem {
    name = "dev-machines-settings";
    desktopName = "Dev Machines";
    comment = "Desktops, tools and theme";
    exec = "dev-machines-settings";
    icon = "preferences-system";
    categories = [ "Settings" "System" ];
  };
  desktops = config.devMachines.desktops;
in
lib.mkIf (config.devMachines.settingsApp && (desktops.gnome || desktops.niri)) {
  environment.systemPackages = [ dm-apply settings-app desktop-entry ];
}
