# User config via home-manager: the same dotfiles the Ubuntu setup symlinks,
# plus GNOME settings (gnome.nix).
{ ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "hm-backup"; # move aside existing files instead of failing
    users.shpeedle = import ./shpeedle.nix;
  };
}
