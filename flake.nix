{
  # shpeedle's dev machines as a NixOS config (see README.md).
  #
  #   Apply:          nixos-rebuild switch --flake .#desktop --sudo
  #   Update all:     nix flake update, then switch
  #   Test in a VM:   ./nix/run-vm.sh
  #   Installer USB:  nix build .#iso (see nix/installer/README.md)
  description = "shpeedle's dev machines (NixOS)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # AMPM: home-folder backups with restic (the "ampm" tool), pinned to a
    # release tag; bump the tag here to ship a newer AMPM
    ampm = {
      url = "github:shpeedle/AMPM/v0.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Prebuilt index of which package has which command: "command not
    # found" suggestions and `, cmd` (comma) without installing
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, nix-index-database, ampm, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # A machine using the dev-machines module. The installer's
      # /etc/nixos/flake.nix calls this with the machine's configuration.nix.
      mkSystem = { modules }: nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          home-manager.nixosModules.home-manager
          nix-index-database.nixosModules.nix-index
          # The small index (commands only, ~2 MB) built for stable NixOS,
          # instead of the default 113 MB one
          { programs.nix-index.package = nix-index-database.packages.${system}.nix-index-with-stable-small-db; }
          { nixpkgs.overlays = [ ampm.overlays.default ]; } # pkgs.ampm
          self.nixosModules.default
        ] ++ modules;
      };

      installer = extraModules: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit self; };
        modules = [ ./nix/installer/iso.nix ] ++ extraModules;
      };
    in
    {
      nixosModules.default = ./nix/modules;

      # Project dev shells: `dm-devshell python` on a dev-machines computer,
      # or nix flake init -t github:shpeedle/dev-machines#python
      templates = nixpkgs.lib.genAttrs (builtins.attrNames (builtins.readDir ./templates)) (name: {
        path = ./templates/${name};
        description = "${name} dev shell (direnv: use flake)";
      });
      lib = { inherit mkSystem; };

      nixosConfigurations = {
        desktop = mkSystem { modules = [ ./nix/hosts/desktop ]; }; # AMD + RTX 5070 desktop
        laptop = mkSystem { modules = [ ./nix/hosts/laptop ]; }; # Intel + RTX 4050 laptop
        # Like an installer-made machine, every command-line tool; CI builds it
        ci = mkSystem { modules = [ ./nix/hosts/ci ]; };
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
