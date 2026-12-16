#!/usr/bin/env bash
# Shared helpers. Sourced by install.sh, verify.sh and every module.
# shellcheck disable=SC2034  # some vars are used by scripts that source this
set -euo pipefail

DM_ROOT="${DM_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
DM_ENV_DIR="$HOME/.config/dev-machines"
DM_ENV_FILE="$DM_ENV_DIR/env.sh"
DM_STATE_DIR="$HOME/.local/state/dev-machines"
DM_UPGRADE="${DM_UPGRADE:-0}"   # 1 = move already-installed tools to latest

if [[ -t 1 ]]; then
  C_B=$'\e[1m' C_G=$'\e[32m' C_Y=$'\e[33m' C_R=$'\e[31m' C_0=$'\e[0m'
else
  C_B='' C_G='' C_Y='' C_R='' C_0=''
fi

log()  { printf '%s==>%s %s\n' "$C_B$C_G" "$C_0" "$*"; }
warn() { printf '%s!! %s %s\n' "$C_B$C_Y" "$C_0" "$*" >&2; }
die()  { printf '%sxx %s %s\n' "$C_B$C_R" "$C_0" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# Download over HTTPS only (refuses redirects to plain http) with TLS 1.2+.
dl() { curl --proto '=https' --tlsv1.2 -fsSL "$@"; }

# Verify a detached GPG signature against one pinned key.
# Usage: verify_gpg <key.asc> <expected-primary-fingerprint> <file.sig> <file>
# Uses a throwaway keyring, so nothing is added to your own.
verify_gpg() {
  local key=$1 fpr=$2 sig=$3 file=$4 home got
  home=$(mktemp -d)
  gpg --homedir "$home" --batch --quiet --import "$key" 2>/dev/null
  # VALIDSIG's last field is the primary key fingerprint (also set when the key
  # has expired, so an old signature still verifies; BADSIG never sets it).
  got=$(gpg --homedir "$home" --batch --status-fd 1 --verify "$sig" "$file" 2>/dev/null |
    awk '$2 == "VALIDSIG" { print $NF }' || true)
  rm -rf "$home"
  [[ $got == "$fpr" ]] || die "Signature check FAILED for $(basename "$file")"
  log "Signature OK: $(basename "$file")"
}

# Debian arch name (amd64 | arm64) and kernel arch name (x86_64 | aarch64).
deb_arch()    { dpkg --print-architecture; }
kernel_arch() { uname -m; }

# Ubuntu codename, e.g. "noble".
os_codename() { . /etc/os-release && echo "${VERSION_CODENAME:-}"; }

# Print packages from a list file, one per line, ignoring comments and blanks.
read_pkg_list() { sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$1" | tr -s '[:space:]' '\n' | sed '/^$/d'; }

# apt-get install, refreshing the package index once if the first try fails
# (so a module can run on its own on a machine with a stale apt cache).
apt_install() {
  local -a cmd=(sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@")
  "${cmd[@]}" || { sudo apt-get update -qq && "${cmd[@]}"; }
}

# Latest release tag of a GitHub repo, from the /releases/latest redirect
# (no API token or rate limit). Usage: github_latest_tag owner/repo
github_latest_tag() {
  local url
  url=$(dl -I -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest")
  echo "${url##*/}"
}

# Add (or repair) a third-party apt repository with its signing key(s).
# Usage: add_apt_repo <name> <deb line with @KEYRINGS@> <key-url or /path/to/key>...
# Idempotent: does nothing if the repo file already has exactly this line.
# Otherwise (new machine, or an Ubuntu release upgrade commented the repo out
# or changed the codename) it fetches the keys and rewrites the file.
# Keys can be ASCII-armored or binary; armored keys are dearmored.
add_apt_repo() {
  local name=$1 line=$2; shift 2
  local list="/etc/apt/sources.list.d/$name.list" i keyring tmp url
  local -a keyrings=()
  for ((i = 1; i <= $#; i++)); do keyrings+=("/etc/apt/keyrings/$name-$i.gpg"); done
  line=${line//@KEYRINGS@/$(IFS=,; echo "${keyrings[*]}")}
  if [[ -f $list && $(<"$list") == "$line" ]] && ls "${keyrings[@]}" >/dev/null 2>&1; then
    return 0
  fi
  log "Adding apt repository: $name"
  sudo install -m 0755 -d /etc/apt/keyrings
  i=0
  for url in "$@"; do
    keyring=${keyrings[$i]}; i=$((i + 1))
    tmp=$(mktemp)
    if [[ $url == /* ]]; then cp "$url" "$tmp"; else dl -o "$tmp" "$url"; fi   # a key in keys/, or a URL
    if grep -q -- '-----BEGIN PGP' "$tmp"; then
      sudo gpg --batch --yes --dearmor -o "$keyring" "$tmp"
    else
      sudo install -m 0644 "$tmp" "$keyring"
    fi
    rm -f "$tmp"
    sudo chmod a+r "$keyring"
  done
  echo "$line" | sudo tee "$list" >/dev/null
  sudo rm -f "$list.disabled"   # left behind by Ubuntu's release upgrader
  sudo apt-get update -qq
}

# Undo add_apt_repo: the repo file and its keyrings.
remove_apt_repo() {
  sudo rm -f "/etc/apt/sources.list.d/$1.list" /etc/apt/keyrings/"$1"-[0-9]*.gpg
}

# Install the newest .deb a GitHub project releases, after checking it
# against the checksum file published with it.
# Usage: install_github_deb owner/repo <asset> <checksum-file>
# In the names, @V@ is the version (tag without "v") and @A@ the Debian arch.
install_github_deb() {
  local repo=$1 tag v asset sums dir
  tag=$(github_latest_tag "$repo"); v=${tag#v}
  asset=${2//@V@/$v}; asset=${asset//@A@/$(deb_arch)}
  sums=${3//@V@/$v}
  dir=$(mktemp -d); chmod 755 "$dir"   # apt reads the .deb as its own user
  log "Downloading $asset ($repo $tag)"
  dl -o "$dir/$asset" "https://github.com/$repo/releases/download/$tag/$asset"
  dl -o "$dir/sums" "https://github.com/$repo/releases/download/$tag/$sums"
  (cd "$dir" && grep -E "[[:space:]]\*?$asset\$" sums | sha256sum -c --status -) ||
    { rm -rf "$dir"; die "Checksum check FAILED for $asset"; }
  log "Checksum OK: $asset"
  apt_install "$dir/$asset"
  rm -rf "$dir"
}

# Symlink a file from the repo into place (so `git pull` updates it everywhere).
# An existing regular file at the destination is backed up first.
link_file() {
  local src=$1 dest=$2
  mkdir -p "$(dirname "$dest")"
  if [[ -e $dest && ! -L $dest ]]; then
    mv "$dest" "$dest.bak.$(date +%Y%m%d%H%M%S)"
    warn "Backed up existing $dest"
  fi
  ln -sfn "$src" "$dest"
}

DM_RC_LINE='[ -f "$HOME/.config/dev-machines/env.sh" ] && . "$HOME/.config/dev-machines/env.sh"'

# Ensure an rc file contains a line, identified by a marker string. Idempotent.
# Usage: hook_rc <rc-file> <marker> <line>
hook_rc() {
  touch "$1"
  grep -qF -- "$2" "$1" || printf '\n# dev-machines (managed; see %s)\n%s\n' "$DM_ROOT" "$3" >> "$1"
}

# Load the managed env into the current shell, so a module can use tools
# installed by earlier modules. Sourced scripts may not be `set -u` safe, hence the toggle.
load_env() {
  [[ -f $DM_ENV_FILE ]] || return 0
  set +u
  # shellcheck disable=SC1090
  . "$DM_ENV_FILE"
  set -u
}

# "desktop" when the machine boots to a GUI, otherwise "headless".
# Override with DM_PROFILE=desktop|headless.
detect_profile() {
  if [[ -n ${DM_PROFILE:-} ]]; then echo "$DM_PROFILE"; return; fi
  if [[ $(systemctl get-default 2>/dev/null || true) == graphical.target ]]; then
    echo desktop
  else
    echo headless
  fi
}
