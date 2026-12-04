# A laptop for test-driving the NixOS setup: Intel Raptor Lake graphics plus
# a GeForce RTX 4050 Mobile. Install steps: docs/nixos.md ("Install on a laptop").
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/base.nix
    ../../modules/dev.nix
    ../../modules/desktop.nix
    ../../modules/niri.nix
    ../../modules/nvidia.nix
    ../../home
  ];

  # NVIDIA PRIME offload: the Intel graphics run the desktop and the RTX 4050
  # sleeps until an app asks for it, which saves battery. Steam picks the
  # NVIDIA card for games itself; for anything else run `nvidia-offload app`.
  # Bus IDs from `lspci` (hex there, decimal here): 00:02.0 and 01:00.0.
  hardware.nvidia = {
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
    powerManagement.enable = true;
    powerManagement.finegrained = true; # power the RTX 4050 off when idle
  };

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
