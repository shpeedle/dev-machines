# The test-drive laptop: Intel Raptor Lake graphics plus a GeForce RTX 4050
# Mobile. Install steps: docs/nixos.md ("Install on a laptop").
{ ... }:
{
  imports = [ ./hardware-configuration.nix ../shpeedle.nix ];

  devMachines = {
    hostName = "shpeedle-laptop";
    laptop = true;
    # Bus IDs from `lspci` (hex there, decimal here): 00:02.0 and 01:00.0
    gpu.nvidia = {
      enable = true;
      prime = { enable = true; intelBusId = "PCI:0:2:0"; nvidiaBusId = "PCI:1:0:0"; };
    };
  };

  # The NixOS release this machine was first installed with. Leave it alone
  # after installing, even when moving to newer releases.
  system.stateVersion = "26.11";
}
