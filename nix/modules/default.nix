# The dev-machines NixOS module: everything this repo sets up, driven by a
# few settings (`devMachines.*`). A machine sets them in its own config; the
# installer writes them to settings.json (see nix/installer).
#
#   devMachines = {
#     user = { name = "alex"; fullName = "Alex"; };
#     hostName = "alex-laptop";
#     gpu.nvidia.enable = true;
#     apps.gaming = true;
#   };
{ lib, ... }:
let
  inherit (lib) mkOption types;
  bool = default: description: mkOption { type = types.bool; inherit default description; };
in
{
  imports = [
    ./base.nix
    ./apps.nix
    ./desktop.nix
    ./gnome.nix
    ./niri.nix
    ./nvidia.nix
    ./laptop.nix
    ./home.nix
  ];

  options.devMachines = {
    user = {
      name = mkOption {
        type = types.strMatching "[a-z_][a-z0-9_-]*";
        description = "Login name of the machine's user.";
        example = "alex";
      };
      fullName = mkOption { type = types.str; default = ""; description = "Shown on the login screen."; };
      initialPassword = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = ''
          Password for the first login only (then `passwd`). Leave null when the
          password is set another way, as the installer does.
        '';
      };
    };

    hostName = mkOption { type = types.str; description = "The computer's name on the network."; };
    timeZone = mkOption { type = types.str; default = "America/Denver"; };
    locale = mkOption { type = types.str; default = "en_US.UTF-8"; };
    keyboardLayout = mkOption { type = types.str; default = "us"; };

    laptop = bool false "Laptop extras: firmware updates and power profiles.";

    gpu.nvidia = {
      enable = bool false "NVIDIA driver (open kernel modules: GTX 16xx / RTX 20xx and newer).";
      prime = {
        enable = bool false ''
          Laptops with two GPUs: the built-in Intel/AMD graphics run the desktop
          and the NVIDIA card wakes only for apps started with `nvidia-offload`
          (Steam does this for games). Needs the bus IDs below.
        '';
        intelBusId = mkOption { type = types.str; default = ""; example = "PCI:0:2:0"; };
        amdgpuBusId = mkOption { type = types.str; default = ""; example = "PCI:5:0:0"; };
        nvidiaBusId = mkOption { type = types.str; default = ""; example = "PCI:1:0:0"; };
      };
    };

    desktops = {
      gnome = bool true "GNOME with PaperWM (scrolling windows) and extensions.";
      niri = bool true "niri (scrolling tiling) with Dux Shell, as a second login session.";
    };

    apps = {
      dev = bool true "Languages, build tools, Podman, QEMU, VS Code, DBeaver, Claude Code, herdr.";
      cloud = bool false "AWS CLI, OpenTofu, kubectl, gh, glab.";
      gaming = bool false "Steam, Lutris, GameMode.";
      chat = bool false "Slack, Discord, Thunderbird.";
      media = bool false "VLC and OBS Studio.";
      browsers = mkOption {
        type = types.listOf (types.enum [ "firefox" "chrome" "chromium" "brave" ]);
        default = [ "firefox" ];
        description = "Web browsers to install.";
      };
    };

    theme = {
      accent = mkOption {
        type = types.enum [ "blue" "teal" "green" "yellow" "orange" "red" "pink" "purple" ];
        default = "blue";
        description = "Accent color in GNOME, Dux Shell and niri's window border.";
      };
      dark = bool true "Dark style.";
    };
  };
}
