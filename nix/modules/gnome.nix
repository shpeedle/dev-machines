# GNOME with PaperWM and the extensions from the Ubuntu setup.
# (Ubuntu equivalent: modules/desktop.sh, packages/gnome-extensions.txt)
#
# Extension and GNOME settings (PaperWM half-width windows, shortcuts,
# accent color, wallpaper) are in nix/home/gnome.nix.
{ config, lib, pkgs, ... }:
lib.mkIf config.devMachines.desktops.gnome {
  services.desktopManager.gnome.enable = true;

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
    gnomeExtensions.appindicator # tray icons (Ubuntu ships its own copy)
    gnomeExtensions.dash-to-dock # stands in for the Ubuntu Dock
    # another-window-session-manager: no GNOME 51 version yet
  ];
}
