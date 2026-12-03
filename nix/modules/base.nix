# Every machine: Nix itself, the user, locale, shell, core CLI tools.
# (Ubuntu equivalent: modules/base.sh, security.sh, shell.sh, tmux.sh, mise.sh)
{ pkgs, ... }:
{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "root" "@wheel" ];
  };
  # Old system generations are kept for rollback; prune ones over 30 days.
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 30d"; };

  nixpkgs.config.allowUnfree = true; # Chrome, VS Code, Slack, Discord, Steam, Terraform, NVIDIA

  time.timeZone = "America/Denver";
  i18n.defaultLocale = "en_US.UTF-8";
  services.xserver.xkb.layout = "us";

  networking.networkmanager.enable = true;

  users.users.shpeedle = {
    isNormalUser = true;
    description = "shpeedle";
    extraGroups = [ "wheel" "networkmanager" "kvm" ];
    shell = pkgs.zsh;
    initialPassword = "changeme"; # first login only; change it with `passwd`
  };

  # zsh is the login shell; the shared zshrc (dotfiles/zshrc.sh) does the rest.
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
  };

  # Run prebuilt Linux binaries that expect Ubuntu-style library paths
  # (~/.local/bin tools like herdr, uv-downloaded Pythons, npm binaries).
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # Core CLI (was apt-base.txt)
    git curl wget unzip zip jq tmux htop file
    # Was mise.toml: on NixOS these come from nixpkgs and update with the flake
    bat btop eza fd fzf lazygit delta ripgrep shellcheck starship zoxide
  ];
}
