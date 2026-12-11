# The desktop's system side: login screen, everyday services and apps,
# Flatpak, clipboard tools and the wallpaper. niri itself: niri.nix; the bar,
# launcher and lock screen: nix/home/desktop.nix.
{ config, lib, pkgs, ... }:
let
  greeter = config.devMachines.greeter;
in
lib.mkIf config.devMachines.desktops.niri {
  # Login screen: greetd with tuigreet, a plain text prompt that starts niri.
  # It remembers the last user (its cache folder below), shows the computer's
  # name (or devMachines.greeter.greeting), the time, and the battery on
  # laptops (devMachines.greeter.battery). Its "blue" is the accent
  # color: console.colors below sets the text screens' 16 colors.
  services.greetd = {
    enable = true;
    settings.default_session.command = lib.escapeShellArgs ([
      (lib.getExe pkgs.tuigreet)
      "--cmd" "niri-session"
      "--remember" "--asterisks"
      "--greeting" (if greeter.greeting != "" then greeter.greeting else config.devMachines.hostName)
      "--time" "--time-format" "%a %b %-d  %H:%M"
      "--theme" "border=blue;title=blue;greet=white;prompt=blue;input=white;text=white;time=gray;action=blue;button=blue;container=black"
    ] ++ lib.optional (if greeter.battery == null then config.devMachines.laptop else greeter.battery) "--battery");
  };
  console.colors = let accent = lib.removePrefix "#" (import ../home/accent-colors.nix).${config.devMachines.theme.accent}; in [
    "1e1e1e" "e01b24" "2ec27e" "f5c211" accent "c061cb" "33c7de" "c0bfbc"
    "5e5c64" "f66151" "57e389" "f8e45c" accent "dc8add" "93ddc2" "f6f5f4"
  ];
  systemd.tmpfiles.rules = [ "d /var/cache/tuigreet 0755 greeter greeter -" ];
  # Unlock the keyring (saved passwords for browsers, VS Code, ...) with
  # the login password
  security.pam.services.greetd.enableGnomeKeyring = true;

  # What GNOME used to switch on: Bluetooth, battery (the bar), and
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
  fonts.packages = [
    pkgs.adwaita-fonts # GTK apps' and the bar's font
    pkgs.nerd-fonts.symbols-only # the prompt's icons (dotfiles/starship-catppuccin.toml), by fallback
  ];

  # Pick up share/backgrounds from the packages above
  environment.pathsToLink = [ "/share/backgrounds" ];
}
