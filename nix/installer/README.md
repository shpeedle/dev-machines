# dev-machines installer (prototype)

A USB installer that sets up a computer with this repo's NixOS desktop:
niri with Dux Shell, and the tools you pick. It
detects the hardware, asks a few questions and installs; no NixOS
knowledge needed.

Prototype: it lives here while it's being tested, and moves to its own
repo for the first release.

## Make the USB stick

Each release has the image on its
[GitHub release page](https://github.com/shpeedle/dev-machines/releases/latest)
(GitHub Actions builds it for each release: `.github/workflows/iso.yml`). To build one from this tree:

```bash
nix build .#iso
# Copy it to ~/Downloads (replacing the last one) and drop the result link
cp --no-preserve=mode result/iso/*.iso ~/Downloads/ && rm result
```

`~/Downloads/dev-machines-installer-<version>.iso` (`VERSION`), about 1.8 GB.
For USB sticks you hand out, build it from a release tag
([docs/releasing.md](../../docs/releasing.md)).

Write it with balenaEtcher or GNOME Disks (Restore Disk Image). Boot the
computer from it with Secure Boot off.

## The installer

It starts by itself: a full-screen GNOME-style app (GTK 4 + libadwaita, in
the `cage` kiosk) that walks through Welcome, Internet (Wi-Fi list and
password), About you, Region, Look (live accent preview), Tools
(and Firefox), Disk, and a summary with an erase confirmation, then shows the
install's progress. Mouse or keyboard (Alt+N next, Alt+B back).

Behind it is the text wizard, `dm-install`: the app asks the questions,
then runs `dm-install --answers` and reads hardware from `dm-install
--detect`. The text wizard is the fallback for screens the app can't drive:
pick **Text installer** in the USB's boot menu, or press Ctrl+Alt+F2 and run
`sudo dm-install`.

| File | |
|---|---|
| `gui/dev-machines-installer.py` | the graphical installer |
| `gui/session.sh` | started by cage: keeps the installer on one screen when several are plugged in (an external monitor over a laptop's own screen, then the boot graphics card's, then the largest), sets the display scale on HiDPI screens, starts the app |
| `dm-install.sh` | the text wizard and the install itself |
| `iso.nix` | the USB image |

## What the wizard does

| Step | |
|---|---|
| Checks | UEFI boot, internet (offers Wi-Fi setup, `nmtui`), switches to performance power mode, warns when a laptop is on battery |
| Detects | laptop or desktop; graphics: Intel, AMD, NVIDIA (open driver, GTX 16xx / RTX 20xx and newer), and PRIME offload with bus IDs on laptops with two GPUs |
| Asks | name, username, password, computer name, time zone, keyboard; accent color, dark or light; tools for the whole computer one by one (GitHub and GitLab CLIs, Claude Code, Codex CLI, opencode, AMPM backups, containers and VMs); only picked tools download; Firefox or not; disk, and whether to encrypt it |
| Installs | erases the disk (1 GiB EFI partition + ext4, optionally LUKS-encrypted), writes `/etc/nixos`, checks the config, `nixos-install`, sets the password |

Each installed machine gets its own small config in `/etc/nixos`:

| File | |
|---|---|
| `flake.nix` | follows this repo's releases (`DM_FLAKE`, default `github:shpeedle/dev-machines/stable`) |
| `settings.json` | the wizard's answers: the `devMachines` settings (nix/modules/default.nix) |
| `configuration.nix` | the user's own NixOS additions |
| `hardware-configuration.nix` | disks and drivers, from `nixos-generate-config` |

Afterwards:

- **Apps:** **Get Apps** opens at the first login, and any time with
  Super+Shift+A: tick apps (Chrome, VS Code, Slack, Spotify, …), Install,
  one password prompt. Keyboard: type to search, ↓, Space, Enter. In a
  terminal: `dm-apps`, `dm-apps add slack zoom`, `dm-apps rm zoom`. They
  come from nixpkgs, so they're pinned and roll back with the system.
  Anything not listed: GNOME Software (Flathub).
- **Tools, theme:** the **Dev Machines** app (checkboxes;
  it edits `settings.json` and rebuilds, and puts the old settings back if
  the rebuild fails). Or edit `settings.json` and `sudo nixos-rebuild switch`.
- **Anything else, in plain words:** `dm-ai "install tailscale"` (or just
  `dm-ai`) starts Claude Code, Codex or opencode, whichever are picked as
  tools (`DM_AI_AGENT` picks one), on a copy of `/etc/nixos` with
  instructions for this config (`nix/pkgs/dm-ai/AGENTS.md`). It edits
  `settings.json` or `configuration.nix` and checks the result builds;
  when it exits you see the diff and say whether to apply it. The first
  start asks you to log in to the agent's provider.
- **AI agents know where they are:** Claude Code, Codex and opencode load
  `/etc/dev-machines/AGENTS.md` (what this computer is and how it changes:
  `dm-apps`, `dm-ai`, `dm-update`, dev shells) in every folder.
- **Adding a tool** only downloads that tool. The catalog is
  `nix/modules/tools.json`; add an entry there to offer a new one
  everywhere (installer, text wizard, Dev Machines app).
- **Updates:** `dm-update` moves the computer to the newest release (the
  `stable` branch) and says which version it went from and to; if the
  rebuild fails nothing changes. Older versions stay in the boot menu.

## Languages and runtimes: per project

The computer itself only gets core utilities (git, neovim as `$EDITOR`,
direnv, the terminal and the CLI tools above). Compilers, runtimes and
project CLIs (Python, Node.js, Go, Rust, gcc) live in each project's
`flake.nix`, so every project gets the
versions it needs and nothing piles up system-wide:

```sh
cd ~/code/my-app
dm-devshell python     # or node, go, rust, c
```

This writes `flake.nix` and `.envrc` (`use flake`); direnv then loads the
tools whenever you `cd` into the folder, and drops them when you leave.
Edit the `packages` list in `flake.nix` to add more (commit `flake.lock`
so everyone on the project gets the same versions). Elsewhere:
`nix flake init -t github:shpeedle/dev-machines#python`.

For a one-off command, `, cmd` (comma) runs it without installing
anything, e.g. `, cowsay hi`; typing a missing command says which package
has it. With `devMachines.projectShells = false` (shpeedle's own machines)
none of this is set up and `apps.dev` installs toolchains globally.

## Answers file (no questions)

`sudo dm-install --answers FILE` takes everything from a JSON file instead
of asking: [answers-example.json](answers-example.json). `settings` is the
same as `settings.json`; hardware (laptop, GPU) is detected unless the file
sets `laptop` or `gpu`. The file holds passwords in plain text: use it for
tests and your own machines only.

## Test it in a VM

```bash
nix/installer/test-vm.sh iso        # test installer, no window (DM_TEST_WINDOW=1 for one)
nix/installer/test-vm.sh serve      # other terminal: lets the VM install this working tree
ssh -p 2223 nixos@localhost         # password: test
  sudo DM_FLAKE=http://10.0.2.2:8123/dev-machines.tar.gz dm-install --answers answers.json
nix/installer/test-vm.sh disk       # boot the installed system
nix/installer/test-vm.sh shot a.png # screenshot of the VM
DM_TEST_SCREENS=2 nix/installer/test-vm.sh iso   # a second screen (a second graphics card);
DM_TEST_HEAD=1 nix/installer/test-vm.sh shot b.png  # its screenshot
```

The VM's second screen is on a second graphics card (QEMU leaves a card's
own second screen unplugged without a window), and cage only draws on the
first card unless `WLR_DRM_DEVICES` lists both, so a real two-monitor
computer is the better test.

In the test image the graphical installer installs the served working tree
(`serve` must be running), so a click-through tests uncommitted changes.

The test image (`installer-test`) adds SSH with a known password: never put
it on a USB stick.

## Credits

Built on [NixOS](https://nixos.org) and
[home-manager](https://github.com/nix-community/home-manager), with
GNOME's apps,
[niri](https://github.com/YaLTeR/niri) and
[Dux Shell](https://duxlabs.dev) by Dux Labs (MIT license; formerly
DankMaterialShell), which draws niri's bar, launcher, notifications and lock
screen. The wallpaper is NixOS's "nineish dark gray" from
[nixos-artwork](https://github.com/NixOS/nixos-artwork).

Dux Shell is set up rather than re-branded: its first-run wizard and
"what's new" popup are skipped (the installer already sets it up) and its
launcher button shows the NixOS logo. Its own settings pages keep its name.

## Not done yet

- Installing next to Windows (it erases the whole disk)
- NVIDIA cards older than GTX 16xx / RTX 20xx (they get the nouveau driver)
- An installer test and ISO builds in GitHub Actions (CI builds a whole
  installed machine; see docs/roadmap.md)
- Automated checks of the Dev Machines app and Get Apps windows (checked
  by hand in the VM; their rebuild helper, `dm-apply`, is tested)
