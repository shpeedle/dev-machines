# GNOME with PaperWM and extensions.
#
# Extension and GNOME settings (PaperWM half-width windows, shortcuts,
# accent color, wallpaper) are in nix/home/gnome.nix.
{ config, lib, pkgs, ... }:
let
  theme = config.devMachines.theme;
  wallpaper = "file:///run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png";
in
lib.mkIf config.devMachines.desktops.gnome {
  services.desktopManager.gnome.enable = true;

  # The wallpaper and style as GNOME's defaults too, so a new user's first
  # login starts with them instead of GNOME's own, which showed until
  # home-manager's settings (nix/home/gnome.nix) landed a moment later.
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.desktop.background]
    picture-uri='${wallpaper}'
    picture-uri-dark='${wallpaper}'
    picture-options='zoom'

    [org.gnome.desktop.screensaver]
    picture-uri='${wallpaper}'

    [org.gnome.desktop.interface]
    color-scheme='${if theme.dark then "prefer-dark" else "default"}'
    accent-color='${theme.accent}'

    # No "Welcome to NixOS / Take Tour" dialog at the first login: it covered
    # Get Apps, which is the welcome on these machines
    [org.gnome.shell]
    welcome-dialog-last-shown-version='999'
  '';

  environment.systemPackages = with pkgs; [
    gnome-tweaks gnome-extension-manager
    gradia # screenshots + annotation (Super+Shift+S); replaces Flameshot, which fails on Wayland

    # GNOME Shell extensions. Enabled and configured in nix/home/gnome.nix.
    (callPackage ../pkgs/paperwm.nix { }) # nixpkgs' copy doesn't support GNOME 51 yet
    gnomeExtensions.clipboard-indicator
    gnomeExtensions.vitals
    gnomeExtensions.caffeine
    gnomeExtensions.just-perfection
    gnomeExtensions.blur-my-shell
    gnomeExtensions.executor
    gnomeExtensions.appindicator # tray icons
    gnomeExtensions.dash-to-dock # dock on the left edge
    # another-window-session-manager: no GNOME 51 version yet
  ];
}
