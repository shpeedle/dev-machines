# dm-install: set up this computer with dev-machines (NixOS + GNOME/PaperWM
# + niri). Detects the hardware, asks a few questions, erases the chosen
# disk and installs. Packaged by dm-install.nix (which runs shellcheck and
# sets errexit, nounset and pipefail).
#
#   sudo dm-install                  ask everything
#   sudo dm-install --answers FILE   no questions: answers from a JSON file
#                                    (see nix/installer/README.md)
#   dm-install --detect              print the detected hardware and disks as
#                                    JSON (used by the graphical installer)
#
# DM_FLAKE overrides the flake new machines follow (default: @flake@).

FLAKE=${DM_FLAKE:-@flake@}
RELEASE=@release@
TOOLS=@tools@ # the tool catalog (nix/modules/tools.json)
LOG=/tmp/dm-install.log
MNT=/mnt
CONFIG=$MNT/etc/nixos

usage() {
  cat <<EOF
Usage: sudo dm-install [--answers FILE] | dm-install --detect

Installs NixOS with dev-machines on a disk of this computer, erasing it.
  --answers FILE  take every answer from FILE (JSON) instead of asking
  --detect        print the detected hardware and disks as JSON, and exit
EOF
}

args=("$@")
answers=""
detect_only=false
while (($#)); do
  case $1 in
    --answers) answers=${2:?--answers needs a file}; shift 2 ;;
    --detect) detect_only=true; shift ;;
    -h | --help) usage; exit 0 ;;
    *) echo "dm-install: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if ((EUID != 0)) && [[ $detect_only == false ]]; then
  exec sudo --preserve-env=DM_FLAKE "$0" "${args[@]}"
fi

# ---------------------------------------------------------------- helpers

BLUE=39
# Plain ASCII marks: the Linux console's font lacks ✓ and rounded corners
title() { echo; gum style --foreground "$BLUE" --bold "== $*"; }

# How long each install step takes, shown at the end and kept in the log
timings=() phase_name="" phase_start=0
phase() {
  if [[ -n $phase_name ]]; then
    timings+=("$(printf '%-22s %3dm %02ds' "$phase_name" $(((SECONDS - phase_start) / 60)) $(((SECONDS - phase_start) % 60)))")
  fi
  phase_name=${1-} phase_start=$SECONDS
}
note() { gum style --faint "   $*"; }
ok() { gum style --foreground 42 "   ok  $*"; }
warn() { gum style --foreground 214 "   !!  $*"; }
die() {
  gum style --foreground 196 --bold "   error: $*" >&2
  exit 1
}
# Multiple choice with [x] boxes (x or space toggles)
choose_many() {
  gum choose --no-limit --cursor-prefix "[ ] " --selected-prefix "[x] " --unselected-prefix "[ ] " "$@"
}
ask() { [[ -z $answers ]]; } # true when asking interactively
answer() { jq -er "$1" "$answers"; }

# Run a step, showing its output and keeping a copy in the log
run() {
  echo "+ $*" >>"$LOG"
  "$@" 2>&1 | tee -a "$LOG"
}

on_error() {
  echo
  gum style --foreground 196 --bold "The install stopped because of an error."
  echo "The log is at $LOG (and in /var/log/dm-install.log on the disk if it got that far)."
  echo "Fix the problem and run 'sudo dm-install' again; it starts over from the beginning."
}
trap on_error ERR

# 0000:01:00.0 (lspci, hex) -> PCI:1:0:0 (NixOS PRIME bus ID, decimal)
pci_bus_id() {
  local s=${1#*:} bus dev fn
  bus=${s%%:*}
  s=${s#*:}
  dev=${s%%.*}
  fn=${s#*.}
  echo "PCI:$((16#$bus)):$((16#$dev)):$((16#$fn))"
}

# /dev/sda + 1 -> /dev/sda1, /dev/nvme0n1 + 1 -> /dev/nvme0n1p1
partition() {
  if [[ $1 =~ [0-9]$ ]]; then echo "${1}p$2"; else echo "$1$2"; fi
}

# Sets laptop, on_ac, gpus, intel_bus, amd_bus, nvidia_bus, nvidia_old,
# nvidia and prime. Prints nothing.
detect_hardware() {
  # Laptop: a battery, or a portable chassis type
  laptop=false on_ac=""
  local chassis batteries slot class vendor device
  chassis=$(cat /sys/class/dmi/id/chassis_type 2>/dev/null || echo 0)
  batteries=(/sys/class/power_supply/BAT*)
  if [[ -e ${batteries[0]} || " 8 9 10 11 14 30 31 32 " == *" $chassis "* ]]; then
    laptop=true
    on_ac=$(cat /sys/class/power_supply/{AC,ACAD,ADP1}*/online 2>/dev/null | head -n1 || true)
  fi

  # Graphics
  gpus=()
  intel_bus="" amd_bus="" nvidia_bus="" nvidia_old=""
  while read -r slot class vendor device _; do
    case $class in 0300 | 0302 | 0380) ;; *) continue ;; esac
    gpus+=("$(lspci -s "$slot" | sed -E 's/^[^ ]+ [^:]+: //')")
    case $vendor in
      8086) intel_bus=$(pci_bus_id "$slot") ;;
      1002) amd_bus=$(pci_bus_id "$slot") ;;
      10de)
        # The open NVIDIA driver supports Turing (device IDs from 0x1e00:
        # GTX 16xx, RTX 20xx) and newer
        if ((16#$device >= 16#1e00)); then nvidia_bus=$(pci_bus_id "$slot"); else nvidia_old=${gpus[-1]}; fi
        ;;
    esac
  done < <(lspci -Dmmn | tr -d '"')

  nvidia=false prime=false
  if [[ -n $nvidia_bus ]]; then nvidia=true; fi
  # Two GPUs in a laptop: the built-in one runs the desktop, NVIDIA on demand.
  # (A desktop with its monitor on the NVIDIA card needs no PRIME.)
  if [[ $nvidia == true && $laptop == true && -n $intel_bus$amd_bus ]]; then prime=true; fi
}

# Disks to offer, one per line: NAME  SIZE  MODEL (the USB stick left out)
disk_choices() {
  local boot_disk="" src name type size model
  src=$(findmnt -no SOURCE /iso 2>/dev/null || true)
  if [[ -n $src ]]; then boot_disk=$(lsblk -npo PKNAME "$src" 2>/dev/null | head -n1 || true); fi
  lsblk -dpnr -o NAME,TYPE,SIZE,MODEL | while read -r name type size model; do
    [[ $type == disk && $name != /dev/zram* && $name != "$boot_disk" ]] || continue
    model=${model//\\x20/ }
    printf '%s  %s%s\n' "$name" "$size" "${model:+  $model}"
  done
}

if [[ $detect_only == true ]]; then
  trap - ERR
  detect_hardware
  disk_choices | jq -R 'split("  ") | {name: .[0], size: .[1], model: (.[2] // "")}' | jq -s \
    --argjson uefi "$([[ -d /sys/firmware/efi ]] && echo true || echo false)" \
    --argjson laptop "$laptop" --arg onAC "$on_ac" \
    --argjson nvidia "$nvidia" --argjson prime "$prime" --arg nvidiaOld "$nvidia_old" \
    --arg intel "$intel_bus" --arg amd "$amd_bus" --arg nv "$nvidia_bus" \
    --arg release "$RELEASE" \
    '{release: $release, uefi: $uefi, laptop: $laptop, onBattery: ($onAC == "0"),
      gpus: $ARGS.positional, nvidia: $nvidia, prime: $prime, nvidiaOld: $nvidiaOld,
      gpu: {nvidia: {enable: $nvidia, prime: {enable: $prime, intelBusId: $intel, amdgpuBusId: $amd, nvidiaBusId: $nv}}},
      disks: .}' --args "${gpus[@]}"
  exit 0
fi

# ---------------------------------------------------------------- start

: >"$LOG"
clear || true
gum style --border normal --border-foreground "$BLUE" --padding "1 3" --margin "1 0" \
  "$(gum style --bold --foreground "$BLUE" "dev-machines installer")" \
  "NixOS $RELEASE · GNOME with PaperWM · niri" \
  "" \
  "This sets up the whole computer: desktop, apps and settings." \
  "It erases the disk you pick. Quit any time before the last question with Ctrl+C."

title "Checking this computer"

[[ -d /sys/firmware/efi ]] ||
  die "This computer started the USB in legacy BIOS mode. Turn on UEFI boot in its firmware settings and start the USB again."
ok "UEFI boot"

until curl -fsS --max-time 8 https://cache.nixos.org/nix-cache-info >/dev/null 2>&1; do
  ask || die "No internet connection. The install downloads its packages."
  warn "No internet connection. The install downloads its packages, so it needs one."
  if gum confirm "Set up Wi-Fi now?" --affirmative "Set up Wi-Fi" --negative "Quit"; then
    nmtui connect || true
  else
    exit 1
  fi
done
ok "Internet connection"

# Full CPU power: packages unpack and compile faster
if powerprofilesctl set performance 2>/dev/null; then ok "Performance power mode"; fi

detect_hardware
if [[ $laptop == true && $on_ac == 0 ]]; then warn "On battery: plug in the charger, the install can take a while."; fi
ok "$([[ $laptop == true ]] && echo Laptop || echo Desktop)"
for g in "${gpus[@]}"; do ok "Graphics: $g"; done
if [[ $nvidia == true ]]; then
  note "NVIDIA driver: yes$([[ $prime == true ]] && echo ", with PRIME offload (NVIDIA wakes only for games and nvidia-offload)")"
fi
if [[ -n $nvidia_old ]]; then
  warn "$nvidia_old is older than the NVIDIA driver here supports (GTX 16xx / RTX 20xx and newer)."
  warn "It will use the open-source nouveau driver instead: fine for the desktop, slow for games."
fi

# ---------------------------------------------------------------- questions

# "Get apps" choices: Flathub ID, then the name shown
flathub_picks() {
  cat <<'APPS'
com.google.Chrome Google Chrome
com.brave.Browser Brave
org.chromium.Chromium Chromium
io.dbeaver.DBeaverCommunity DBeaver (databases)
io.podman_desktop.PodmanDesktop Podman Desktop
com.slack.Slack Slack
com.discordapp.Discord Discord
org.mozilla.Thunderbird Thunderbird (mail)
com.spotify.Client Spotify
org.videolan.VLC VLC
com.obsproject.Studio OBS Studio
org.gimp.GIMP GIMP
md.obsidian.Obsidian Obsidian
com.bitwarden.desktop Bitwarden
APPS
}
# Picked names (one per line) -> JSON list of Flathub IDs
flathub_ids() {
  local name ids=()
  while IFS= read -r name; do
    if [[ -n $name ]]; then
      ids+=("$(flathub_picks | awk -v n="$name" 'substr($0, index($0, " ") + 1) == n { print $1 }')")
    fi
  done <<<"$1"
  jq -nc '$ARGS.positional' --args "${ids[@]}"
}


if ask; then
  title "About you"
  fullname=$(gum input --header "Your name" --placeholder "Alex Smith")
  suggested=$(echo "${fullname%% *}" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
  while :; do
    username=$(gum input --header "Username (lowercase, for logging in)" --value "$suggested")
    [[ $username =~ ^[a-z_][a-z0-9_-]{0,31}$ && ! $username =~ ^(root|nixos|nobody)$ ]] && break
    warn "Use lowercase letters, numbers, - and _, starting with a letter."
  done
  while :; do
    password=$(gum input --password --header "Password")
    again=$(gum input --password --header "Password again")
    [[ -n $password && $password == "$again" ]] && break
    warn "The passwords don't match, or are empty. Try again."
  done
  while :; do
    hostname=$(gum input --header "Computer name" --value "$username-$([[ $laptop == true ]] && echo laptop || echo desktop)")
    [[ $hostname =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] && break
    warn "Use letters, numbers and -, up to 63 characters."
  done

  title "Region"
  timezone=$(timedatectl list-timezones | gum filter --header "Time zone (type to search, e.g. Denver)" --placeholder "City")
  keyboard=$(gum input --header "Keyboard layout (us, gb, de, fr, ...)" --value us)

  title "Desktop"
  note "Both can be installed; pick one at the login screen (gear icon)."
  while :; do
    desktops=$(choose_many --header "Desktops (x to tick or untick, Enter to continue)" \
      --selected "GNOME with PaperWM,niri with Dux Shell" "GNOME with PaperWM" "niri with Dux Shell")
    [[ -n $desktops ]] && break
    warn "Pick at least one."
  done
  accent=$(gum choose --header "Accent color" blue teal green yellow orange red pink purple)
  style=$(gum choose --header "Style" Dark Light)

  title "Tools"
  note "Languages and runtimes (Python, Node.js, Go, Rust, ...) go in each project's"
  note "flake.nix instead: run 'dm-devshell python' in a project folder. Here: tools"
  note "for the whole computer; change them later in the Dev Machines app."
  mapfile -t tool_names < <(jq -r '.tools[] | select(.hidden != true) | .name' "$TOOLS")
  picked_tools=$(choose_many --height 20 --header "Tools (x to tick or untick, Enter to continue)" \
    --selected "$(jq -r '.default as $d | [.tools[] | select(.key | IN($d[])) | .name] | join(",")' "$TOOLS")" \
    "${tool_names[@]}" || true)

  title "Web browser"
  firefox=true
  if ! gum confirm "Install Firefox?" --affirmative "Yes" --negative "No"; then firefox=false; fi

  title "Get apps"
  note "Installed from Flathub in the background after the first start (they show up"
  note "in the app menu when ready). Everything else: GNOME Software, one click each."
  flatpaks=$(flathub_picks | cut -d' ' -f2- | choose_many --height 17 \
    --header "Apps (x to tick, Enter to continue; none is fine)" || true)

  title "Disk"
  mapfile -t disks < <(disk_choices)
  ((${#disks[@]})) || die "No disk found to install on."
  disk_line=$(gum choose --header "Install on (this disk is ERASED)" "${disks[@]}")
  disk=${disk_line%% *}
  encrypt=false passphrase=""
  note "Encryption protects your files if the computer is lost or stolen;"
  note "you type the disk password at every start."
  if gum confirm "Encrypt the disk?" --default=$laptop; then
    encrypt=true
    while :; do
      passphrase=$(gum input --password --header "Disk password (asked at every start)")
      again=$(gum input --password --header "Disk password again")
      [[ ${#passphrase} -ge 8 && $passphrase == "$again" ]] && break
      warn "The passwords don't match, or are shorter than 8 characters."
    done
  fi
  has() { [[ $1 == *"$2"* ]] && echo true || echo false; }
  settings=$(jq -n \
    --arg name "$username" --arg full "$fullname" --arg host "$hostname" \
    --arg tz "$timezone" --arg kb "$keyboard" --arg accent "$accent" \
    --argjson dark "$([[ $style == Dark ]] && echo true || echo false)" \
    --argjson laptop "$laptop" \
    --argjson gnome "$(has "$desktops" GNOME)" --argjson niri "$(has "$desktops" niri)" \
    --argjson tools "$(jq -c --arg picked "$picked_tools" \
      '($picked | split("\n")) as $p | [.tools[] | select(.name | IN($p[])) | .key]' "$TOOLS")" \
    --argjson flatpaks "$(flathub_ids "$flatpaks")" \
    --argjson browsers "$([[ $firefox == true ]] && echo '["firefox"]' || echo '[]')" \
    '{user: {name: $name, fullName: $full}, hostName: $host, timeZone: $tz, keyboardLayout: $kb,
      laptop: $laptop, desktops: {gnome: $gnome, niri: $niri},
      tools: $tools, apps: {browsers: $browsers},
      flatpaks: $flatpaks,
      theme: {accent: $accent, dark: $dark}}')
else
  settings=$(jq -e '.settings' "$answers")
  username=$(answer .settings.user.name)
  hostname=$(answer .settings.hostName)
  password=$(answer .password)
  disk=$(answer .disk)
  encrypt=$(jq -r '.encrypt // false' "$answers")
  passphrase=$(jq -r '.diskPassphrase // ""' "$answers")
  disk_line=$disk
fi

# Add the detected hardware, unless the answers file already says
settings=$(jq \
  --argjson laptop "$laptop" --argjson nvidia "$nvidia" --argjson prime "$prime" \
  --arg intel "$intel_bus" --arg amd "$amd_bus" --arg nv "$nvidia_bus" \
  'if has("laptop") then . else .laptop = $laptop end
   | if has("gpu") then . else
       .gpu = {nvidia: {enable: $nvidia, prime: {enable: $prime, intelBusId: $intel, amdgpuBusId: $amd, nvidiaBusId: $nv}}}
     end' \
  <<<"$settings")

[[ -b $disk ]] || die "$disk is not a disk."

# ---------------------------------------------------------------- confirm

title "Ready to install"
jq -r --slurpfile c "$TOOLS" '
  ((.apps // {}) as $apps | (.tools // []) + [$c[0].legacy | to_entries[] | select($apps[.key] == true) | .value[]]) as $t |
  "  User:      \(.user.fullName // "") (\(.user.name))",
  "  Computer:  \(.hostName)\(if .laptop then " (laptop)" else "" end)",
  "  Region:    \(.timeZone // "America/Denver"), keyboard \(.keyboardLayout // "us")",
  "  Desktops:  \([if .desktops.gnome != false then "GNOME" else empty end, if .desktops.niri != false then "niri" else empty end] | join(", "))",
  "  Look:      \(.theme.accent // "blue"), \(if .theme.dark == false then "light" else "dark" end)",
  "  Tools:     \([$c[0].tools[] | select(.key | IN($t[])) | .name] | join(", ") | if . == "" then "none" else . end)",
  "  Apps:      \(((if (.apps.browsers // ["firefox"]) | index("firefox") then ["Firefox"] else [] end) + ((.flatpaks // []) | map(split(".") | last))) | join(", ") | if . == "" then "none" else . end)",
  "  NVIDIA:    \(if .gpu.nvidia.enable then "yes" + (if .gpu.nvidia.prime.enable then ", PRIME offload" else "" end) else "no" end)"
' <<<"$settings"
echo "  Disk:      $disk_line$([[ $encrypt == true ]] && echo ", encrypted")"
echo
if ask; then
  gum confirm "ERASE $disk and install?" --default=false --affirmative "Erase and install" --negative "Quit" || exit 1
fi

# ---------------------------------------------------------------- disk

install_start=$SECONDS
phase "Disk setup"
title "Preparing $disk"
umount -R "$MNT" 2>/dev/null || true
cryptsetup close cryptroot 2>/dev/null || true
run wipefs -af "$disk"
run sgdisk --zap-all "$disk"
# 1 GiB EFI system partition (boot loader and kernels), the rest for NixOS
run sgdisk -n1:1MiB:+1GiB -t1:ef00 -c1:BOOT -n2:0:0 -t2:8300 -c2:nixos "$disk"
udevadm settle
partprobe "$disk" 2>/dev/null || true
udevadm settle
esp=$(partition "$disk" 1)
root=$(partition "$disk" 2)
run mkfs.fat -F 32 -n BOOT "$esp"
rootfs=$root
if [[ $encrypt == true ]]; then
  # The passphrase goes in on stdin, never on a command line
  printf '%s' "$passphrase" | cryptsetup luksFormat --type luks2 --batch-mode --label cryptnixos --key-file - "$root"
  printf '%s' "$passphrase" | cryptsetup open --key-file - "$root" cryptroot
  rootfs=/dev/mapper/cryptroot
  ok "Encrypted"
fi
run mkfs.ext4 -F -q -L nixos "$rootfs"
udevadm settle # let udev see the new filesystems before mounting them
mount -t ext4 "$rootfs" "$MNT"
mount --mkdir -t vfat -o umask=077 "$esp" "$MNT/boot"
ok "Partitioned and formatted"

# ---------------------------------------------------------------- config

phase "Config and check"
title "Writing this computer's config (/etc/nixos)"
run nixos-generate-config --root "$MNT"
rm -f "$CONFIG/configuration.nix"
jq . <<<"$settings" >"$CONFIG/settings.json"

cat >"$CONFIG/flake.nix" <<EOF
# This computer's NixOS config, made by the dev-machines installer.
#
#   Change a setting:   edit settings.json, then: sudo nixos-rebuild switch
#   Your own additions: configuration.nix (any NixOS option)
#   Get updates:        sudo nix flake update --flake /etc/nixos, then switch
{
  inputs.dev-machines.url = "$FLAKE";

  outputs = { dev-machines, ... }: {
    nixosConfigurations."$hostname" = dev-machines.lib.mkSystem {
      modules = [ ./configuration.nix ];
    };
  };
}
EOF

cat >"$CONFIG/configuration.nix" <<EOF
# Your own NixOS settings. The dev-machines ones are in settings.json; see
# https://search.nixos.org/options for everything else. Apply changes with:
#   sudo nixos-rebuild switch
{ lib, pkgs, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  devMachines = lib.importJSON ./settings.json;

  # More apps, for example:
  # environment.systemPackages = with pkgs; [ gimp inkscape ];

  # The NixOS release this computer was installed with. Leave it as it is,
  # even after moving to newer releases.
  system.stateVersion = "$RELEASE";
}
EOF

git_config() { git -C "$CONFIG" -c user.name=dev-machines -c user.email=dev-machines@localhost "$@"; }
git_config init -q -b main
git_config add -A
run nix flake lock "$CONFIG"
git_config add -A
git_config commit -qm "Installed by dev-machines"
ok "Config written and locked to $FLAKE"

# Catch a bad combination of settings before downloading gigabytes
run nix eval --raw "$CONFIG#nixosConfigurations.\"$hostname\".config.system.build.toplevel.drvPath" >/dev/null
ok "Config checks out"

# ---------------------------------------------------------------- install

phase "Download and install"
title "Installing (downloads several GB; this is the long part)"
run nixos-install --flake "$CONFIG#$hostname" --no-root-passwd --no-channel-copy
printf '%s:%s\n' "$username" "$password" | nixos-enter --root "$MNT" -c 'chpasswd' >/dev/null
ok "Password set for $username"
# Wi-Fi joined on the USB: the installed system connects to it too
conns=(/etc/NetworkManager/system-connections/*.nmconnection)
if [[ -e ${conns[0]} ]]; then
  install -d -m 700 "$MNT/etc/NetworkManager/system-connections"
  install -m 600 "${conns[@]}" "$MNT/etc/NetworkManager/system-connections/"
  ok "Wi-Fi network saved"
fi
phase ""

title "Time taken"
{
  printf '   %s\n' "${timings[@]}"
  printf '   %-22s %3dm %02ds\n' "Total" $(((SECONDS - install_start) / 60)) $(((SECONDS - install_start) % 60))
} | tee -a "$LOG"

cp "$LOG" "$MNT/var/log/dm-install.log"
sync
umount -R "$MNT"
if [[ $encrypt == true ]]; then cryptsetup close cryptroot; fi

echo
gum style --border normal --border-foreground 42 --padding "1 3" \
  "$(gum style --bold --foreground 42 "Done!")" \
  "" \
  "Remove the USB stick and restart. Log in as $username." \
  "Apps you picked install in the background after the first start." \
  "More apps: GNOME Software. Desktops, tools, theme: the Dev Machines app." \
  "Your config is in /etc/nixos (settings.json); after changing it run:" \
  "  sudo nixos-rebuild switch"
if ask; then
  if gum confirm "Restart now?" --affirmative "Restart" --negative "Not yet"; then systemctl reboot; fi
fi
