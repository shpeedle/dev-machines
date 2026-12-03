# The AMD desktop: Ryzen (Granite Ridge) + GeForce RTX 5070, one monitor on
# the NVIDIA card's HDMI. Windows lives on the NVMe; NixOS replaces Ubuntu on
# the SATA disk.
{ lib, ... }:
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

  networking.hostName = "shpeedle-AMD";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # `nixos-rebuild build-vm` boots this same config in QEMU. The VM has no
  # NVIDIA card, so use the generic display driver and give it some room.
  virtualisation.vmVariant = {
    services.xserver.videoDrivers = lib.mkForce [ "modesetting" ];
    users.users.shpeedle.initialPassword = lib.mkForce "test";
    virtualisation = {
      memorySize = 8192;
      cores = 6;
      diskSize = 20480;
      resolution = { x = 1920; y = 1080; };
      # 3D-accelerated virtual GPU (virgl): niri needs one, and GNOME runs
      # smoother with it.
      qemu.options = [ "-device virtio-vga-gl" "-display gtk,gl=on,zoom-to-fit=on" ];
      # SSH into the VM from this machine only: ssh -p 2222 shpeedle@localhost
      forwardPorts = [{ from = "host"; host.address = "127.0.0.1"; host.port = 2222; guest.port = 22; }];
    };
    services.openssh.enable = true;
  };

  # The NixOS release this machine was first installed with. Leave it alone
  # after installing, even when moving to newer releases.
  system.stateVersion = "26.11";
}
