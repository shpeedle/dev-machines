# A laptop for test-driving the NixOS setup: everything the desktop has
# except its NVIDIA driver. Intel and AMD graphics need no extra setup.
# Install steps: docs/nixos.md ("Install on a laptop").
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/dev.nix
    ../../modules/desktop.nix
    ../../modules/niri.nix
    ../../home
  ];

  networking.hostName = "shpeedle-laptop";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Firmware updates for the laptop's BIOS, SSD, dock and so on (GNOME
  # Software shows them; or `fwupdmgr update`). Like Ubuntu's Firmware
  # Updater. GNOME already handles power profiles, battery and Bluetooth.
  services.fwupd.enable = true;

  # The NixOS release this machine was first installed with. Leave it alone
  # after installing, even when moving to newer releases.
  system.stateVersion = "26.11";
}
