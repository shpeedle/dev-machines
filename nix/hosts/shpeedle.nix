# shpeedle's own choices, shared by the desktop and the laptop. A friend's
# machine sets its own devMachines values instead (the installer writes them
# to /etc/nixos/settings.json).
{ pkgs, ... }:
{
  devMachines = {
    user = { name = "shpeedle"; fullName = "shpeedle"; };
    timeZone = "America/Denver";
    # This repo's own machines keep their global toolchains (apps.dev) and
    # skip the installer's project-shell setup and editor
    projectShells = false;
    editor = "none";
    apps = {
      dev = true;
      devGui = true;
      cloud = true;
      gaming = true;
      chat = true;
      media = true;
      browsers = [ "firefox" "chrome" "chromium" "brave" ];
    };
    theme = { accent = "blue"; dark = true; };
    settingsApp = false; # configured from this repo, not /etc/nixos/settings.json
  };

  # Extras on top of the app groups
  environment.systemPackages = [ pkgs.terraform ];
}
