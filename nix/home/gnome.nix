# GNOME and extension settings: the same values modules/desktop.sh sets with
# gsettings on Ubuntu. Applied on every `nixos-rebuild switch`, so a setting
# changed in a settings window reverts at the next rebuild unless it's
# changed here too.
{ lib, osConfig, ... }:
let
  inherit (lib.hm.gvariant) mkUint32;
  theme = osConfig.devMachines.theme;
  wallpaper = "file:///run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png";
in
lib.mkIf osConfig.devMachines.desktops.gnome {
  dconf.settings = {
    "org/gnome/shell" = {
      disable-user-extensions = false;
      enabled-extensions = [
        "paperwm@paperwm.github.com"
        "clipboard-indicator@tudmotu.com"
        "Vitals@CoreCoding.com"
        "caffeine@patapon.info"
        "just-perfection-desktop@just-perfection"
        "blur-my-shell@aunetx"
        "executor@raujonas.github.io"
        "appindicatorsupport@rgcjonas.gmail.com"
        "dash-to-dock@micxgx.gmail.com"
      ];
    };

    # PaperWM: new windows open at half the screen width, so two windows fill
    # the screen side by side. GNOME's workspace dots instead of PaperWM's
    # "Workspace N" name; focus-mode and open-position icons hidden (their
    # keys still work, see docs/hotkeys/paperwm.md).
    "org/gnome/shell/extensions/paperwm" = {
      winprops = [ ''{"wm_class":"*","preferredWidth":"50%"}'' ];
      show-workspace-indicator = false;
      show-focus-mode-icon = false;
      show-open-position-icon = false;
    };

    # Clipboard history on Super+Shift+V (Super+V is PaperWM's), 50 entries.
    "org/gnome/shell/extensions/clipboard-indicator" = {
      toggle-menu = [ "<Super><Shift>v" ];
      history-size = 50;
    };

    # Caffeine: icon always shown, toggle with Super+Alt+C (Super+Shift+C is PaperWM's).
    "org/gnome/shell/extensions/caffeine" = {
      show-indicator = "always";
      toggle-shortcut = [ "<Super><Alt>c" ];
    };

    # Super+Shift+S: screenshot an area and annotate it in Gradia (arrows,
    # text, highlights, blur). Plain Print is GNOME's own screenshot.
    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [ "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/gradia/" ];
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/gradia" = {
      name = "Screenshot and annotate (Gradia)";
      command = "gradia --screenshot";
      binding = "<Super><Shift>s";
    };

    # App tray icons on the left, so they can come and go without shifting
    # Vitals, Clipboard and the system menu on the right.
    "org/gnome/shell/extensions/appindicator" = {
      tray-pos = "left";
    };

    # Dock along the left edge, like the Ubuntu Dock.
    "org/gnome/shell/extensions/dash-to-dock" = {
      dock-position = "LEFT";
      extend-height = true;
      dock-fixed = true;
      autohide = true;
      intellihide = true;
      intellihide-mode = "ALL_WINDOWS";
    };

    # Style and accent color from devMachines.theme, and the mountain photo
    # wallpaper on the desktop and lock screen, as on Ubuntu. niri's Dux
    # Shell uses the same theme and wallpaper (nix/modules/niri.nix).
    "org/gnome/desktop/interface" = {
      color-scheme = if theme.dark then "prefer-dark" else "default";
      accent-color = theme.accent;
    };
    "org/gnome/desktop/background" = {
      picture-uri = wallpaper;
      picture-uri-dark = wallpaper;
      picture-options = "zoom";
    };
    "org/gnome/desktop/screensaver" = {
      picture-uri = wallpaper;
    };

    # Vitals: the sensors shown in the top bar (as picked on Ubuntu), GPU included.
    "org/gnome/shell/extensions/vitals" = {
      show-gpu = true;
      hot-sensors = [
        "_system_load_1m_"
        "_memory_usage_"
        "_memory_free_"
        "_processor_usage_"
        "_gpu#1_memory_free_"
      ];
    };

    # Screen blanks after 10 minutes idle (Caffeine overrides it on demand).
    "org/gnome/desktop/session" = {
      idle-delay = mkUint32 600;
    };
  };
}
