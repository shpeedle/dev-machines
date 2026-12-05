# Laptops: power profiles (Dux Shell's battery menu). Battery and Bluetooth:
# desktop.nix; firmware updates: base.nix.
{ config, lib, ... }:
lib.mkIf config.devMachines.laptop {
  services.power-profiles-daemon.enable = true;
}
