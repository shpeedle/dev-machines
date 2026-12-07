# From handoff: overlay over home fixed (branch `worktree-ai-config`)

Notes from the session that worked through `HANDOFF.md`'s "Current bug".
Temporary, like `HANDOFF.md`: delete both before merging to `main`.

## The bug

Every sandboxed `claude` start on the laptop failed:

```
bwrap: Can't make overlay mount on (null) with options upperdir=/tmp-overlay-upper-0,workdir=/tmp-overlay-work-0,lowerdir=/proc/self/fd/8,userxattr: Invalid argument
```

## Cause

None of the causes `HANDOFF.md` guessed. Home is plain ext4 (`/dev/sda2`),
the same as in the VM. The kernel is 6.18.66 and bwrap is 0.13.1.

The cause is `~/.gvfs`, a dead FUSE mount (`fuse.gvfsd-fuse`, "Transport
endpoint is not connected") inside home. In a user namespace the kernel
refuses (EINVAL) an overlay whose lower folder has another mount under it.
Mounts inherited into the namespace are locked, and overlayfs won't clone a
layer that has locked mounts under it.

How it was narrowed down:

| Overlay over | Result |
|---|---|
| `~` | fails, same error |
| a fresh folder in `/tmp` | works |
| a fresh folder inside `~` | works |
| `~/repos`, `~/.config`, `~/.cache`, `~/.local` | works |
| a folder with a tmpfs mounted inside it (nested bwrap) | fails, same error |
| the same folder without the tmpfs (nested bwrap) | works |

The VM test passed because its home had no mounts inside it. Any machine
with a FUSE mount under home (gvfs, sshfs, rclone) hits this.

## Fix (`nix/pkgs/dm-sandbox/dm-sandbox.sh`)

The script reads `/proc/self/mountinfo`, decoding `\040` and `\134`, and
lists the mounts under `$HOME`.

- **No mounts under home:** a single `--overlay-src ~ --tmp-overlay ~`, as
  before. This is the path the VM test covers.
- **Mounts under home:** home becomes a tmpfs (`--perms 0700 --tmpfs ~`).
  Each top-level entry is then handled on its own:
  - A symlink is recreated (`--symlink`).
  - A folder without a mount in it gets its own throwaway overlay.
  - A folder that is a mount or holds one is read-only (`--ro-bind`).
  - A regular file up to 16 MB is copied in (`--file FD`, mode kept), so
    writes work and vanish. Bigger files, sockets and similar entries are
    read-only.
  - A mount that doesn't answer (the dead `~/.gvfs`) is left out.
  - New files at the top of home go to the tmpfs and vanish.

Secrets, the agent's own files and the project are layered on top as
before, so hiding, login persistence and project writes behave as they did.

The script runs under `set -euo pipefail` (writeShellApplication), so the
mountinfo loop uses `if` rather than `[[ … ]] && …`. The latter would make
the loop return 1 and kill the script.

Trade-offs of the per-entry path:
- Renaming a top-level folder fails (EBUSY), because each one is a mount.
- Files over 16 MB at the top of home are read-only rather than throwaway.

## Second bug fixed: ssh-agent socket behind a symlink

On the laptop, `SSH_AUTH_SOCK` is `~/.config/herdr/herdr.sock.agent`, a
symlink to `/run/user/1000/gcr/ssh`. bwrap can't mount onto a symlink, so
every start would have failed even with the overlay fix:

```
bwrap: Can't mount on symlink destination /home/shpeedle/.config/herdr/herdr.sock.agent
```

The script now binds `readlink -f "$SSH_AUTH_SOCK"`. The bind comes after
the tmpfs over `/run/user/UID`, so the socket shows through it, and the
symlink in home still resolves.

## Tested on the laptop

These checks used the built `dm-sandbox` with a stand-in `claude` (a
`writeShellScriptBin` in the nix store that runs its arguments). The test
was run with `env -u DM_NO_SANDBOX`, since this session had
`DM_NO_SANDBOX=1` set.

- `DM_SANDBOXED=1` is set.
- `~/.ssh` and `~/.codex` are empty inside, and `~/.claude` is visible.
- Writes to `~/.zshrc`, `~/.config/…` and a new file at the top of home
  work inside and are gone afterwards.
- `~/.gvfs` doesn't exist inside.
- A project write is kept, and `.git/hooks` is read-only.
- sudo fails with "no new privileges".
- `ssh-add -l` lists the key, and `nix eval` works.

Not tested yet:
- Real agents and the rest of the checklist in `HANDOFF.md`.
- The VM test rerun. It covers the no-mounts path, whose logic is
  unchanged.
- A VM test case with a mount under home.

## Docs

- `docs/decisions.md` ("AI agents sandboxed"): says why home falls back to
  a per-folder overlay.
- `HANDOFF.md`: "Current bug" is replaced by "Fixed: overlay over home".

## Next

1. Commit and push, pin the commit on the laptop and rebuild (`HANDOFF.md`,
   "Laptop setup").
2. Go through the checklist in `HANDOFF.md` with the real `claude`, `codex`
   and `opencode`.
3. Maybe add a mount under home to the VM test (for example a tmpfs at
   `/home/u/mnt`) to cover the per-entry path.
