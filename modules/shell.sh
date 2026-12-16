#!/usr/bin/env bash
# zsh as login shell. Shared config lives in the repo (dotfiles/zshrc.sh,
# symlinked to ~/.config/dev-machines/zshrc); ~/.zshrc is user-owned and
# just sources it.
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

have zsh || apt_install zsh
# Grey as-you-type suggestions from history (→ or ctrl-e accepts). Universe,
# but a small zsh script whose Ubuntu version is upstream's latest release.
[[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] || apt_install zsh-autosuggestions

link_file "$DM_ROOT/dotfiles/zshrc.sh" "$DM_ENV_DIR/zshrc"
link_file "$DM_ROOT/dotfiles/starship.toml" "$HOME/.config/starship.toml"
link_file "$DM_ROOT/dotfiles/starship-catppuccin.toml" "$HOME/.config/starship-catppuccin.toml"

# Symbols Nerd Font: the catppuccin prompt's icons. Only icons, so the
# terminal's own font stays; fontconfig fills them in. Desktops only.
fonts=$HOME/.local/share/fonts/NerdFontsSymbolsOnly
if [[ $(detect_profile) == desktop && ( ! -d $fonts || $DM_UPGRADE == 1 ) ]]; then
  tag=$(github_latest_tag ryanoasis/nerd-fonts)
  tmp=$(mktemp -d)
  log "Installing Symbols Nerd Font $tag"
  dl -o "$tmp/NerdFontsSymbolsOnly.tar.xz" \
    "https://github.com/ryanoasis/nerd-fonts/releases/download/$tag/NerdFontsSymbolsOnly.tar.xz"
  dl -o "$tmp/sums" "https://github.com/ryanoasis/nerd-fonts/releases/download/$tag/SHA-256.txt"
  (cd "$tmp" && grep -E ' NerdFontsSymbolsOnly\.tar\.xz$' sums | sha256sum -c --status -) ||
    { rm -rf "$tmp"; die "Checksum check FAILED for NerdFontsSymbolsOnly.tar.xz"; }
  rm -rf "$fonts" && mkdir -p "$fonts"
  tar -xJf "$tmp/NerdFontsSymbolsOnly.tar.xz" -C "$fonts"
  rm -rf "$tmp"
  fc-cache -f "$fonts" >/dev/null
fi

# AI agents know dm: a Claude Code skill (loaded whenever the person asks
# about this machine, in any folder) and Codex's AGENTS.md, both from
# docs/agents.md. A file of the person's own is left alone.
skill=$HOME/.claude/skills/dev-machines/SKILL.md
mkdir -p "$(dirname "$skill")"
if [[ ! -e $skill || -L $skill ]] || grep -q 'dev-machines (written by its shell module)' "$skill"; then
  rm -f "$skill"
  {
    printf -- '---\nname: dev-machines\n'
    printf 'description: %s\n' "This computer's setup (dev-machines on Ubuntu with GNOME). Use when the person asks about or wants to change this machine: installing or removing apps and tools, the accent color, dark or light style, clock, keyboard layout, time zone, updating dev-machines, or why a change failed. Changes go through the \`dm\` command."
    printf -- '---\n\n<!-- dev-machines (written by its shell module): edits are replaced on dm update -->\n\n'
    cat "$DM_ROOT/docs/agents.md"
  } >"$skill"
fi
if [[ ! -e $HOME/.codex/AGENTS.md ]]; then
  mkdir -p "$HOME/.codex"
  ln -s "$DM_ROOT/docs/agents.md" "$HOME/.codex/AGENTS.md"
fi
zsh_line='[ -f "$HOME/.config/dev-machines/zshrc" ] && . "$HOME/.config/dev-machines/zshrc"'
if [[ ! -f $HOME/.zshrc ]]; then
  cp "$DM_ROOT/dotfiles/zshrc.user" "$HOME/.zshrc"
  log "Created ~/.zshrc (sources the shared config)"
else
  hook_rc "$HOME/.zshrc" 'dev-machines/zshrc' "$zsh_line"
fi

zsh_path=$(command -v zsh)
current=$(getent passwd "$USER" | cut -d: -f7)
if [[ ${DM_ZSH_DEFAULT:-1} == 1 && $current != "$zsh_path" ]]; then
  log "Setting login shell to $zsh_path (takes effect at next login)"
  sudo usermod -s "$zsh_path" "$USER"
fi
