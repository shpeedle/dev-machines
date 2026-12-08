# The desktop around niri: a few small tools that each do one job, each with
# one config here.
#   waybar    top bar
#   fuzzel    app launcher, clipboard history and power menu (Super+Space,
#             Super+Shift+V, Super+Shift+Q)
#   mako      notifications
#   swaylock  lock screen; swayidle locks after 10 minutes idle
#   swaybg    wallpaper
# Their keys are in nix/home/niri.kdl.
{ lib, pkgs, osConfig, ... }:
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
      modules-right = [ "custom/status" "idle_inhibitor" "wireplumber" "network" "battery" "tray" "custom/power" ];

      "niri/window" = { max-length = 60; };
      clock = { format = "{:%a %b %-d  %H:%M}"; tooltip-format = "<tt>{calendar}</tt>"; };
      # Like GNOME's Executor: whatever ~/.local/bin/bar-status prints,
      # refreshed every 30 seconds. No script, nothing shown.
      "custom/status" = {
        exec = "test -x ~/.local/bin/bar-status && ~/.local/bin/bar-status";
        interval = 30;
        escape = true;
      };
      # Caffeine: click to keep the screen awake
      idle_inhibitor = { format = "{icon}"; format-icons = { activated = "☕"; deactivated = "☾"; }; };
      wireplumber = { format = "vol {volume}%"; format-muted = "muted"; on-click = "pavucontrol"; };
      network = {
        format-wifi = "{essid}";
        format-ethernet = "wired";
        format-disconnected = "offline";
        on-click = "nm-connection-editor";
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
      #window, #clock, #custom-status, #idle_inhibitor, #wireplumber, #network, #battery, #tray, #custom-power {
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

  # Password prompts for apps (Get Apps, GNOME Software)
  services.polkit-gnome.enable = true;

  systemd.user.services.swaybg = {
    Unit = { Description = "Wallpaper"; PartOf = [ "graphical-session.target" ]; After = [ "graphical-session.target" ]; };
    Service = { ExecStart = "${lib.getExe pkgs.swaybg} -m fill -i ${wallpaper}"; Restart = "on-failure"; };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  home.packages = [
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
