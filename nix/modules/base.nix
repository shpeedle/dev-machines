# Every machine: Nix itself, the user, locale, boot, shell, core CLI tools.
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines;
in
{
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "@wheel" ];
    # Faster downloads: more packages at once, and a download buffer that
    # doesn't stall big ones (Nix's default is 1 MiB)
    max-substitution-jobs = 64;
    http-connections = 128;
    download-buffer-size = 32 * 1024 * 1024;
  };
  # Dedupe the store weekly in the background, not on every download
  # (auto-optimise-store), which slows installs and rebuilds
  nix.optimise.automatic = true;
  # Old system generations are kept for rollback; prune ones over 30 days.
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 30d"; };

  nixpkgs.config.allowUnfree = true; # Chrome, VS Code, Slack, Discord, Steam, NVIDIA

  boot.loader.systemd-boot.enable = lib.mkDefault true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault true;
  boot.loader.systemd-boot.configurationLimit = lib.mkDefault 20; # keeps /boot from filling up

  networking.hostName = cfg.hostName;
  networking.networkmanager.enable = true;
  # Wi-Fi power saving off: many drivers turn it on, and it makes the
  # connection crawl (laptops lose a little battery for it)
  networking.networkmanager.wifi.powersave = false;
  time.timeZone = cfg.timeZone;
  i18n.defaultLocale = cfg.locale;
  services.xserver.xkb.layout = cfg.keyboardLayout;
  console.useXkbConfig = true; # the same layout on the text console

  # Firmware updates for the BIOS, SSD, dock and so on (GNOME Software shows
  # them; or `fwupdmgr update`), like Ubuntu's Firmware Updater
  services.fwupd.enable = true;

  # Compressed swap in RAM instead of a swap partition
  zramSwap.enable = true;

  users.users.${cfg.user.name} = {
    isNormalUser = true;
    description = cfg.user.fullName;
    extraGroups = [ "wheel" "networkmanager" "kvm" ];
    shell = pkgs.zsh;
    initialPassword = cfg.user.initialPassword;
  };

  # zsh is the login shell; the shared zshrc (dotfiles/zshrc.sh) does the rest.
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
  };

  # Run prebuilt Linux binaries that expect the usual library paths
  # (~/.local/bin tools, uv-downloaded Pythons, npm binaries).
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    # Core CLI
    git curl wget unzip zip jq tmux htop file pciutils usbutils
    # Modern CLI tools (aliases in dotfiles/zshrc.sh); they update with the flake
    bat btop eza fd fzf lazygit delta ripgrep shellcheck starship zoxide
  ];
}
