# GNOME desktop, extensions and apps.
# (Ubuntu equivalent: modules/desktop.sh, packages/apt-desktop.txt,
# packages/flatpak.txt, packages/gnome-extensions.txt)
#
# Extension settings (PaperWM half-width windows, Clipboard Indicator and
# Caffeine shortcuts, ...) are in nix/home/gnome.nix.
{ pkgs, ... }:
let
  paperwm = pkgs.callPackage ../pkgs/paperwm.nix { };
in
{
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Apps from nixpkgs instead of Flatpak. Flatpak stays available for anything
  # nixpkgs lacks: `flatpak install flathub <id>`.
  services.flatpak.enable = true;

  programs.firefox.enable = true;
  programs.steam.enable = true; # also sets up 32-bit graphics and controller udev rules
  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    # Browsers
    google-chrome chromium brave

    # Chat and mail
    slack discord thunderbird

    # Dev
    vscode dbeaver-bin podman-desktop

    # Desktop utilities
    gnome-tweaks gnome-extension-manager
    gradia # screenshots + annotation (Super+Shift+S in GNOME); replaces Flameshot, which fails on Wayland
    vlc obs-studio
    wl-clipboard xclip

    # Gaming: Lutris runs Battle.net/WoW (manages Wine for you)
    lutris

    # GNOME Shell extensions. Enabled and configured in nix/home/gnome.nix.
    paperwm
    gnomeExtensions.clipboard-indicator
    gnomeExtensions.vitals
    gnomeExtensions.caffeine
    gnomeExtensions.just-perfection
    gnomeExtensions.blur-my-shell
    gnomeExtensions.executor
    gnomeExtensions.appindicator # tray icons (Ubuntu ships its own copy)
    gnomeExtensions.dash-to-dock # stands in for the Ubuntu Dock
    # another-window-session-manager: no GNOME 51 version yet

    # Wallpaper for GNOME and niri (nix/home/gnome.nix, nix/modules/niri.nix),
    # at /run/current-system/sw/share/backgrounds/nixos/
    nixos-artwork.wallpapers.nineish-solarized-dark
  ];

  # Pick up share/backgrounds from the packages above
  environment.pathsToLink = [ "/share/backgrounds" ];
}
