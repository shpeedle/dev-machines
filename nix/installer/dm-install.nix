# The dm-install wizard (dm-install.sh) with the tools it uses.
{
  lib,
  writeShellApplication,
  gum, jq, curl, git, pciutils, util-linux, gptfdisk, parted, dosfstools, e2fsprogs, cryptsetup,
  # The flake installed machines follow (their /etc/nixos/flake.nix input):
  # the stable branch, which only moves at a release (docs/releasing.md).
  flake ? "github:shpeedle/dev-machines/stable",
  release ? lib.trivial.release,
}:
writeShellApplication {
  name = "dm-install";
  runtimeInputs = [ gum jq curl git pciutils util-linux gptfdisk parted dosfstools e2fsprogs cryptsetup ];
  # SC2016: jq programs are single-quoted on purpose
  excludeShellChecks = [ "SC2016" ];
  text = builtins.replaceStrings [ "@flake@" "@release@" "@tools@" ] [ flake release "${../modules/tools.json}" ]
    (builtins.readFile ./dm-install.sh);
}
