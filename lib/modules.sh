#!/usr/bin/env bash
# Module registry and this machine's selection. Sourced by install.sh and dm.
# shellcheck disable=SC2034  # used by scripts that source this

# name|description|flags   (run order matters: base installs what the rest use)
# flags: required = always installed; desktop = only on desktop machines.
# The others are picked in dm (lib/catalog.json lists them with apps and tools).
MODULE_TABLE=(
  "base|Core apt packages (git, curl, jq, zsh, tmux, build tools)|required"
  "security|Automatic security updates (+ optional Ubuntu Pro)|"
  "gpu|NVIDIA driver, if an NVIDIA card has none|"
  "python|python3, pipx, uv|"
  "go|Go (official tarball)|"
  "rust|Rust via rustup|"
  "podman|Podman + podman-compose (containers)|"
  "qemu|QEMU/KVM for VMs|"
  "awscli|AWS CLI v2|"
  "opentofu|OpenTofu|"
  "terraform|Terraform|"
  "gh|GitHub CLI|"
  "glab|GitLab CLI|"
  "mise|CLI tools: rg, fd, fzf, eza, bat, zoxide, lazygit, delta, starship…|required"
  "tmux|tmux + session save/restore|"
  "desktop|Desktop apt packages, Flathub, GNOME extensions (PaperWM, …)|required,desktop"
  "shell|zsh as login shell + shared config|required"
)

MODULES=()
for _row in "${MODULE_TABLE[@]}"; do MODULES+=("${_row%%|*}"); done
unset _row

# This machine's chosen modules, one per line. No file = every module.
DM_SELECTION_FILE="${DM_SELECTION_FILE:-$HOME/.config/dev-machines/modules}"
# Modules that installed OK on the last run that included them.
DM_INSTALLED_FILE="${DM_INSTALLED_FILE:-$HOME/.local/state/dev-machines/installed}"

module_field() {  # module_field <name> <1=desc|2=flags>
  local row
  for row in "${MODULE_TABLE[@]}"; do
    [[ ${row%%|*} == "$1" ]] || continue
    IFS='|' read -r _ d f <<<"$row"
    [[ $2 == 1 ]] && echo "$d" || echo "$f"
    return 0
  done
  return 1
}
module_exists()   { module_field "$1" 1 >/dev/null; }
module_required() { [[ $(module_field "$1" 2) == *required* ]]; }
module_desktop()  { [[ $(module_field "$1" 2) == *desktop* ]]; }

# Modules this machine wants, in run order. Required ones are always in.
selected_modules() {
  local m
  for m in "${MODULES[@]}"; do
    if module_required "$m" || [[ ! -f $DM_SELECTION_FILE ]] ||
      grep -qxF "$m" "$DM_SELECTION_FILE"; then
      echo "$m"
    fi
  done
}

save_selection() {  # save_selection <module>...
  mkdir -p "$(dirname "$DM_SELECTION_FILE")"
  {
    echo "# dev-machines modules for this machine (picked in dm)"
    printf '%s\n' "$@"
  } >"$DM_SELECTION_FILE"
}

is_installed() { [[ -f $DM_INSTALLED_FILE ]] && grep -qxF "$1" "$DM_INSTALLED_FILE"; }

mark_installed() {  # mark_installed <module>
  mkdir -p "$(dirname "$DM_INSTALLED_FILE")"
  is_installed "$1" || echo "$1" >>"$DM_INSTALLED_FILE"
}
