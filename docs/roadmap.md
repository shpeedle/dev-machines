# Roadmap

Ideas for later, not commitments. When one is done, move the reasoning to
[decisions.md](decisions.md) and drop it here.

## Faster NixOS installs

1. **Measured 2026-12-05** (closure on disk / download from
   cache.nixos.org, no extra tools): GNOME + niri 8.1 GB / 2.6 GB; GNOME
   only 7.6 / 2.5; niri only 6.3 / 2.0. GNOME's core apps (Maps, Weather,
   ...) are ~350 MiB on disk, Maps 6 MiB. Other big items: Firefox with
   onnxruntime/OpenVINO (~600 MiB), Mesa + LLVM (~800 MiB), webkitgtk (two
   copies). niri-only still carries gnome-shell through GDM. Speech voices
   (553 MiB download) are now off, and GNOME is gone (niri only).
2. **Carry the desktop's packages on the ISO.** `nixos-install` would copy
   them from the USB stick instead of downloading them. Speeds up every part
   of the install, at the cost of a bigger ISO.

## Small fixes

- **Super again doesn't close the launcher** (reported 2026-12-09 on the
  test laptop). The launcher keys run `pkill -x fuzzel || fuzzel`
  (`nix/home/niri.kdl`), but a second Super tap leaves fuzzel open. To
  check: does Super+Space close it (then it's keyd's tap while fuzzel holds
  the keyboard), does niri see the key at all while fuzzel is open
  (`wev`, niri's debug log), and is the process named `fuzzel` (`pgrep -a
  fuzzel`). Esc closes it meanwhile.

## AI agents

`dm` and its agent instructions (`nix/pkgs/dm/AGENTS.md`) cover settings,
apps, tools and updates. Three ideas from earlier branches, written before
`dm` and kept as tags (the code won't merge as it is, but the designs hold):

1. **Agents in a sandbox** (tag `archive/worktree-ai-config`,
   `nix/modules/sandbox.nix`, `nix/pkgs/dm-sandbox/`, `HANDOFF.md`):
   `claude`, `codex` and `opencode` start in bubblewrap with the project
   writable, the rest of home a throwaway overlay, secrets and other
   agents' logins hidden, no sudo, D-Bus or container sockets, and
   `.git/hooks` read-only. Its bar shield was a Dux Shell plugin; it would
   be a waybar module now.
2. **Any change to the system, with undo** (tag `archive/ai-nixos`,
   `nix/pkgs/dm-nixos/`): the agent edits its own copy of `/etc/nixos`,
   builds it without root, and applies it after the person's password;
   each change is a commit in `/etc/nixos`, and `undo` reverts the last.
   For what `dm`'s settings can't reach.
3. **Agent instructions in every folder** (also `archive/ai-nixos`):
   Claude Code gets the dm skill anywhere, but Codex and opencode only read
   `AGENTS.md` when started in `/etc/nixos`. Link `~/.codex/AGENTS.md` and
   `~/.config/opencode/AGENTS.md` to it unless the person has their own.

## News and stocks ticker

A thin bar under the top bar scrolling headlines (RSS) and stock prices
(Yahoo's chart endpoint, no key but unofficial). Tried as a waybar module
in commit 80f0732 (`nix/pkgs/ticker/dm-ticker.py`): it worked but scrolled
a character at a time and couldn't pause or open links. Next try: a small
GTK 4 window on gtk4-layer-shell (Python, PyGObject) for smooth scrolling,
pause on hover and click to open the article or quote.

## Stronger testing

CI builds a whole installer-style machine (`nix/hosts/ci`) on every push.
Next:

1. **Installer test in CI:** boot the test ISO in QEMU on the runner, run
   `dm-install --answers`, boot the installed disk and check that the
   greeter starts and `dm-update` works. NixOS's test framework
   (`nixosTest`) can drive the VM and take screenshots.
2. **Release builds:** build the ISO for each `v*` tag in CI, so the USB
   stick matches the release exactly.
3. **Hardware checklist** for each release on real machines: Wi-Fi, sound,
   sleep and wake, lid, external monitor, Bluetooth, disk password, NVIDIA.

## Updates for a team

An organization could run its own fork with its own `stable` branch and
push updates to every machine: `system.autoUpgrade` with a deadline
(install at the next reboot, or overnight), a minimum version machines must
reach, and a way to see which machines are on which version. Today every
machine updates only when its owner runs `dm-update`.
