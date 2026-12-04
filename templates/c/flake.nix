{
  description = "C and C++ dev shell";

  # "nixpkgs" is this computer's own NixOS package set (the system pins it),
  # so the shell's tools come from the same cache and nothing else downloads.
  inputs.nixpkgs.url = "nixpkgs";

  outputs = { nixpkgs, ... }:
    let
      forAllSystems = f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ]
        (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          # This project's tools: add or remove any nixpkgs package
          # (search: https://search.nixos.org/packages)
          packages = with pkgs; [ gcc gnumake cmake pkg-config openssl gdb clang-tools ];
        };
      });
    };
}
