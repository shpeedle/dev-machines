# For machines set up by the installer (devMachines.settingsApp):
#   Dev Machines   tools and theme as checkboxes
#   Get Apps       desktop apps as checkboxes (Super+Shift+A; opens by itself
#                  at the first login); dm-apps does the same in a terminal
# All of them edit /etc/nixos/settings.json and rebuild through dm-apply.
# Scripts: nix/pkgs/settings-app, nix/pkgs/get-apps.
{ config, lib, pkgs, ... }:
let
  dm-apply = pkgs.writeShellApplication {
    name = "dm-apply";
    runtimeInputs = with pkgs; [ jq git util-linux ];
    text = builtins.readFile ../pkgs/settings-app/dm-apply.sh;
  };
  settings-app = pkgs.writeShellApplication {
    name = "dev-machines-settings";
    runtimeInputs = with pkgs; [ zenity jq coreutils ];
    excludeShellChecks = [ "SC2016" ]; # jq programs are single-quoted on purpose
    text = builtins.replaceStrings [ "@tools@" ] [ "${./tools.json}" ]
      (builtins.readFile ../pkgs/settings-app/dev-machines-settings.sh);
  };
  dm-apps = pkgs.writeShellApplication {
    name = "dm-apps";
    runtimeInputs = with pkgs; [ jq coreutils gnugrep ];
    text = builtins.replaceStrings [ "@tools@" ] [ "${./tools.json}" ]
      (builtins.readFile ../pkgs/settings-app/dm-apps.sh);
  };
  get-apps = pkgs.callPackage ../pkgs/get-apps { };
  # A plain-language password prompt for dm-apply (instead of pkexec's
  # "Authentication is needed to run /run/current-system/sw/bin/dm-apply
  # /tmp/..."), remembered for a few minutes so several changes from one
  # open Get Apps window ask once. pkexec matches the resolved path (the
  # store path), not the /run/current-system link.
  dm-apply-policy = pkgs.writeTextDir "share/polkit-1/actions/io.github.shpeedle.dm-apply.policy" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
      "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
      <action id="io.github.shpeedle.dm-apply">
        <description>Change this computer's apps and settings</description>
        <message>Enter your password to install or remove apps, or change this computer's settings</message>
        <icon_name>system-software-install</icon_name>
        <defaults>
          <allow_any>auth_admin</allow_any>
          <allow_inactive>auth_admin</allow_inactive>
          <allow_active>auth_admin_keep</allow_active>
        </defaults>
        <annotate key="org.freedesktop.policykit.exec.path">${dm-apply}/bin/dm-apply</annotate>
      </action>
    </policyconfig>
  '';
  desktop-entry = pkgs.makeDesktopItem {
    name = "dev-machines-settings";
    desktopName = "Dev Machines";
    comment = "Tools and theme";
    exec = "dev-machines-settings";
    icon = "nix-snowflake";
    categories = [ "Settings" "System" ];
  };
in
lib.mkIf (config.devMachines.settingsApp && config.devMachines.desktops.niri) {
  environment.systemPackages = [ dm-apply dm-apply-policy dm-apps get-apps settings-app desktop-entry ];

  # The apps ask for the password through pkexec (/run/wrappers/bin/pkexec),
  # which NixOS 26.11 no longer installs unless asked
  security.polkit.enablePkexecWrapper = true;

  # Get Apps opens once by itself, at a user's first login;
  # it leaves the marker when it opens.
  systemd.user.services.dev-machines-get-apps = {
    description = "Get Apps at the first login";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "!%h/.local/state/dev-machines/apps-welcomed";
    serviceConfig = {
      Type = "exec";
      ExecStart = "${lib.getExe get-apps} --first-login";
    };
  };
}
