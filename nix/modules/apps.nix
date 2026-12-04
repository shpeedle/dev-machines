# App groups, switched on in `devMachines.apps` (the installer asks).
# (Ubuntu equivalent: python, node, go, rust, podman, qemu, awscli, opentofu,
# gh, glab modules, packages/apt-desktop.txt, packages/flatpak.txt)
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines.apps;
  desktop = config.devMachines.desktops.gnome || config.devMachines.desktops.niri;
  browser = name: lib.elem name cfg.browsers;
in
lib.mkMerge [
  (lib.mkIf cfg.dev {
    virtualisation.podman = {
      enable = true;
      defaultNetwork.settings.dns_enabled = true; # containers in a compose file find each other by name
    };
    environment.systemPackages = with pkgs; [
      # Build toolchain. Per-project dev shells (`nix develop`) are the usual
      # NixOS way to get libraries; these cover quick one-off builds.
      gcc gnumake cmake pkg-config openssl
      # Languages
      python3 pipx uv
      nodejs # current Node.js LTS
      go
      rustup # `rustup default stable` once, as on Ubuntu
      # Containers and VMs
      podman-compose qemu OVMF
      # AI coding: Claude Code, and herdr (terminal workspaces for coding agents)
      claude-code herdr
    ];
  })

  (lib.mkIf (cfg.devGui && desktop) {
    environment.systemPackages = with pkgs; [ vscode dbeaver-bin podman-desktop ];
  })

  (lib.mkIf cfg.cloud {
    environment.systemPackages = with pkgs; [ awscli2 opentofu kubectl gh glab ];
  })

  (lib.mkIf (cfg.gaming && desktop) {
    programs.steam.enable = true; # also sets up 32-bit graphics and controller udev rules
    programs.gamemode.enable = true;
    environment.systemPackages = [ pkgs.lutris ]; # runs Battle.net and other Windows launchers via Wine
  })

  (lib.mkIf (cfg.chat && desktop) {
    environment.systemPackages = with pkgs; [ slack discord thunderbird ];
  })

  (lib.mkIf (cfg.media && desktop) {
    environment.systemPackages = with pkgs; [ vlc obs-studio ];
  })

  (lib.mkIf desktop {
    programs.firefox.enable = browser "firefox";
    environment.systemPackages =
      lib.optional (browser "chrome") pkgs.google-chrome
      ++ lib.optional (browser "chromium") pkgs.chromium
      ++ lib.optional (browser "brave") pkgs.brave;
  })
]
