# NVIDIA driver, shared by the desktop (RTX 5070) and the laptop (RTX 4050).
# Uses NVIDIA's open kernel modules: Blackwell cards need them and NVIDIA
# recommends them for every card since Turing. The desktop's monitor is on the
# NVIDIA card, so no PRIME setup there; the laptop adds PRIME in its host file.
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
