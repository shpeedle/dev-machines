#!/usr/bin/env bash
# Print the installed version of every tool; exit non-zero if any are missing.
DM_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$DM_ROOT/lib/common.sh"
set +e
load_env
set +u

[[ ${1:-} == --headless ]] && DM_PROFILE=headless
[[ ${1:-} == --desktop ]] && DM_PROFILE=desktop
profile=$(detect_profile)

# name | version command   (prefix name with "desktop:" for GUI-only tools)
qsys="qemu-system-$(uname -m)"   # qemu-system-x86_64 or qemu-system-aarch64
checks=(
  "git|git --version"
  "curl|curl --version"
  "wget|wget --version"
  "unzip|unzip -v"
  "zip|zip -v | sed -n 2p"
  "zsh|zsh --version"
  "tmux|tmux -V"
  "htop|htop --version"
  "btop|btop --version"
  "jq|jq --version"
  "rg|rg --version"
  "fd|fd --version"
  "fzf|fzf --version"
  "eza|eza --version | sed -n 2p"
  "bat|bat --version"
  "zoxide|zoxide --version"
  "lazygit|lazygit --version | grep -oE 'version=[^,]+'"
  "delta|delta --version"
  "herdr|herdr --version"
  "mise|mise --version"
  "tmux-resurrect|git -C $HOME/.local/share/tmux/plugins/tmux-resurrect describe --tags --always"
  "starship|starship --version"
  "gcc|gcc --version"
  "make|make --version"
  "cmake|cmake --version"
  "pkg-config|pkg-config --version"
  "libssl-dev|dpkg-query -W -f='\${Version}' libssl-dev"
  "shellcheck|shellcheck --version | sed -n 2p"
  "python3|python3 --version"
  "pipx|pipx --version"
  "uv|uv --version"
  "node|node --version"
  "npm|npm --version"
  "go|go version"
  "rustc|rustc --version"
  "cargo|cargo --version"
  "podman|podman --version"
  "podman-compose|podman-compose --version 2>/dev/null | tail -n1"
  "qemu|$qsys --version"
  "qemu-img|qemu-img --version"
  "aws|aws --version"
  "tofu|tofu version"
  "terraform|terraform version"
  "gh|gh --version"
  "glab|glab --version"
  "desktop:xclip|xclip -version 2>&1"
  "desktop:wl-copy|wl-copy --version"
  "desktop:code|code --version"
  "desktop:chrome|google-chrome-stable --version"
  "desktop:brave|brave-browser --version"
  "desktop:flatpak|flatpak --version"
)

missing=0
printf '%-16s %s\n' TOOL VERSION
for c in "${checks[@]}"; do
  name=${c%%|*} vcmd=${c#*|}
  if [[ $name == desktop:* ]]; then
    name=${name#desktop:}
    [[ $profile == desktop ]] || continue
  fi
  bin=${vcmd%% *}
  if [[ $bin == dpkg-query ]] || have "$bin"; then
    out=$(eval "$vcmd" 2>/dev/null | sed -n 1p)
    if [[ -n $out ]]; then
      printf '%-16s %s\n' "$name" "$out"
      continue
    fi
  fi
  printf '%s%-16s MISSING%s\n' "$C_R" "$name" "$C_0"
  missing=$((missing + 1))
done

# GNOME extensions from packages/gnome-extensions.txt
if [[ $profile == desktop ]] && have gnome-extensions; then
  while read -r uuid; do
    [[ $uuid == !* ]] && continue
    if [[ -f $HOME/.local/share/gnome-shell/extensions/$uuid/metadata.json ]]; then
      printf '%-16s %s\n' "${uuid%%@*}" "gnome extension"
    else
      printf '%s%-16s MISSING (gnome extension %s)%s\n' "$C_R" "${uuid%%@*}" "$uuid" "$C_0"
      missing=$((missing + 1))
    fi
  done < <(read_pkg_list "$DM_ROOT/packages/gnome-extensions.txt")
fi

# Flatpak apps from packages/flatpak.txt
if [[ $profile == desktop ]] && have flatpak; then
  installed=$(flatpak list --app --columns=application 2>/dev/null)
  while read -r app; do
    if grep -qxF "$app" <<<"$installed"; then
      printf '%-16s %s\n' "${app##*.}" "flatpak $app"
    else
      printf '%s%-16s MISSING (flatpak %s)%s\n' "$C_R" "${app##*.}" "$app" "$C_0"
      missing=$((missing + 1))
    fi
  done < <(read_pkg_list "$DM_ROOT/packages/flatpak.txt")
fi

if [[ $missing -gt 0 ]]; then
  warn "$missing tool(s) missing"
  exit 1
fi
log "All tools present (profile: $profile)"
