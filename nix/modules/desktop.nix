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

  # Flathub in GNOME Software, so most apps are a click away, plus the apps
  # in devMachines.flatpaks (the installer's "Get apps" picks), installed in
  # the background when missing. Retries every few minutes until online.
  systemd.services.dev-machines-flathub = {
    description = "Add Flathub and install devMachines.flatpaks";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    startLimitIntervalSec = 0;
    serviceConfig = { Type = "oneshot"; Restart = "on-failure"; RestartSec = "3min"; };
    script = ''
      flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    '' + lib.optionalString (config.devMachines.flatpaks != [ ]) ''
      missing=()
      for app in ${lib.escapeShellArgs config.devMachines.flatpaks}; do
        flatpak info --system "$app" >/dev/null 2>&1 || missing+=("$app")
      done
      if ((''${#missing[@]})); then
        flatpak install --system --noninteractive flathub "''${missing[@]}"
      fi
    '';
  };

  environment.systemPackages = with pkgs; [
    wl-clipboard xclip
    # The mountain photo used as the wallpaper in GNOME and niri (nix/pkgs/wallpaper.nix)
    (callPackage ../pkgs/wallpaper.nix { })
  ];

  # Pick up share/backgrounds from the packages above
  environment.pathsToLink = [ "/share/backgrounds" ];
}
