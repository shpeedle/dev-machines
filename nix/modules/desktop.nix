# What both desktops share: the login screen, Flatpak, clipboard tools and
# the wallpaper. GNOME itself: gnome.nix; niri: niri.nix.
# (Ubuntu equivalent: modules/desktop.sh)
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines.desktops;
in
lib.mkIf (cfg.gnome || cfg.niri) {
  # GNOME's login screen also offers niri (gear icon) when both are on.
  services.displayManager.gdm.enable = true;
  # A new user's first login goes to GNOME (niri otherwise wins by default);
  # the login screen remembers whatever is picked after that.
  services.displayManager.defaultSession = if cfg.gnome then "gnome" else "niri";

  # Apps come from nixpkgs; Flatpak stays available for anything nixpkgs
  # lacks: `flatpak install flathub <id>`.
  services.flatpak.enable = true;

  environment.systemPackages = with pkgs; [
    wl-clipboard xclip
    # The mountain photo used as the wallpaper in GNOME and niri (nix/pkgs/wallpaper.nix)
    (callPackage ../pkgs/wallpaper.nix { })
  ];

  # Pick up share/backgrounds from the packages above
  environment.pathsToLink = [ "/share/backgrounds" ];
}
