# Tools (`devMachines.tools`, catalog in tools.json) and app groups
# (`devMachines.apps`); the installer asks.
# (Ubuntu equivalent: python, node, go, rust, podman, qemu, awscli, opentofu,
# gh, glab modules, packages/apt-desktop.txt, packages/flatpak.txt)
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines.apps;
  desktop = config.devMachines.desktops.gnome || config.devMachines.desktops.niri;
  browser = name: lib.elem name cfg.browsers;

  catalog = lib.importJSON ./tools.json;
  # devMachines.tools, plus the sets the older apps.dev/cloud/gaming switches stand for
  tools = lib.unique (config.devMachines.tools
    ++ lib.concatLists (lib.mapAttrsToList (k: set: lib.optionals cfg.${k} set) catalog.legacy));
  installable = lib.filter (t: desktop || !lib.elem t catalog.desktopOnly) tools;
  has = t: lib.elem t installable;
  packagesOf = key:
    map (name: lib.getAttrFromPath (lib.splitString "." name) pkgs)
      (lib.findFirst (t: t.key == key) null catalog.tools).packages;
in
lib.mkMerge [
  {
    # Per-project dev shells (`nix develop`) are the usual NixOS way to get
    # libraries and pinned versions; these are for everyday use.
    environment.systemPackages = lib.concatMap packagesOf installable;
  }

  (lib.mkIf (has "podman") {
    virtualisation.podman = {
      enable = true;
      defaultNetwork.settings.dns_enabled = true; # containers in a compose file find each other by name
    };
  })

  (lib.mkIf (has "steam") {
    programs.steam.enable = true; # also sets up 32-bit graphics and controller udev rules
    programs.gamemode.enable = true;
  })

  (lib.mkIf (cfg.devGui && desktop) {
    environment.systemPackages = with pkgs; [ vscode dbeaver-bin podman-desktop ];
  })

  (lib.mkIf (cfg.chat && desktop) {
    environment.systemPackages = with pkgs; [ slack discord thunderbird ];
  })

  (lib.mkIf (cfg.media && desktop) {
    environment.systemPackages = with pkgs; [ vlc obs-studio ];
  })

  (lib.mkIf desktop {
    programs.firefox.enable = browser "firefox";
    environment.systemPackages =
      lib.optional (browser "chrome") pkgs.google-chrome
      ++ lib.optional (browser "chromium") pkgs.chromium
      ++ lib.optional (browser "brave") pkgs.brave;
  })
]
