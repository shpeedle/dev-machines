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

  # Super on its own opens the launcher, like GNOME. niri can't bind a lone
  # modifier, so keyd turns a quick tap of the left Super key into
  # Super+Space (the launcher's key); held with another key, or for more than
  # 200 ms, it stays Super.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main.leftmeta = "overload(meta, M-space)";
        global.overload_tap_timeout = 200;
      };
    };
  };

  # swaylock checks the password through PAM
  security.pam.services.swaylock = { };

  environment.systemPackages = with pkgs; [
    xwayland-satellite # X11 apps (Steam, some games) in niri; niri starts it
    ptyxis # the terminal Super+Enter opens
    ptyxis-term
    satty grim slurp # Super+Shift+S: pick an area and annotate it
    wireplumber playerctl # volume and media keys
    wiremix bluetui calcurse # the bar's clicks (dm-popup); also btop, and nmtui for Wi-Fi
    adwaita-icon-theme # icons in the launcher, tray and GTK apps
  ];
}
