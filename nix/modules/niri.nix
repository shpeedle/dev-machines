# niri: a scrolling-tiling desktop, offered next to GNOME. Pick "Niri" or
# "GNOME" on the login screen (gear icon). Dux Shell (formerly
# DankMaterialShell) provides the top bar, launcher, notifications,
# clipboard history and lock screen. Keys: docs/hotkeys/niri.md.
{ config, lib, pkgs, ... }:
let
  theme = config.devMachines.theme;
  # devMachines.theme.accent (GNOME's accent names) -> Dux Shell's theme name
  duxTheme = { teal = "cyan"; yellow = "amber"; }.${theme.accent} or theme.accent;
  mode = if theme.dark then "dark" else "light";

  # Dux Shell opens terminal apps (btop, htop, ...) as `$TERMINAL -e cmd args`
  # and falls back to xterm when $TERMINAL is unset. Ptyxis takes `-x
  # "cmd args"` instead (one new window per call), so translate.
  ptyxis-term = pkgs.writeShellScriptBin "ptyxis-term" ''
    [ "$1" = "-e" ] && shift
    exec ${pkgs.ptyxis}/bin/ptyxis -x "$(printf '%q ' "$@")"
  '';

  # niri login: give Dux Shell the configured theme, the wallpaper GNOME
  # uses and the NixOS logo on its launcher button. Runs once per user and
  # theme (marker file), so a theme or wallpaper picked later in Dux Shell's
  # settings is kept until devMachines.theme changes.
  dms-defaults = pkgs.writeShellScriptBin "dms-defaults" ''
    marker="$HOME/.local/state/dev-machines/dms-defaults-${duxTheme}-${mode}-wp2"
    [ -e "$marker" ] && exit 0
    # Wait for Dux Shell to start answering
    for _ in $(seq 1 60); do
      dms ipc call settings set currentThemeName ${duxTheme} >/dev/null 2>&1 && break
      sleep 1
    done
    # The bar's launcher button: the NixOS logo (optional, so a renamed
    # setting can't stop the rest)
    dms ipc call settings set launcherLogoMode os >/dev/null 2>&1 || true
    dms ipc call theme ${mode} >/dev/null &&
    dms ipc call wallpaper set /run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png >/dev/null &&
      mkdir -p "$(dirname "$marker")" && touch "$marker"
  '';
in
lib.mkIf config.devMachines.desktops.niri {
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
