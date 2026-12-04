# Laptops: firmware updates for the BIOS, SSD, dock and so on (GNOME
# Software shows them; or `fwupdmgr update`), like Ubuntu's Firmware Updater.
# GNOME already handles power profiles, battery and Bluetooth.
{ config, lib, ... }:
lib.mkIf config.devMachines.laptop {
  services.fwupd.enable = true;
  services.power-profiles-daemon.enable = true;
}
