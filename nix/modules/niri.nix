# niri: a scrolling-tiling desktop, offered next to GNOME. Pick "Niri" or
# "GNOME" on the login screen (gear icon). Dux Shell (formerly
# DankMaterialShell) provides the top bar, launcher, notifications,
# clipboard history and lock screen. Keys: docs/hotkeys/niri.md.
{ pkgs, ... }:
{
  programs.niri.enable = true;

  programs.dux-shell = {
    enable = true;
    # Start the shell with niri only. Its default (graphical-session.target)
    # would also start it inside GNOME, on top of GNOME's own top bar.
    systemd.target = "niri.service";
  };

  environment.systemPackages = with pkgs; [
    xwayland-satellite # X11 apps (Steam, some games) in niri; niri starts it
    ptyxis # the terminal Super+Enter opens (GNOME's, so the same in both)
  ];
}
