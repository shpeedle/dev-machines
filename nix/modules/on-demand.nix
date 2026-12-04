# Tools on demand, the Nix way: use a tool without installing it, and give
# each project its own tools.
#
#   , go version            run a command once, without installing it (comma)
#   nix shell nixpkgs#go    a shell with Go in it, until you exit
#   (any missing command)   says which package has it
#   dm-devshell python      start a project dev shell here (python, node,
#                           go, rust); direnv loads it on `cd`
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines;
  templates = ../../templates;
  kinds = lib.concatStringsSep " " (builtins.attrNames (builtins.readDir templates));
  dm-devshell = pkgs.writeShellApplication {
    name = "dm-devshell";
    runtimeInputs = with pkgs; [ coreutils git direnv ];
    text = ''
      kind=''${1-}
      if [[ -z $kind || ! -d ${templates}/$kind ]]; then
        echo "usage: dm-devshell KIND   (in a project folder)"
        echo "kinds: ${kinds}"
        exit 1
      fi
      for f in flake.nix .envrc; do
        if [[ -e $f ]]; then echo "dm-devshell: $f already exists here" >&2; exit 1; fi
      done
      install -m644 ${templates}/"$kind"/flake.nix ${templates}/"$kind"/.envrc .
      # In a git repo, flakes only see files git knows about
      if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then git add -N flake.nix .envrc; fi
      direnv allow .
      echo "Dev shell ready: its tools load when you cd here. Edit flake.nix to change them."
    '';
  };
in
lib.mkMerge [
  {
    # The command index (nix-index-database) only with project shells
    programs.nix-index-database.enable = lib.mkDefault cfg.projectShells;
  }

  (lib.mkIf cfg.projectShells {
    programs.nix-index-database.comma.enable = lib.mkDefault true;
    # Per-project shells: an .envrc with `use flake` loads the project's
    # tools on `cd` (nix-direnv caches them)
    programs.direnv.enable = lib.mkDefault true;
    environment.systemPackages = [ dm-devshell ];
  })

  (lib.mkIf (cfg.editor == "neovim") {
    programs.neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
    };
  })
]
