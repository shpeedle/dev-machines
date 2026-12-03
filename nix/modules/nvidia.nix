# GeForce RTX 5070 (Blackwell). Blackwell cards only work with NVIDIA's open
# kernel modules. The monitor is on the NVIDIA card, so it drives the desktop;
# the Ryzen's built-in AMD graphics just stays idle (no PRIME setup needed).
# (Ubuntu equivalent: modules/gpu.sh)
{ config, ... }:
{
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true;
    modesetting.enable = true; # needed for GNOME on Wayland
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };
}
