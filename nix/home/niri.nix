# niri's config (nix/home/niri.kdl), with the window border in the accent color.
{ lib, pkgs, osConfig, ... }:
let
  theme = osConfig.devMachines.theme;
  # devMachines.theme.accent -> Dux Shell's theme name
  duxTheme = { teal = "cyan"; yellow = "amber"; }.${theme.accent} or theme.accent;
  mode = if theme.dark then "dark" else "light";
  jq = lib.getExe pkgs.jq;
  accentColor = (import ./accent-colors.nix).${theme.accent};
  dux = osConfig.devMachines.desktopShell == "dux";
in
lib.mkIf osConfig.devMachines.desktops.niri {
  # Dark style and accent color for GTK apps (Files, Get Apps, ...), which
  # read GNOME's settings through the desktop portal.
  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = if theme.dark then "prefer-dark" else "default";
    accent-color = theme.accent;
  };

  xdg.configFile = {
    "niri/config.kdl".text =
      builtins.replaceStrings [ "@accent@" "@getApps@" "@shellKeys@" ] [
        accentColor
        # Super+Shift+A: Get Apps, on installer machines (nix/modules/settings-app.nix)
        (if osConfig.devMachines.settingsApp
         then ''Mod+Shift+A hotkey-overlay-title="Get Apps" { spawn "dev-machines-apps"; }''
         else "")
        # The launcher, clipboard, lock, volume ... keys of the chosen shell
        (builtins.readFile (if dux then ./niri-dux.kdl else ./niri-simple.kdl))
      ] (builtins.readFile ./niri.kdl);
  } // lib.optionalAttrs dux {
    # Dux Shell's full-screen first-run wizard ("Welcome to Dux Modular
    # Shell") and its "what's new" popup after updates: skipped, since
    # dev-machines sets the shell up already. They show only while these
    # markers are missing. The popup's marker is per release line (2.1, ...).
    # force: replace the empty marker the shell made itself on machines
    # that already showed them.
    "dms/.firstlaunch" = { text = ""; force = true; };
    "dms/.changelog-${lib.versions.majorMinor osConfig.programs.dux-shell.package.version}" = {
      text = "";
      force = true;
    };
  };

  # Dux Shell's theme (from devMachines.theme), light/dark mode, wallpaper,
  # NixOS launcher logo and dock-in-overview, written into its own files at
  # each rebuild and at boot, so they're in place before it starts (no IPC
  # race with its own startup, no flash of its defaults). It reloads both
  # files when they change. Done once per theme (marker), so a theme or
  # wallpaper picked later in Dux Shell stays until devMachines.theme
  # changes; the dock option once per user.
  home.activation.duxDefaults = lib.mkIf dux (lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="$HOME/.config/dms/settings.json"
    session="$HOME/.local/state/dms/session.json"
    marks="$HOME/.local/state/dev-machines"
    themeMark="$marks/dux-theme-${duxTheme}-${mode}"
    dockMark="$marks/dms-dock-overview"
    run mkdir -p "$(dirname "$settings")" "$(dirname "$session")" "$marks"
    # edit FILE JQ-ARGS...: apply a jq filter to a JSON file, creating it
    edit() {
      local file=$1; shift
      [ -s "$file" ] || echo '{}' > "$file"
      ${jq} "$@" "$file" > "$file.tmp" && mv "$file.tmp" "$file"
    }
    if [ ! -e "$themeMark" ] && [[ ! -v DRY_RUN ]]; then
      edit "$settings" --arg t ${duxTheme} '.currentThemeName = $t | .launcherLogoMode = "os"'
      edit "$session" --argjson light ${lib.boolToString (!theme.dark)} \
        --arg wp /run/current-system/sw/share/backgrounds/dev-machines/wallpaper.png \
        '.isLightMode = $light | .wallpaperPath = $wp'
      rm -f "$marks"/dux-theme-* && touch "$themeMark"
    fi
    if [ ! -e "$dockMark" ] && [[ ! -v DRY_RUN ]]; then
      edit "$settings" '.dockConfigs = (.dockConfigs // []
        | if length == 0 then [{id: "dock", name: "Dock"}] else . end
        | .[0].openOnOverview = true)'
      touch "$dockMark"
    fi
  '');
}
