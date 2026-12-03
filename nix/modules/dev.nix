# Languages, containers, VMs and cloud tools.
# (Ubuntu equivalent: python, node, go, rust, podman, qemu, awscli, opentofu,
# terraform, gh, glab modules)
{ pkgs, ... }:
{
  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true; # containers in a compose file find each other by name
  };

  environment.systemPackages = with pkgs; [
    # Build toolchain (was build-essential, cmake, pkg-config, libssl-dev).
    # On NixOS, per-project dev shells (`nix develop`) are the usual way to get
    # libraries; these cover quick one-off builds.
    gcc gnumake cmake pkg-config openssl

    # Languages
    python3 pipx uv
    nodejs # current Node.js LTS
    go
    rustup # `rustup default stable` once, as on Ubuntu

    # Containers and VMs
    podman-compose
    qemu OVMF

    # Cloud and git hosting
    awscli2 opentofu terraform kubectl gh glab

    # AI coding: Claude Code, and herdr (terminal workspaces for coding agents)
    claude-code herdr
  ];
}
