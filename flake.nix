{
  # NixOS version of this repo's Ubuntu setup (see docs/nixos.md).
  #
  #   Test in a VM:   ./nix/run-vm.sh
  #   On NixOS:       nixos-rebuild switch --flake .#desktop --sudo
  #   Update all:     nix flake update, then switch (replaces `dm upgrade`)
  #   Installer USB:  nix build .#iso (see nix/installer/README.md)
  description = "shpeedle's dev machines (NixOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # A machine using the dev-machines module. The installer's
      # /etc/nixos/flake.nix calls this with the machine's configuration.nix.
      mkSystem = { modules }: nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ home-manager.nixosModules.home-manager self.nixosModules.default ] ++ modules;
      };

      installer = extraModules: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit self; };
        modules = [ ./nix/installer/iso.nix ] ++ extraModules;
      };
    in
    {
      nixosModules.default = ./nix/modules;
      lib = { inherit mkSystem; };

      nixosConfigurations = {
        desktop = mkSystem { modules = [ ./nix/hosts/desktop ]; }; # AMD + RTX 5070 desktop
        laptop = mkSystem { modules = [ ./nix/hosts/laptop ]; }; # Intel + RTX 4050 laptop
        installer = installer [ ];
        # The installer with SSH and a known password, for testing it in a VM
        # (nix/installer/test-vm.sh). Never write this one to a USB stick.
        installer-test = installer [ ./nix/installer/test.nix ];
      };

      packages.${system} = {
        iso = self.nixosConfigurations.installer.config.system.build.isoImage;
        iso-test = self.nixosConfigurations.installer-test.config.system.build.isoImage;
        dm-install = pkgs.callPackage ./nix/installer/dm-install.nix { };
        installer-gui = pkgs.callPackage ./nix/installer/gui { inherit (self.packages.${system}) dm-install; };
      };
    };
}
