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

  # niri on NVIDIA: without this the driver holds on to freed video memory
  # and niri can grow to gigabytes of VRAM. From niri's wiki (Nvidia page).
  environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
    builtins.toJSON {
      rules = [{
        pattern = { feature = "procname"; matches = "niri"; };
        profile = "Limit Free Buffer Pool On Wayland Compositors";
      }];
      profiles = [{
        name = "Limit Free Buffer Pool On Wayland Compositors";
        settings = [{ key = "GLVidHeapReuseRatio"; value = 0; }];
      }];
    };
}
