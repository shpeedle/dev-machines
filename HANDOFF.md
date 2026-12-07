# Handoff: AI agent sandbox (branch `worktree-ai-config`)

Temporary notes for a Claude session on the test laptop. Delete this file
before merging to `main`.

## Goal

`claude`, `codex` and `opencode` always start inside bubblewrap on
dev-machines. Inside the sandbox:

- The project (the git repo) is writable.
- The agent's own login folders are writable.
- The rest of home is a throwaway overlay: writes there are thrown away when
  the agent exits.
- Secrets and other agents' logins are hidden.
- There's no `/run/user` (no D-Bus, Wayland or Podman) and no system bus.
- `.git/hooks` and `.git/config` are read-only.
- There's no way to gain privileges (sudo).
- Network, nix builds and ssh-agent still work.

Two environment variables change this:

- `DM_SANDBOX_GH=1` lets the gh login in.
- `DM_NO_SANDBOX=1` skips the sandbox.

The Dux Shell bar shows a shield while agents run:

- "AI N" when all of them are sandboxed.
- A red "N AI not sandboxed" when any of them isn't.
- Hidden when none are running.

dm-ai also got opencode as a third agent.

Decisions the user made:

- The rest of home is "read-only", built as a throwaway overlay so caches
  still work.
- The gh token is hidden by default.
- bubblewrap rather than Podman.

The reasoning is in the "AI agents sandboxed" row of `docs/decisions.md`.

## Files (commit 200cdfa)

- `nix/pkgs/dm-sandbox/dm-sandbox.sh`: the wrapper. `dm-sandbox <cmd>` runs a
  command in the sandbox. `dm-sandbox --status` prints `<sandboxed> <open>`
  agent counts, which it gets by comparing mount namespaces in `/proc`.
- `nix/modules/sandbox.nix`:
  - Builds `dm-sandbox`.
  - An overlay replaces the `claude`, `codex` and `opencode` binaries with
    wrappers.
  - Sets the sysctl `dev.tty.legacy_tiocsti=0`.
  - Installs the bar plugin into `/etc/xdg/quickshell/dms-plugins/aiSandbox`.
- `nix/pkgs/dm-sandbox/bar-plugin/`: the Dux Shell plugin.
  - `AiSandboxWidget.qml` polls `dm-sandbox --status` every 3 s.
  - `AiSandboxPlace.qml` adds the widget to the bar once, before
    `notificationButton`.
- `nix/home/niri.nix`: switches the plugin on once, by writing
  `~/.config/dms/plugin_settings.json` `.aiSandbox.enabled = true`.
- dm-ai's opencode support:
  - `nix/pkgs/dm-ai/dm-ai.sh`
  - `nix/pkgs/dm-ai/opencode.json`
  - `nix/modules/ai.nix`
  - `nix/pkgs/dm-ai/context.md`
- Docs:
  - `docs/decisions.md`
  - `docs/hotkeys/shell.md`
  - `docs/hotkeys/niri.md`

## What's tested

A NixOS VM test checked these (on the dev box; the host is Ubuntu, whose
AppArmor blocks bwrap):

- Secrets are hidden.
- Home writes are thrown away.
- Project writes and `git commit` are kept.
- Hooks and `.git/config` can't be changed.
- sudo is blocked.
- The agent's login file is kept.
- `DM_NO_SANDBOX` works.
- `nix-build` works inside the sandbox.
- `--status` gives the right counts.

The VM test is reproduced at the bottom of this file.

Not tested yet: real agents, and the QML plugin on a real desktop.

## Current bug (first thing to fix)

On the test laptop, every `claude` start fails:

```
bwrap: Can't make overlay mount on (null) with options upperdir=/tmp-overlay-upper-0,workdir=/tmp-overlay-work-0,lowerdir=/proc/self/fd/8,userxattr: Invalid argument
```

This comes from `--overlay-src "$h" --tmp-overlay "$h"` in `dm-sandbox.sh`.
It worked in the VM test, where home was on plain ext4. Something on the
laptop makes the kernel refuse an unprivileged overlay over home. Possible
causes:

- The filesystem home is on (btrfs subvolume, LUKS, something else).
- tmpfs user xattrs for the upper directory.
- The kernel version.

Things to run first:

```sh
uname -r
findmnt -T ~                      # filesystem and options under home
findmnt -T /tmp
# isolate: overlay over home vs. over a fresh dir
bwrap --ro-bind / / --dev /dev --proc /proc --overlay-src ~ --tmp-overlay ~ true; echo $?
mkdir -p /tmp/lo && bwrap --ro-bind / / --dev /dev --proc /proc --overlay-src /tmp/lo --tmp-overlay /tmp/lo true; echo $?
sudo dmesg | grep -i overlay | tail   # the kernel usually says why
```

If overlay over home can't work on some machines, keep the design and add a
fallback in `dm-sandbox.sh`: probe once, and if the overlay fails, use a
read-only home with tmpfs over the usual caches. Without this, agents can't
start at all on such machines.

While the bug is open, run Claude here with `DM_NO_SANDBOX=1 claude`.

## Laptop setup

The laptop's `/etc/nixos/flake.nix` follows
`github:shpeedle/dev-machines/worktree-ai-config`. Nix kept resolving the
branch to an old commit, so pin the commit after each push:

```sh
sudo nix flake lock --flake /etc/nixos --override-input dev-machines github:shpeedle/dev-machines/<full-commit-sha>
jq -r '.nodes."dev-machines".locked.rev' /etc/nixos/flake.lock
sudo nixos-rebuild switch --flake /etc/nixos
```

Log out and back in for bar plugin changes.

To work on the code:

```sh
git clone -b worktree-ai-config https://github.com/shpeedle/dev-machines
```

Commit and push from there, then pin and rebuild as above.

When done, put the laptop back: point `/etc/nixos/flake.nix` at
`dev-machines/stable` and run `sudo nix flake update --flake /etc/nixos`.

## Checklist after the fix

1. In a git repo, `claude` starts. Log in through the printed URL (no browser
   inside the sandbox) and check the login survives a restart.
2. Inside the agent:
   - `cat ~/.ssh/*` and `ls ~/.config/gh` show nothing.
   - `sudo true` fails.
   - Edits, `git commit`, `nix build` and a dev shell work.
   - `git push` works over ssh-agent. With HTTPS and gh it needs
     `DM_SANDBOX_GH=1`.
3. The bar shield:
   - It appears within about 3 s with "AI 1" and disappears after the agent
     exits.
   - `DM_NO_SANDBOX=1 claude` turns it red.
   - `dm-sandbox --status` prints the counts.
4. Claude Code's own `/sandbox` works nested inside ours.
5. `DM_AI_AGENT=opencode dm-ai "install tailscale"` works through to
   `dm-apply`. Also try codex and claude.

## VM test (reproduce the sandbox without the laptop)

Save these two files next to each other, set `repo` to the clone's path, and
run `nix build --impure -f sbx-test.nix -L`. The results are in the log
lines from `print`.

`sbx-test.nix`:

```nix
let
  repo = /path/to/dev-machines;
  flake = builtins.getFlake (toString repo);
  pkgs = flake.inputs.nixpkgs.legacyPackages.x86_64-linux;
in
pkgs.testers.runNixOSTest {
  name = "dm-sandbox";
  node.pkgsReadOnly = false;
  nodes.m = { pkgs, lib, ... }: {
    imports = [
      (repo + "/nix/modules/sandbox.nix")
      { options.devMachines.desktops.niri = lib.mkOption { default = false; }; }
    ];
    users.users.u = { isNormalUser = true; extraGroups = [ "wheel" ]; };
    security.sudo.wheelNeedsPassword = false; # sudo works outside: prove it doesn't inside
    # A stand-in claude that runs its arguments, and a codex that just sleeps
    environment.systemPackages = [ pkgs.git (pkgs.writeShellScriptBin "claude" ''exec "$@"'')
      (pkgs.writeCBin "codex" "#include <unistd.h>\nint main(void){sleep(60);return 0;}\n") ];
    environment.etc."probe.sh".source = ./probe.sh;
  };
  testScript = ''
    m.wait_for_unit("multi-user.target")
    def u(cmd):
        return m.succeed(f"su - u -c {repr(cmd)}")
    u("mkdir -p ~/.ssh ~/.config/gh ~/.codex ~/proj && echo key > ~/.ssh/id && echo tok > ~/.config/gh/hosts.yml && echo cdx > ~/.codex/auth.json && echo orig > ~/notes")
    u("cd ~/proj && git init -q && git config --global user.email a@b && git config --global user.name a")
    print(m.execute("su - u -c 'cd ~/proj && dm-sandbox claude bash /etc/probe.sh' 2>&1")[1])
    print(m.execute("su - u -c 'cd ~/proj && dm-sandbox claude sh -c \"echo x > .git/hooks/pre-commit; git config core.hooksPath x; echo y > f2; git add f2 && git commit -qm t && echo commit ok\"' 2>&1")[1])
    print(u("echo notes=$(cat ~/notes) file=$(cat ~/proj/file) claude.json=$(cat ~/.claude.json); ls ~/proj/.git/hooks/pre-commit 2>&1; git -C ~/proj config core.hooksPath || echo hooksPath-unset"))
    print("status none:", u("dm-sandbox --status"))
    run = "systemd-run --uid=u -p WorkingDirectory=/home/u/proj -E HOME=/home/u -E PATH=/run/current-system/sw/bin "
    m.succeed(run + "dm-sandbox codex 60"); m.sleep(2)
    print("status 1 sandboxed:", u("dm-sandbox --status"))
    m.succeed(run + "codex 60"); m.sleep(2)
    print("status +1 open:", u("dm-sandbox --status"))
  '';
}
```

`probe.sh`:

```sh
echo "DM_SANDBOXED=$DM_SANDBOXED"
cat ~/.ssh/id 2>&1 | head -1
ls -A ~/.config/gh ~/.codex 2>&1
echo new > ~/notes && echo "home write ok: $(cat ~/notes)"
echo hi > file && echo "project write ok"
echo "run/user entries: $(ls -A /run/user/"$(id -u)" | wc -l)"
sudo -n true 2>&1 | head -1
echo '{"a":1}' > ~/.claude.json && echo "claude own ok"
```

Expected results:

- The ssh key and the gh and codex files are hidden.
- The home write succeeds inside but `~/notes` is still `orig` afterwards.
- The project write is kept.
- sudo fails with "no new privileges".
- The hook and `core.hooksPath` writes are refused, but the commit goes
  through.
- `--status` prints `0 0`, then `1 0`, then `1 1`.
