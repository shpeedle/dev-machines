# The dev-machines installer USB: NixOS's minimal installer that starts the
# graphical installer (nix/installer/gui) full screen, in the cage kiosk.
# Packages download during the install, so the image stays small.
#
# Fallbacks: the boot menu's "Text installer" entry starts the text wizard
# (dm-install) instead, and Ctrl+Alt+F2 gives a shell where `sudo dm-install`
# runs it, for screens the graphical one can't drive.
{ config, lib, pkgs, modulesPath, self, ... }:
let
  dm-install = pkgs.callPackage ./dm-install.nix { };
  installer = pkgs.callPackage ./gui { inherit dm-install; };
  session = pkgs.writeShellApplication {
    name = "dev-machines-installer-session";
    runtimeInputs = [ pkgs.wlr-randr pkgs.jq installer ];
    text = builtins.readFile ./gui/session.sh;
  };
in
{
  imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];

  nixpkgs.hostPlatform = "x86_64-linux";
  image.baseName = lib.mkForce "dev-machines-installer-${lib.fileContents ../../VERSION}";
  isoImage.volumeID = lib.mkForce "DEVMACHINES";

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    # Faster installs: more packages downloading at once, and a download
    # buffer that doesn't stall big ones (Nix's default is 1 MiB)
    max-substitution-jobs = 64;
    http-connections = 128;
    download-buffer-size = 32 * 1024 * 1024;
    max-jobs = "auto";
  };

  # Wi-Fi: the installer profile already runs NetworkManager, which drives
  # wpa_supplicant itself. Don't turn networking.wireless off: that removes
  # wpa_supplicant and with it every Wi-Fi device. Power saving off, as on
  # installed machines (nix/modules/base.nix): it slows the downloads.
  networking.networkmanager.wifi.powersave = false;

  # Installs unpack and compile faster on full CPU power
  services.power-profiles-daemon.enable = true;

  # A larger console font, readable on laptop screens (text installer)
  console = {
    earlySetup = true;
    packages = [ pkgs.terminus_font ];
    font = "ter-v24n";
  };

  environment.systemPackages = [ dm-install installer pkgs.adwaita-icon-theme ];

  # This flake's source, for reference (`ls /etc/dev-machines`). Installs use
  # the published flake (DM_FLAKE in dm-install), not this copy.
  environment.etc."dev-machines".source = self;

  # The graphical installer, full screen on the first screen
  services.cage = {
    enable = true;
    user = "nixos";
    program = lib.getExe session;
    # -s: Ctrl+Alt+F2 still reaches a text console
    extraArguments = [ "-s" ];
    environment = {
      # Software rendering when the GPU has no driver here (VMs, brand-new cards)
      WLR_RENDERER_ALLOW_SOFTWARE = "1";
      WLR_NO_HARDWARE_CURSORS = "1";
    };
  };
  systemd.defaultUnit = "graphical.target";
  hardware.graphics.enable = true;
  # The minimal installer turns fonts and icon themes off; the GUI needs them
  xdg.icons.enable = true;
  fonts = {
    fontconfig.enable = lib.mkForce true;
    packages = [ pkgs.adwaita-fonts ];
    fontconfig.defaultFonts = {
      sansSerif = [ "Adwaita Sans" ];
      monospace = [ "Adwaita Mono" ];
    };
  };

  # Boot menu entry: the text installer, for screens the graphical one can't drive
  specialisation.text-installer.configuration = {
    system.nixos.tags = [ "text-installer" ];
    services.cage.enable = lib.mkForce false;
    systemd.defaultUnit = lib.mkForce "multi-user.target";
    environment.etc."dm-install-text-autostart".text = "";
  };

  # Text installer: start the wizard on the first screen after the automatic
  # login (the "Text installer" boot entry). Quitting leaves a shell there.
  programs.bash.interactiveShellInit = ''
    if [ "$(tty)" = /dev/tty1 ] && [ -z "''${DM_INSTALL_STARTED-}" ] && [ -e /etc/dm-install-text-autostart ]; then
      export DM_INSTALL_STARTED=1
      sudo dm-install || true
      echo
      echo "Run 'sudo dm-install' to start the installer again."
    fi
  '';

  services.getty.helpLine = lib.mkForce ''

    dev-machines installer. Run `sudo dm-install` for the text installer;
    the graphical one is on the first screen (Ctrl+Alt+F1).
  '';
}
