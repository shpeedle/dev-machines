# dm-ai: change the computer in plain words with an AI agent (Claude Code
# or Codex, picked as tools). The agent edits a copy of /etc/nixos with
# instructions on how it's laid out (nix/pkgs/dm-ai/AGENTS.md) and checks
# that it builds; the user sees the diff, and dm-apply rebuilds with it.
# For machines set up by the installer, like the Dev Machines app.
{ config, lib, pkgs, ... }:
let
  guide = pkgs.replaceVars ../pkgs/dm-ai/AGENTS.md { modules = "${./.}"; };
  dm-ai = pkgs.writeShellApplication {
    name = "dm-ai";
    # Also on the agent's PATH: it builds and compares with these
    runtimeInputs = with pkgs; [ git gnutar coreutils nvd ];
    text = builtins.replaceStrings [ "@guide@" "@claudeSettings@" ] [ "${guide}" "${../pkgs/dm-ai/claude-settings.json}" ]
      (builtins.readFile ../pkgs/dm-ai/dm-ai.sh);
  };
in
lib.mkIf (config.devMachines.settingsApp && config.devMachines.desktops.niri) {
  environment.systemPackages = [ dm-ai ];
}
