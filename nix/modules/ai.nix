# AI agents on installer machines:
#
# - What this computer is, for any agent started anywhere on it
#   (nix/pkgs/dm-ai/context.md, in /etc/dev-machines/AGENTS.md): Claude Code
#   loads it system-wide from /etc/claude-code/CLAUDE.md; Codex and opencode
#   only read a file in the home folder, which links to it unless the user
#   has their own.
# - dm-ai: change the computer in plain words. The agent edits a copy of
#   /etc/nixos with instructions on how it's laid out
#   (nix/pkgs/dm-ai/AGENTS.md) and checks that it builds; the user sees the
#   diff, and dm-apply rebuilds with it. Claude Code, Codex or opencode, all
#   sandboxed (sandbox.nix).
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines;
  context = ../pkgs/dm-ai/context.md;
  guide = pkgs.replaceVars ../pkgs/dm-ai/AGENTS.md { modules = "${./.}"; };
  dm-ai = pkgs.writeShellApplication {
    name = "dm-ai";
    # Also on the agent's PATH: it builds and compares with these
    runtimeInputs = with pkgs; [ git gnutar coreutils nvd ];
    text = builtins.replaceStrings
      [ "@guide@" "@claudeSettings@" "@opencodeConfig@" ]
      [ "${guide}" "${../pkgs/dm-ai/claude-settings.json}" "${../pkgs/dm-ai/opencode.json}" ]
      (builtins.readFile ../pkgs/dm-ai/dm-ai.sh);
  };
  # Per-user instruction files of the agents picked as tools
  homeFiles = lib.optional (lib.elem "codex" cfg.tools) ".codex/AGENTS.md"
    ++ lib.optional (lib.elem "opencode" cfg.tools) ".config/opencode/AGENTS.md";
in
lib.mkIf cfg.settingsApp (lib.mkMerge [
  {
    environment.etc = {
      "dev-machines/AGENTS.md".source = context;
      "dev-machines/hotkeys".source = ../../docs/hotkeys;
      "claude-code/CLAUDE.md".source = context;
    };

    # Created once, like ~/.zshrc: a link that stays current with each
    # release; a file of the user's own replaces it for good
    # (a home-manager module: lib.hm only exists in those)
    home-manager.users.${cfg.user.name} = { lib, ... }: {
      home.activation.agentContext = lib.mkIf (homeFiles != [ ])
        (lib.hm.dag.entryAfter [ "writeBoundary" ] (lib.concatMapStrings (f: ''
          if [ ! -e "$HOME/${f}" ] && [ ! -L "$HOME/${f}" ]; then
            run mkdir -p "$(dirname "$HOME/${f}")"
            run ln -s /etc/dev-machines/AGENTS.md "$HOME/${f}"
          fi
        '') homeFiles));
    };
  }

  # dm-ai rebuilds through dm-apply, which comes with the Dev Machines app
  (lib.mkIf cfg.desktops.niri {
    environment.systemPackages = [ dm-ai ];
  })
])
