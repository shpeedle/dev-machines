# The desktop's system side: login screen, everyday services and apps,
# Flatpak, clipboard tools and the wallpaper. niri and Dux Shell themselves:
# niri.nix.
{ config, lib, pkgs, ... }:
lib.mkIf config.devMachines.desktops.niri {
  # Dux Shell's login screen (on greetd), with the user's Dux theme and
  # wallpaper copied in at boot
  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
    configHome = config.users.users.${config.devMachines.user.name}.home;
  };
  # Unlock the keyring (saved passwords for browsers, VS Code, ...) with
  # the login password
  security.pam.services.greetd.enableGnomeKeyring = true;

  # What GNOME used to switch on: Bluetooth, battery (Dux Shell's bar), and
  # Trash, phones and network folders in Files (gvfs)
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.gvfs.enable = true;

  # Printing: CUPS, with network printers found on their own (Avahi) and
  # driverless printing (IPP Everywhere, AirPrint), which covers most printers
  # from the last decade. "Print Settings" adds USB and older printers.
  services.printing.enable = true;
  services.avahi = { enable = true; nssmdns4 = true; openFirewall = true; };
  services.system-config-printer.enable = true;

  # No text-to-speech service or Orca screen reader. NixOS turns both on for
  # any desktop, and their mbrola voices were 553 MiB of a ~2.6 GB install
  # download. Turn both back on for a machine that needs a screen reader.
  services.speechd.enable = false;
  services.orca.enable = false;

  # Apps come from nixpkgs; Flatpak stays available for anything nixpkgs
  # lacks: GNOME Software, or `flatpak install flathub <id>`.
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
    # Everyday apps (GNOME's, without GNOME)
    nautilus # Files
    gnome-text-editor
    loupe # images
    papers # PDFs
    gnome-calculator
    gnome-software # Flathub apps, and firmware updates
    system-config-printer # Print Settings

    wl-clipboard xclip
    # The wallpaper: NixOS dark gray (nix/pkgs/wallpaper.nix)
    (callPackage ../pkgs/wallpaper.nix { })
  ];
  fonts.packages = [ pkgs.adwaita-fonts ]; # GTK apps' default font

  # Pick up share/backgrounds from the packages above
  environment.pathsToLink = [ "/share/backgrounds" ];
}
