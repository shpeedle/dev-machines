# AI agents run sandboxed: `claude`, `codex` and `opencode` start inside
# bubblewrap (nix/pkgs/dm-sandbox/dm-sandbox.sh), with the project writable,
# home a throwaway copy, secrets hidden and no way to gain privileges.
# DM_NO_SANDBOX=1 runs one without. `dm-sandbox <cmd>` sandboxes anything
# else the same way. Why: docs/decisions.md.
{ config, lib, pkgs, ... }:
let
  dm-sandbox = pkgs.writeShellApplication {
    name = "dm-sandbox";
    runtimeInputs = with pkgs; [ bubblewrap git coreutils ];
    text = builtins.readFile ../pkgs/dm-sandbox/dm-sandbox.sh;
  };
  # The package with its command replaced by one that starts it in the sandbox
  sandboxed = pkg: bin: pkgs.symlinkJoin {
    name = "${pkg.pname or pkg.name}-sandboxed";
    paths = [ pkg ];
    postBuild = ''
      rm "$out/bin/${bin}"
      printf '#!${pkgs.runtimeShell}\nexec ${dm-sandbox}/bin/dm-sandbox ${pkg}/bin/${bin} "$@"\n' >"$out/bin/${bin}"
      chmod +x "$out/bin/${bin}"
    '';
    inherit (pkg) meta;
  };
in
lib.mkMerge [ {
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = sandboxed prev.claude-code "claude";
      codex = sandboxed prev.codex "codex";
      opencode = sandboxed prev.opencode "opencode";
    })
  ];
  environment.systemPackages = [ dm-sandbox ];

  # A sandboxed program can't type into the terminal it runs in (TIOCSTI),
  # which would let it run commands in the user's shell after it exits
  boot.kernel.sysctl."dev.tty.legacy_tiocsti" = 0;
}

# The bar's shield while agents run (Dux Shell plugin, system-wide; switched
# on per user in nix/home/niri.nix)
(lib.mkIf config.devMachines.desktops.niri {
  environment.etc."xdg/quickshell/dms-plugins/aiSandbox".source = ../pkgs/dm-sandbox/bar-plugin;
})
]
