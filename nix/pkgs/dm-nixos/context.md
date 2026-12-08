# This computer: NixOS set up by dev-machines

This is a NixOS computer set up by the dev-machines installer
(https://github.com/shpeedle/dev-machines). Its version is in
`/etc/dev-machines-version`. Desktop: niri (scrolling tiling) with Dux
Shell. Shell: zsh with Starship, tmux, and modern CLI tools (rg, fd, eza,
bat, zoxide, lazygit, delta).

## Changing the computer

The system is declared in `/etc/nixos` and rebuilt from it; every rebuild
is a boot-menu entry to go back to. Never install or change system
software imperatively: no `nix-env -i`, `nix profile install`, `apt`,
`curl | sh` installers or `sudo`, and don't edit `/etc/nixos` or other
files under `/etc` directly.

To change anything about the computer (install a program, turn on a
service, change a setting), use `dm-nixos`:

1. `dm-nixos edit`: makes a copy of `/etc/nixos` you can edit and prints
   how the config is laid out. Read that before editing.
2. `dm-nixos check`: builds the copy without root and shows what changes.
3. Tell the user what will change and ask; when they agree,
   `dm-nixos apply "<short description>"`: they enter their password,
   the computer switches, and a failed switch is undone by itself.
4. `dm-nixos undo` reverts the last applied change.

Shortcuts for the user, which use the same config:

| To | Use |
|---|---|
| Add or remove desktop apps (Chrome, Slack, Spotify, ...) | `dm-apps add slack`, `dm-apps rm slack`, or Get Apps (Super+Shift+A) |
| Add or remove tools, change the theme | the Dev Machines app |
| Update to the newest dev-machines release | `dm-update` |
| Go back to an earlier version | the boot menu |

## Programs and projects

- Compilers and runtimes (Python, Node, Go, Rust, C) are per project, not
  system-wide: `dm-devshell python` (node, go, rust, c) in a project folder
  writes a `flake.nix` and `.envrc`, and direnv loads the tools on `cd`.
  Edit that `flake.nix` to add a project's tools.
- `, <cmd>` runs any program once without installing it (`, cowsay hi`);
  a missing command says which package has it. `nix shell nixpkgs#<pkg>`
  gives a shell with it.
- Prebuilt Linux binaries (uv's Pythons, npm binaries, `~/.local/bin`)
  work through nix-ld.
- Containers: Podman, if picked as a tool (`podman`, `podman-compose`).
- Apps not in Get Apps: Flathub, through GNOME Software.
- Backups of the home folder: `ampm`.

## The user's own files

`~/.zshrc` and `~/.gitconfig` are the user's: they include the shared
dev-machines config and then hold personal settings (aliases, git name).
Edit below the include line; don't touch `~/.config/dev-machines/`, which
is rewritten on every rebuild.

Keyboard shortcuts and how-tos (niri windows and workspaces, zsh, tmux,
git): `/etc/dev-machines/hotkeys/` (`rg -i '<task words>'
/etc/dev-machines/hotkeys/`).
