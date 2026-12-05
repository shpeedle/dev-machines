# The dev-machines NixOS module: everything this repo sets up, driven by a
# few settings (`devMachines.*`). A machine sets them in its own config; the
# installer writes them to settings.json (see nix/installer).
#
#   devMachines = {
#     user = { name = "alex"; fullName = "Alex"; };
#     hostName = "alex-laptop";
#     gpu.nvidia.enable = true;
#     tools = [ "python" "steam" ];
#   };
{ lib, ... }:
let
  inherit (lib) mkOption types;
  bool = default: description: mkOption { type = types.bool; inherit default description; };
in
{
  imports = [
    ./base.nix
    ./apps.nix
    ./on-demand.nix
    ./desktop.nix
    ./gnome.nix
    ./niri.nix
    ./nvidia.nix
    ./laptop.nix
    ./settings-app.nix
    ./home.nix
  ];

  options.devMachines = {
    user = {
      name = mkOption {
        type = types.strMatching "[a-z_][a-z0-9_-]*";
        description = "Login name of the machine's user.";
        example = "alex";
      };
      fullName = mkOption { type = types.str; default = ""; description = "Shown on the login screen."; };
      initialPassword = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = ''
          Password for the first login only (then `passwd`). Leave null when the
          password is set another way, as the installer does.
        '';
      };
    };

    hostName = mkOption { type = types.str; description = "The computer's name on the network."; };
    timeZone = mkOption { type = types.str; default = "America/Denver"; };
    locale = mkOption { type = types.str; default = "en_US.UTF-8"; };
    keyboardLayout = mkOption { type = types.str; default = "us"; };

    laptop = bool false "Laptop extras: firmware updates and power profiles.";

    gpu.nvidia = {
      enable = bool false "NVIDIA driver (open kernel modules: GTX 16xx / RTX 20xx and newer).";
      prime = {
        enable = bool false ''
          Laptops with two GPUs: the built-in Intel/AMD graphics run the desktop
          and the NVIDIA card wakes only for apps started with `nvidia-offload`
          (Steam does this for games). Needs the bus IDs below.
        '';
        intelBusId = mkOption { type = types.str; default = ""; example = "PCI:0:2:0"; };
        amdgpuBusId = mkOption { type = types.str; default = ""; example = "PCI:5:0:0"; };
        nvidiaBusId = mkOption { type = types.str; default = ""; example = "PCI:1:0:0"; };
      };
    };

    desktops = {
      gnome = bool true "GNOME with PaperWM (scrolling windows) and extensions.";
      niri = bool true "niri (scrolling tiling) with Dux Shell, as a second login session.";
    };

    projectShells = bool true ''
      Project dev shells, the Nix way to get compilers and runtimes: direnv
      loads a project's flake.nix on `cd` (start one with `dm-devshell
      python`), `, cmd` runs any command without installing it, and a
      missing command says which package has it. See nix/modules/on-demand.nix.
    '';

    editor = mkOption {
      type = types.enum [ "neovim" "none" ];
      default = "neovim";
      description = "Terminal editor installed and set as $EDITOR (none: leave NixOS's nano).";
    };

    tools = mkOption {
      type = types.listOf (types.enum (map (t: t.key) (lib.importJSON ./tools.json).tools));
      default = [ ];
      example = [ "python" "node" "podman" "claude-code" ];
      description = ''
        Command-line tools and games, one by one: the keys in tools.json
        (python, node, go, rust, java, build, podman, qemu, claude-code,
        herdr, vscode, gh, glab, aws, opentofu, kubectl, steam, lutris).
      '';
    };

    # Apps that need system setup or belong on the command line. Other GUI
    # apps come from Flathub (GNOME Software, or `flatpaks` below), which
    # needs no rebuild; chat, media and devGui are for machines that prefer
    # nixpkgs copies. dev, cloud and gaming are shorthands for sets of
    # `tools` (tools.json, "legacy"), kept for existing settings.
    apps = {
      dev = bool false "All the dev tools: languages, build tools, Podman, QEMU, Claude Code, herdr.";
      devGui = bool false "VS Code, DBeaver and Podman Desktop from nixpkgs (or get them from Flathub).";
      cloud = bool false "AWS CLI, OpenTofu, kubectl, gh, glab.";
      gaming = bool false "Steam, Lutris, GameMode.";
      chat = bool false "Slack, Discord, Thunderbird from nixpkgs.";
      media = bool false "VLC and OBS Studio from nixpkgs.";
      browsers = mkOption {
        type = types.listOf (types.enum [ "firefox" "chrome" "chromium" "brave" ]);
        default = [ "firefox" ];
        description = "Web browsers to install.";
      };
    };

    flatpaks = mkOption {
      type = types.listOf types.str;
      default = [ ];
      example = [ "com.slack.Slack" "com.spotify.Client" ];
      description = ''
        Flathub apps installed in the background at startup when missing (the
        installer's "Get apps" picks). Removing one here doesn't uninstall it;
        use GNOME Software for that.
      '';
    };

    settingsApp = bool true ''
      The "Dev Machines" app: checkboxes for desktops, tool groups and theme
      that edit /etc/nixos/settings.json and rebuild. For machines set up by
      the installer; off for machines configured from a repo.
    '';

    theme = {
      accent = mkOption {
        type = types.enum [ "blue" "teal" "green" "yellow" "orange" "red" "pink" "purple" ];
        default = "blue";
        description = "Accent color in GNOME, Dux Shell and niri's window border.";
      };
      dark = bool true "Dark style.";
    };
  };
}
