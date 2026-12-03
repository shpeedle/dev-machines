# niri: a scrolling-tiling desktop, offered next to GNOME. Pick "Niri" or
# "GNOME" on the login screen (gear icon). Dux Shell (formerly
# DankMaterialShell) provides the top bar, launcher, notifications,
# clipboard history and lock screen. Keys: docs/hotkeys/niri.md.
{ pkgs, ... }:
let
  # Dux Shell opens terminal apps (btop, htop, ...) as `$TERMINAL -e cmd args`
  # and falls back to xterm when $TERMINAL is unset. Ptyxis takes `-x
  # "cmd args"` instead (one new window per call), so translate.
  ptyxis-term = pkgs.writeShellScriptBin "ptyxis-term" ''
    [ "$1" = "-e" ] && shift
    exec ${pkgs.ptyxis}/bin/ptyxis -x "$(printf '%q ' "$@")"
  '';

  # First niri login: give Dux Shell the cyan theme and the NixOS wallpaper
  # GNOME uses (nix/home/gnome.nix). Runs once per user (marker file), so a
  # theme or wallpaper picked later in Dux Shell's settings is kept. Bump the
  # marker's number to apply new defaults again.
  dms-defaults = pkgs.writeShellScriptBin "dms-defaults" ''
    marker="$HOME/.local/state/dev-machines/dms-defaults-1"
    [ -e "$marker" ] && exit 0
    # Wait for Dux Shell to start answering
    for _ in $(seq 1 60); do
      dms ipc call settings set currentThemeName cyan >/dev/null 2>&1 && break
      sleep 1
    done
    dms ipc call wallpaper set /run/current-system/sw/share/backgrounds/nixos/nix-wallpaper-nineish-solarized-dark.png >/dev/null &&
      mkdir -p "$(dirname "$marker")" && touch "$marker"
  '';
in
{
  programs.niri.enable = true;
  environment.sessionVariables = {
    TERMINAL = "ptyxis-term";
    # Super+Shift+S: Dux Shell takes a niri screenshot and opens it in Satty
    # to annotate (arrows, boxes, text, blur), like Flameshot did.
    DMS_SCREENSHOT_EDITOR = "satty";
  };

  programs.dux-shell = {
    enable = true;
    # Start the shell with niri only. Its default (graphical-session.target)
    # would also start it inside GNOME, on top of GNOME's own top bar.
    systemd.target = "niri.service";
  };

  environment.systemPackages = with pkgs; [
    xwayland-satellite # X11 apps (Steam, some games) in niri; niri starts it
    ptyxis # the terminal Super+Enter opens (GNOME's, so the same in both)
    ptyxis-term
    satty # screenshot annotation (Super+Shift+S)
    dms-defaults # run by niri at startup (nix/home/niri.kdl)
  ];
}
