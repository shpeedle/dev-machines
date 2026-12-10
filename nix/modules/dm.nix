# dm, for machines set up by the installer (devMachines.settingsApp): one
# terminal app for this computer's apps, tools, settings and updates.
#   dm             the dashboard (also "Dev Machines" and "Get Apps" in the
#                  launcher, Super+Shift+A; Get Apps opens at the first login)
#   dm COMMAND     the command line, for people, scripts and AI agents
# Every change edits /etc/nixos/settings.json and rebuilds through dm-apply;
# updates go through dm-update. AI agents learn dm from AGENTS.md (in
# /etc/nixos) and a Claude Code skill (nix/home/agents.nix).
# Code: nix/pkgs/dm.
{ config, lib, pkgs, ... }:
let
  dm-apply = pkgs.writeShellApplication {
    name = "dm-apply";
    runtimeInputs = with pkgs; [ jq git util-linux ];
    text = builtins.readFile ../pkgs/dm/dm-apply.sh;
  };
  dm-update = pkgs.writeShellApplication {
    name = "dm-update";
    runtimeInputs = with pkgs; [ git util-linux diffutils ];
    text = builtins.readFile ../pkgs/dm/dm-update.sh;
  };
  dm = pkgs.writers.writePython3Bin "dm" { doCheck = false; }
    (builtins.replaceStrings [ "@tools@" "@accents@" "@git@" "@lspci@" ] [
      "${./tools.json}"
      (builtins.toJSON (import ../home/accent-colors.nix))
      "${pkgs.git}/bin/git"
      "${pkgs.pciutils}/bin/lspci"
    ] (builtins.readFile ../pkgs/dm/dm.py));

  # Plain-language password prompts for dm-apply and dm-update (instead of
  # pkexec's "Authentication is needed to run /run/current-system/sw/bin/...
  # /tmp/..."), remembered for a few minutes so several changes in a row ask
  # once. pkexec matches the resolved path (the store path).
  action = id: exe: message: ''
    <action id="io.github.shpeedle.${id}">
      <description>${message}</description>
      <message>Enter your password to ${message}</message>
      <icon_name>system-software-install</icon_name>
      <defaults>
        <allow_any>auth_admin</allow_any>
        <allow_inactive>auth_admin</allow_inactive>
        <allow_active>auth_admin_keep</allow_active>
      </defaults>
      <annotate key="org.freedesktop.policykit.exec.path">${exe}</annotate>
    </action>
  '';
  policy = pkgs.writeTextDir "share/polkit-1/actions/io.github.shpeedle.dm.policy" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
      "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
    ${action "dm-apply" "${dm-apply}/bin/dm-apply" "change this computer's apps and settings"}
    ${action "dm-update" "${dm-update}/bin/dm-update" "update this computer to the newest dev-machines release"}
    </policyconfig>
  '';

  # Launcher entries; both open dm in a terminal
  entry = name: desktopName: comment: exec: keywords: pkgs.makeDesktopItem {
    inherit name desktopName comment exec keywords;
    terminal = true;
    icon = "nix-snowflake";
    categories = [ "Settings" "System" ];
  };
in
lib.mkIf (config.devMachines.settingsApp && config.devMachines.desktops.niri) {
  environment.systemPackages = [
    dm dm-apply dm-update policy
    (entry "dev-machines" "Dev Machines" "Apps, tools, settings and updates" "dm"
      [ "settings" "theme" "update" "dm" ])
    (entry "dev-machines-apps" "Get Apps" "Install apps like Chrome, VS Code, Slack and Steam"
      "dm --section apps" [ "apps" "install" "software" "programs" ])
  ];

  # dm asks for the password through pkexec (/run/wrappers/bin/pkexec),
  # which NixOS 26.11 no longer installs unless asked
  security.polkit.enablePkexecWrapper = true;

  # For AI agents started in /etc/nixos (Codex and others read AGENTS.md;
  # Claude Code reads CLAUDE.md, which points to it)
  environment.etc."nixos/AGENTS.md".source = ../pkgs/dm/AGENTS.md;
  environment.etc."nixos/CLAUDE.md".text = "@AGENTS.md\n";

  # Get Apps opens once by itself, at a user's first login
  systemd.user.services.dev-machines-get-apps = {
    description = "Get Apps at the first login";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionPathExists = "!%h/.local/state/dev-machines/apps-welcomed";
    serviceConfig = {
      Type = "exec";
      ExecStartPre = "${pkgs.coreutils}/bin/install -D /dev/null %h/.local/state/dev-machines/apps-welcomed";
      ExecStart = "${pkgs.ptyxis}/bin/ptyxis --new-window -x '${lib.getExe dm} --section apps'";
    };
  };
}
