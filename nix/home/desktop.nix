# The desktop around niri: a few small tools that each do one job, each with
# one config here.
#   waybar    top bar
#   fuzzel    app launcher, clipboard history and power menu (Super+Space,
#             Super+Shift+V, Super+Shift+Q)
#   mako      notifications
#   swaylock  lock screen; swayidle locks after 10 minutes idle
#   swaybg    wallpaper
# Clicking the bar opens small terminal tools in a floating window
# (dm-popup): Wi-Fi nmtui, sound wiremix, Bluetooth bluetui, the clock
# calcurse, the status script btop. Their keys are in nix/home/niri.kdl.
{ config, lib, pkgs, osConfig, ... }:
let
  theme = osConfig.devMachines.theme;
  accent = (import ./accent-colors.nix).${theme.accent};
  bg = if theme.dark then "#1e1e1e" else "#f6f5f4";
  fg = if theme.dark then "#e0e0e0" else "#202020";
  dim = if theme.dark then "#909090" else "#606060";
  wallpaper = "/run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png";
in
lib.mkIf osConfig.devMachines.desktops.niri {
  programs.waybar = {
    enable = true;
    systemd.enable = true; # starts with niri (graphical-session.target)
    settings.main = {
      layer = "top";
      position = "top";
      height = 30;
      modules-left = [ "niri/workspaces" "niri/window" ];
      modules-center = [ "clock" ];
      modules-right = [ "custom/status" "idle_inhibitor" "wireplumber" "bluetooth" "network" "battery" "tray" "custom/power" ];

      "niri/window" = { max-length = 60; };
      clock = {
        format = "{:%a %b %-d  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
        on-click = "dm-popup Calendar calcurse";
      };
      # Like GNOME's Executor: whatever ~/.local/bin/bar-status prints,
      # refreshed every 30 seconds. Click: btop; right-click: edit the
      # script (a starter one is made below). Delete the script to hide it.
      "custom/status" = {
        exec = "test -x ~/.local/bin/bar-status && ~/.local/bin/bar-status";
        interval = 30;
        escape = true;
        on-click = "dm-popup System btop";
        on-click-right = "gnome-text-editor ~/.local/bin/bar-status";
      };
      # Caffeine: click to keep the screen awake
      idle_inhibitor = { format = "{icon}"; format-icons = { activated = "☕"; deactivated = "☾"; }; };
      wireplumber = { format = "vol {volume}%"; format-muted = "muted"; on-click = "dm-popup Sound wiremix"; };
      bluetooth = {
        format = "bt"; format-off = "bt off"; format-disabled = ""; format-connected = "bt {num_connections}";
        on-click = "dm-popup Bluetooth bluetui";
      };
      network = {
        format-wifi = "{essid}";
        format-ethernet = "wired";
        format-disconnected = "offline";
        on-click = "dm-popup Wi-Fi nmtui";
      };
      battery = { format = "bat {capacity}%"; format-charging = "bat {capacity}% +"; };
      tray = { spacing = 8; };
      "custom/power" = { format = "⏻"; tooltip = false; on-click = "dm-power-menu"; };
    };

    style = ''
      * { font-family: "Adwaita Sans", sans-serif; font-size: 13px; min-height: 0; }
      window#waybar { background: ${bg}; color: ${fg}; }
      #workspaces button { padding: 0 8px; color: ${dim}; border-radius: 0; }
      #workspaces button.active { color: ${fg}; box-shadow: inset 0 -2px ${accent}; }
      #window, #clock, #custom-status, #idle_inhibitor, #wireplumber, #bluetooth, #network, #battery, #tray, #custom-power {
        padding: 0 10px;
      }
      #clock { font-weight: bold; }
      #idle_inhibitor.activated { color: ${accent}; }
      #battery.warning:not(.charging) { color: #f44336; }
    '';
  };

  programs.fuzzel = {
    enable = true;
    settings = {
      main = { font = "Adwaita Sans:size=12"; terminal = "ptyxis-term -e"; icon-theme = "Adwaita"; width = 40; };
      colors = let c = x: "${lib.removePrefix "#" x}ff"; in {
        background = c bg; text = c fg; match = c accent;
        selection = c accent; selection-text = c bg; border = c accent;
      };
      border = { width = 2; radius = 8; };
    };
  };

  services.mako = {
    enable = true;
    settings = {
      font = "Adwaita Sans 11";
      background-color = bg;
      text-color = fg;
      border-color = accent;
      border-radius = 8;
      default-timeout = 8000;
    };
  };

  programs.swaylock = {
    enable = true;
    settings = { image = wallpaper; scaling = "fill"; indicator-radius = 80; ring-color = accent; key-hl-color = fg; };
  };

  services.swayidle = {
    enable = true;
    timeouts = [
      { timeout = 600; command = "${lib.getExe pkgs.swaylock} -f"; }
      { timeout = 900; command = "${lib.getExe pkgs.niri} msg action power-off-monitors"; }
    ];
    events.before-sleep = "${lib.getExe pkgs.swaylock} -f";
  };

  # Clipboard history (Super+Shift+V picks from it in fuzzel)
  services.cliphist.enable = true;

  # Password prompts for apps (dm, GNOME Software)
  services.polkit-gnome.enable = true;

  # The bar script's starter, made once: yours to edit (never overwritten)
  home.activation.barStatus = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    script="$HOME/.local/bin/bar-status"
    marker="$HOME/.local/state/dev-machines/bar-status-made"
    if [ ! -e "$script" ] && [ ! -e "$marker" ] && [[ ! -v DRY_RUN ]]; then
      mkdir -p "$(dirname "$script")" "$(dirname "$marker")"
      install -m 755 ${pkgs.writeText "bar-status" ''
        #!/bin/sh
        # Shown in the top bar, run every 30 seconds (like GNOME's Executor).
        # Print one short line. Edit freely: click it in the bar to open this
        # file. Delete the file to hide it from the bar.
        load=$(cut -d' ' -f1 /proc/loadavg)
        mem=$(free -h | awk '/^Mem/ {print $3}')
        echo "load $load · mem $mem"
      ''} "$script"
      touch "$marker"
    fi
  '';

  # When the bar's config or colours change (dm set theme.accent=...),
  # home-manager would reload waybar with SIGUSR2, which often leaves no
  # bar at all. Restart it instead.
  systemd.user.services.waybar.Unit = {
    X-Reload-Triggers = lib.mkForce [ ];
    X-Restart-Triggers = [
      "${config.xdg.configFile."waybar/config".source}"
      "${config.xdg.configFile."waybar/style.css".source}"
    ];
  };

  systemd.user.services.swaybg = {
    Unit = { Description = "Wallpaper"; PartOf = [ "graphical-session.target" ]; After = [ "graphical-session.target" ]; };
    Service = { ExecStart = "${lib.getExe pkgs.swaybg} -m fill -i ${wallpaper}"; Restart = "on-failure"; };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = [
    # dm-popup TITLE CMD...: CMD in a small floating terminal (niri.kdl's
    # "popup: " window rule)
    (pkgs.writeShellScriptBin "dm-popup" ''
      title=$1; shift
      exec ptyxis --new-window -T "popup: $title" -x "$(printf '%q ' "$@")"
    '')
    (pkgs.writeShellScriptBin "dm-power-menu" ''
      choice=$(printf '%s\n' Lock Suspend "Log out" Restart "Shut down" |
        fuzzel --dmenu --prompt "Power: " --lines 5) || exit 0
      case $choice in
        Lock) swaylock -f ;;
        Suspend) systemctl suspend ;;
        "Log out") niri msg action quit --skip-confirmation ;;
        Restart) systemctl reboot ;;
        "Shut down") systemctl poweroff ;;
      esac
    '')
  ];
}
