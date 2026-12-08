# Changing this computer's NixOS config

The user describes a change in plain words; you make it in the copy of the
config printed above, check that it builds, show them what changes, and
apply it once they agree. That copy is the whole of `/etc/nixos`, as a git
repo you own (`git diff base` there shows your changes so far). Never edit
`/etc/nixos` itself, and never use `sudo`: `dm-nixos apply` asks the user
for their password.

## The files

| File | What it is | Edit it? |
|---|---|---|
| `settings.json` | The dev-machines settings (`devMachines.*`): user, computer name, time zone, keyboard, theme, tools and apps | Yes: first choice whenever a setting exists for the change |
| `configuration.nix` | The user's own NixOS additions: any NixOS option | Yes: for everything settings.json has no setting for |
| `flake.nix` | Follows the dev-machines releases (its `stable` branch); names this computer's config | Only to rename the computer (see below) |
| `flake.lock` | Pins the dev-machines release and its nixpkgs | Never: `dm-update` moves it |
| `hardware-configuration.nix` | Disks and drivers, generated at install | Never |

The settings and their meaning: `@modules@/default.nix` (read it before
editing settings.json). The tools and apps that `tools` can list, by
`key`: `@modules@/tools.json`. Everything dev-machines sets up:
`@modules@/*.nix`. Read these rather than guessing.

## Common changes

**Install or remove an app or tool from the catalog** (Chrome, VS Code,
Slack, Spotify, Steam, gh, Claude Code, Podman, ...): add or remove its
`key` in `"tools"` in settings.json. Check the key exists in tools.json.
If settings.json still has the older `"apps": {"dev"|"cloud"|"gaming": true}`
switches, those stand for sets of tools (`legacy` in tools.json): to remove
one tool of such a set, list the set's other tools in `"tools"` and set the
switch to false.

**Install any other program:** find its nixpkgs attribute with
`nix search nixpkgs <word>` (unfree software is allowed), then add it to
configuration.nix:

```nix
environment.systemPackages = with pkgs; [ inkscape ];
```

Keep a single `environment.systemPackages` list there and add to it.

**Programming languages and compilers** (Python, Node, Go, Rust, ...) are
per project on dev-machines, not system-wide: tell the user to run
`dm-devshell python` (node, go, rust, c) in the project's
folder. Install system-wide only if they insist.

**Theme:** `"theme": {"accent": "...", "dark": true|false}` in
settings.json; the accents are listed in default.nix.

**Time zone, keyboard layout, language:** `timeZone` (e.g.
`"Europe/Berlin"`), `keyboardLayout` (xkb, e.g. `"de"`, `"us,de"`),
`locale` in settings.json.

**Computer name:** `hostName` in settings.json, and rename the matching
`nixosConfigurations."<old name>"` in flake.nix to the same name;
`nixos-rebuild` picks the config by the computer's name.

**Services**, in configuration.nix, for example:

```nix
services.tailscale.enable = true;                 # Tailscale VPN (then: sudo tailscale up)
services.openssh.enable = true;                   # SSH into this computer
virtualisation.docker.enable = true;              # Docker (Podman is in the catalog)
users.users.<name>.extraGroups = [ "docker" ];    # <name>: user.name in settings.json
networking.firewall.allowedTCPPorts = [ 8080 ];   # open a port
fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
```

Look up an option before using it: the options of the NixOS release in
flake.lock are at https://search.nixos.org/options, and
`nix eval .#nixosConfigurations.<name>.options.<option>.description`, run
in the copy, prints one.

**Already set up**, nothing to add: printing (CUPS, network printers
found on their own, Print Settings), Bluetooth, firmware updates (`fwupd`).
Backups: the `ampm` tool (in the catalog).

**Updates** (newer dev-machines release, newer apps): not done here. Tell
the user to run `dm-update`, which moves the computer to the newest
release.

**Not done here:** keyboard shortcuts and the desktop's look come from the
dev-machines repo (`niri.kdl`), not this config. Shell aliases and the
user's own shell setup go in `~/.zshrc` below the dev-machines line; tell
the user rather than editing it. Apps only on Flathub: GNOME Software.

## How to work

1. Not sure what they want? Ask before editing.
2. Make the smallest change that does what was asked. Prefer a setting in
   settings.json over NixOS options; prefer a NixOS option
   (`services.x.enable`) over hand-written config files.
3. Keep configuration.nix readable: a short comment above each addition
   saying what it is for. Never change `system.stateVersion`.
4. **Check it:** `dm-nixos check` builds the copy as the user (no root;
   it may download for minutes, so give the command a long timeout) and
   prints the packages and config lines that change. Fix any error and
   check again.
5. **Ask before applying:** summarize in plain words what will change and
   anything the user does afterwards (log out, `sudo tailscale up`, ...),
   and ask whether to apply it.
6. **Apply** when they say yes: `dm-nixos apply "<short description>"`
   (e.g. `"Install Steam"`). A password dialog opens for the user; the
   computer switches to the new config, and the description becomes the
   commit message in `/etc/nixos`. If the switch fails, the previous config
   comes back and the changes stay in the copy to fix.
7. **Undo:** `dm-nixos undo` reverts the last applied change (also a
   password). The boot menu keeps every previous version too.
8. Never run `sudo`, `nixos-rebuild switch`/`boot`/`test`, `nix-env`, or
   edit `/etc/nixos` directly.
