# AI agents know this computer: a Claude Code skill (loaded whenever the
# person asks about the machine, in any folder) with dm's instructions
# (nix/pkgs/dm/AGENTS.md, also in /etc/nixos for agents started there).
# Installer machines only, where dm exists (nix/modules/dm.nix).
{ lib, osConfig, ... }:
lib.mkIf (osConfig.devMachines.settingsApp && osConfig.devMachines.desktops.niri) {
  home.file.".claude/skills/dev-machines/SKILL.md".text = ''
    ---
    name: dev-machines
    description: This computer's setup (dev-machines on NixOS with niri). Use when the person asks about or wants to change this machine: accent color, dark or light style, login screen, time zone, keyboard layout, installing or removing apps and tools, updating the system, the top bar, desktop keys, or why a change failed. Changes go through the `dm` command.
    ---

  '' + builtins.readFile ../pkgs/dm/AGENTS.md;
}
