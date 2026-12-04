# The dev-machines installer USB: NixOS's minimal (text-only) installer plus
# the dm-install wizard, which starts by itself on the first screen. Packages
# download during the install, so the image stays small (about 1.5 GB).
{ config, lib, pkgs, modulesPath, self, ... }:
let
  dm-install = pkgs.callPackage ./dm-install.nix { };
in
{
  imports = [ (modulesPath + "/installer/cd-dvd/installation-cd-minimal.nix") ];

  nixpkgs.hostPlatform = "x86_64-linux";
  image.baseName = lib.mkForce "dev-machines-installer-${config.system.nixos.release}";
  isoImage.volumeID = lib.mkForce "DEVMACHINES";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Wi-Fi: the installer profile already runs NetworkManager (nmtui), which
  # drives wpa_supplicant itself. Don't turn networking.wireless off: that
  # removes wpa_supplicant and with it every Wi-Fi device.

  # Installs unpack and compile faster on full CPU power
  services.power-profiles-daemon.enable = true;

  # A larger console font, readable on laptop screens
  console = {
    earlySetup = true;
    packages = [ pkgs.terminus_font ];
    font = "ter-v24n";
  };

  environment.systemPackages = [ dm-install ];

  # This flake's source, for reference (`ls /etc/dev-machines`). Installs use
  # the published flake (DM_FLAKE in dm-install), not this copy.
  environment.etc."dev-machines".source = self;

  # Start the wizard on the first screen after the automatic login. Quitting
  # it leaves a shell there; `sudo dm-install` starts it again.
  programs.bash.interactiveShellInit = ''
    if [ "$(tty)" = /dev/tty1 ] && [ -z "''${DM_INSTALL_STARTED-}" ] && [ ! -e /etc/dm-install-no-autostart ]; then
      export DM_INSTALL_STARTED=1
      sudo dm-install || true
      echo
      echo "Run 'sudo dm-install' to start the installer again."
    fi
  '';

  services.getty.helpLine = lib.mkForce ''

    dev-machines installer. The setup wizard starts on the first screen
    (Alt+F1); run `sudo dm-install` to start it again.
  '';
}
