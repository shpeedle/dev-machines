# AI agents on installer machines:
#
# - What this computer is and how it changes, for any agent started anywhere
#   on it (nix/pkgs/dm-nixos/context.md, in /etc/dev-machines/AGENTS.md):
#   Claude Code loads it system-wide from /etc/claude-code/CLAUDE.md; Codex
#   and opencode only read a file in the home folder, which links to it
#   unless the user has their own.
# - dm-nixos: the agent (or the user) edits a copy of /etc/nixos it owns,
#   with a guide to how it's laid out (nix/pkgs/dm-nixos/guide.md), builds
#   it without root, and applies it through dm-apply after the user's
#   password. Every change is a commit in /etc/nixos and a boot entry.
{ config, lib, pkgs, ... }:
let
  cfg = config.devMachines;
  context = ../pkgs/dm-nixos/context.md;
  guide = pkgs.replaceVars ../pkgs/dm-nixos/guide.md { modules = "${./.}"; };
  # dm-apply --patch as root; its own password prompt, asked every time
  # (dm-apply's is remembered for a few minutes, for Get Apps)
  helper = pkgs.writeShellApplication {
    name = "dm-nixos-apply";
    runtimeInputs = with pkgs; [ jq git util-linux coreutils ];
    text = ''set -- --patch "$@"'' + "\n" + builtins.readFile ../pkgs/settings-app/dm-apply.sh;
  };
  policy = pkgs.writeTextDir "share/polkit-1/actions/io.github.shpeedle.dm-nixos.policy" ''
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE policyconfig PUBLIC "-//freedesktop//DTD PolicyKit Policy Configuration 1.0//EN"
      "http://www.freedesktop.org/standards/PolicyKit/1/policyconfig.dtd">
    <policyconfig>
      <action id="io.github.shpeedle.dm-nixos">
        <description>Change this computer's configuration</description>
        <message>Enter your password to apply the change to this computer's configuration</message>
        <icon_name>system-software-install</icon_name>
        <defaults>
          <allow_any>auth_admin</allow_any>
          <allow_inactive>auth_admin</allow_inactive>
          <allow_active>auth_admin</allow_active>
        </defaults>
        <annotate key="org.freedesktop.policykit.exec.path">${helper}/bin/dm-nixos-apply</annotate>
      </action>
    </policyconfig>
  '';
  dm-nixos = pkgs.writeShellApplication {
    name = "dm-nixos";
    runtimeInputs = with pkgs; [ git gnutar coreutils jq nvd ];
    text = builtins.replaceStrings [ "@guide@" "@helper@" ]
      [ "${guide}" "${helper}/bin/dm-nixos-apply" ]
      (builtins.readFile ../pkgs/dm-nixos/dm-nixos.sh);
  };
  # Per-user instruction files of the agents picked as tools
  homeFiles = lib.optional (lib.elem "codex" cfg.tools) ".codex/AGENTS.md"
    ++ lib.optional (lib.elem "opencode" cfg.tools) ".config/opencode/AGENTS.md";
in
lib.mkIf cfg.settingsApp {
  environment.systemPackages = [ dm-nixos policy ];
  # pkexec, for the password dialog (also turned on by settings-app.nix)
  security.polkit.enablePkexecWrapper = true;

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
