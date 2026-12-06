# Releases

Installed machines don't follow `main`. Their `/etc/nixos/flake.nix`
follows the **`stable`** branch, which only moves when a version is
released, so work in progress on `main` never reaches them. `dm-update` on
a machine moves it to the newest release.

## Version numbers

`VERSION` holds `MAJOR.MINOR.PATCH`; each release is a git tag `v<VERSION>`.

| Bump | When | Example |
|---|---|---|
| PATCH | fixes, package updates (`nix flake update`) | 1.0.0 → 1.0.1 |
| MINOR | new tools, apps, settings or features; nothing to do on machines | 1.0.1 → 1.1.0 |
| MAJOR | something a machine's owner must know or do: a new NixOS release (26.11 → 27.05), a setting removed, a desktop swapped | 1.1.0 → 2.0.0 |

A machine shows its version in `/etc/dev-machines-version` and in the boot
menu (`dev-machines-1.1.0-26.11...`), so a rollback shows which release
each entry is. The installer ISO is named after it too.

## Releasing

1. On `main`: set `VERSION`, and add a `## <version>` section to the top of
   `CHANGELOG.md` saying what changed for someone using a machine.
   Commit, push, and wait for CI.
2. Install or `dm-update` a test machine from `main` (or the VM:
   `nix/installer/test-vm.sh`) and use it for a bit.
3. `nix/release.sh`: checks that `main` is clean and pushed, that CI passed
   on this commit and that the changelog has the version, then tags the
   commit, fast-forwards `stable` to it and publishes a GitHub release with
   the changelog section. Needs `gh` signed in.
4. GitHub Actions (`.github/workflows/iso.yml`) then builds the installer
   ISO and attaches it and `SHA256SUMS` to the release, in about 20
   minutes: `gh run list --workflow iso`. If it fails, fix it and run it
   again for that tag: `gh workflow run iso -f tag=v<version>`.

A broken release is fixed forward: fix on `main`, release the next PATCH.
Machines that already took the bad one roll back from the boot menu until
then. `stable` only ever fast-forwards.
