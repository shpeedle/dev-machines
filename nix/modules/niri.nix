# niri: the desktop, a scrolling-tiling compositor. The top bar, launcher,
# notifications, clipboard history and lock screen are small tools set up
# per user in nix/home/desktop.nix. Keys: docs/hotkeys/niri.md.
{ config, lib, pkgs, ... }:
let
  # Apps that open a terminal command (fuzzel for btop, htop, ...) run
  # `$TERMINAL -e cmd args`. Ptyxis takes `-x "cmd args"` instead (one new
  # window per call), so translate.
  ptyxis-term = pkgs.writeShellScriptBin "ptyxis-term" ''
    [ "$1" = "-e" ] && shift
    exec ${pkgs.ptyxis}/bin/ptyxis -x "$(printf '%q ' "$@")"
  '';
in
lib.mkIf config.devMachines.desktops.niri {
  programs.niri.enable = true;
  environment.sessionVariables.TERMINAL = "ptyxis-term";

  # swaylock checks the password through PAM
  security.pam.services.swaylock = { };

  environment.systemPackages = with pkgs; [
    xwayland-satellite # X11 apps (Steam, some games) in niri; niri starts it
    ptyxis # the terminal Super+Enter opens
    ptyxis-term
    satty grim slurp # Super+Shift+S: pick an area and annotate it
    wireplumber playerctl # volume and media keys
    pavucontrol networkmanagerapplet # the bar's volume and network clicks
    adwaita-icon-theme # icons in the launcher, tray and GTK apps
  ];
}
