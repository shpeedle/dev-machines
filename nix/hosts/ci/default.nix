# A machine like one the installer makes, for CI to build in full (not just
# evaluate): settings.json-style devMachines settings with every command-line
# tool the installer offers, and stand-in disks. Never installed anywhere.
{ lib, ... }:
let
  catalog = (lib.importJSON ../../modules/tools.json).tools;
in
{
  devMachines = {
    user = { name = "ci"; fullName = "CI"; };
    hostName = "dev-machines-ci";
    laptop = true;
    tools = map (t: t.key) (lib.filter (t: !(t.hidden or false) && !(t.app or false)) catalog);
  };

  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/boot"; fsType = "vfat"; };
  system.stateVersion = "26.11";
}
