# This computer: NixOS set up by dev-machines

This is a NixOS computer set up by the dev-machines installer
(https://github.com/shpeedle/dev-machines). Its version is in
`/etc/dev-machines-version`. Desktop: niri (scrolling tiling) with Dux
Shell. Shell: zsh with Starship, tmux, and modern CLI tools (rg, fd, eza,
bat, zoxide, lazygit, delta).

## Changing the computer

The system is declared in `/etc/nixos` and rebuilt from it; every rebuild
is a boot-menu entry to go back to. Never install or change system
software imperatively: no `nix-env -i`, `nix profile install`, `apt`, or
`curl | sh` installers, and don't edit files under `/etc` that Nix
manages. Instead, tell the user (or run, if they ask) one of these:

| To | Use |
|---|---|
| Add or remove desktop apps (Chrome, Slack, Spotify, ...) | `dm-apps` lists them; `dm-apps add slack`, `dm-apps rm slack`; or Get Apps (Super+Shift+A) |
| Add or remove tools, change the theme | the Dev Machines app |
| Anything else (a package, a service, a setting) | `dm-ai "<the change>"`: an agent edits a copy of the config, checks it builds, and the user reviews the diff before it's applied |
| Update to the newest dev-machines release | `dm-update` |
| Undo a bad change or update | pick the previous entry in the boot menu |

The config: `/etc/nixos/settings.json` holds the dev-machines settings
(tools, theme, time zone, ...); `/etc/nixos/configuration.nix` takes any
other NixOS option. Both are owned by root; changes take effect with a
rebuild. If you're running inside `dm-ai` (a copy of `/etc/nixos` with its
own AGENTS.md), follow that file's instructions.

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
