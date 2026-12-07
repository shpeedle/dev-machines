# niri: the desktop, a scrolling-tiling compositor. The top bar, launcher,
# notifications, clipboard history and lock screen come from Dux Shell
# (formerly DankMaterialShell) or the simple shell (devMachines.desktopShell;
# its config is nix/home/simple-shell.nix). Keys: docs/hotkeys/niri.md.
{ config, lib, pkgs, ... }:
let
  # Dux Shell opens terminal apps (btop, htop, ...) as `$TERMINAL -e cmd args`
  # and falls back to xterm when $TERMINAL is unset. Ptyxis takes `-x
  # "cmd args"` instead (one new window per call), so translate.
  ptyxis-term = pkgs.writeShellScriptBin "ptyxis-term" ''
    [ "$1" = "-e" ] && shift
    exec ${pkgs.ptyxis}/bin/ptyxis -x "$(printf '%q ' "$@")"
  '';
  shell = config.devMachines.desktopShell;
in
lib.mkIf config.devMachines.desktops.niri (lib.mkMerge [{
  programs.niri.enable = true;
  environment.sessionVariables.TERMINAL = "ptyxis-term";

  environment.systemPackages = with pkgs; [
    xwayland-satellite # X11 apps (Steam, some games) in niri; niri starts it
    ptyxis # the terminal Super+Enter opens
    ptyxis-term
    satty # screenshot annotation (Super+Shift+S)
    adwaita-icon-theme # icons in the shell and GTK apps
  ];
}

(lib.mkIf (shell == "dux") {
  environment.sessionVariables = {
    # Super+Shift+S: Dux Shell takes a niri screenshot and opens it in Satty
    # to annotate (arrows, boxes, text, blur), like Flameshot did.
    DMS_SCREENSHOT_EDITOR = "satty";
    # App icons in Dux Shell's launcher, dock and tray (Quickshell has no
    # icon theme of its own, and showed letters without GNOME)
    QS_ICON_THEME = "Adwaita";
  };

  programs.dux-shell = {
    enable = true;
    # Start the shell with niri's session
    systemd.target = "niri.service";
  };
})

(lib.mkIf (shell == "simple") {
  # swaylock checks the password through PAM
  security.pam.services.swaylock = { };
  environment.systemPackages = with pkgs; [
    grim slurp # Super+Shift+S: pick an area for Satty
    wireplumber playerctl # volume and media keys
    pavucontrol networkmanagerapplet # the bar's volume and network clicks
  ];
  fonts.packages = [ pkgs.adwaita-fonts ];
})])
