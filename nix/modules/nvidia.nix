# NVIDIA driver (devMachines.gpu.nvidia). Uses NVIDIA's open kernel
# modules: Blackwell cards need them and NVIDIA recommends them for every
# card since Turing (GTX 16xx / RTX 20xx); older cards aren't supported here.
# Laptops with two GPUs add PRIME offload (devMachines.gpu.nvidia.prime).
# (Ubuntu equivalent: modules/gpu.sh)
{ config, lib, ... }:
let
  cfg = config.devMachines.gpu.nvidia;
in
lib.mkIf cfg.enable {
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true;
    modesetting.enable = true; # needed for GNOME on Wayland
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    # PRIME offload: the built-in graphics run the desktop and the NVIDIA card
    # sleeps until an app asks for it (Steam does for games; anything else:
    # `nvidia-offload app`), which saves battery.
    prime = lib.mkIf cfg.prime.enable {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      inherit (cfg.prime) intelBusId amdgpuBusId nvidiaBusId;
    };
    powerManagement.enable = cfg.prime.enable;
    powerManagement.finegrained = cfg.prime.enable; # power the NVIDIA card off when idle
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
