# The dev-machines version (VERSION at the top of the repo) on every machine:
# in /etc/dev-machines-version and in the boot menu's entry names, so a
# rollback shows which release each entry is. Releases: docs/releasing.md.
#
# Installer machines also get `dm-update`: fetch the newest release (the
# `stable` branch their /etc/nixos/flake.nix follows) and switch to it.
{ config, lib, pkgs, ... }:
let
  version = lib.fileContents ../../VERSION;
  dm-update = pkgs.writeShellApplication {
    name = "dm-update";
    runtimeInputs = with pkgs; [ git util-linux diffutils ];
    text = builtins.readFile ../pkgs/settings-app/dm-update.sh;
  };
in
{
  environment.etc."dev-machines-version".text = version + "\n";
  system.nixos.tags = [ "dev-machines-${version}" ];

  environment.systemPackages = lib.optional config.devMachines.settingsApp dm-update;
}
