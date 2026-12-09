# The user's own config via home-manager: the shared dotfiles, plus niri
# and the desktop's bar, launcher and lock screen (nix/home/).
{ config, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup"; # move aside existing files instead of failing
    users.${config.devMachines.user.name} = import ../home/user.nix;
  };
}
