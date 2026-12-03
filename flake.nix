{
  # NixOS version of this repo's Ubuntu setup (see docs/nixos.md).
  #
  #   Test in a VM:   nixos-rebuild build-vm --flake .#desktop && ./result/bin/run-*-vm
  #   On NixOS:       sudo nixos-rebuild switch --flake .#desktop
  #   Update all:     nix flake update, then switch (replaces `dm upgrade`)
  description = "shpeedle's dev machines (NixOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      host = dir: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [ home-manager.nixosModules.home-manager dir ];
      };
    in
    {
      nixosConfigurations = {
        desktop = host ./nix/hosts/desktop; # AMD + RTX 5070 desktop
        laptop = host ./nix/hosts/laptop; # test-drive laptop (no NVIDIA)
      };
    };
}
