{ pkgs, lib, osConfig, ... }:
let
  dotfiles = ../../dotfiles;
  tmuxPlugin = p: name: "${p}/share/tmux-plugins/${name}";
in
{
  imports = [ ./niri.nix ./desktop.nix ./agents.nix ];

  home.stateVersion = osConfig.system.stateVersion;

  # Shared config from dotfiles/, included by ~/.zshrc and ~/.gitconfig.
  home.file = {
    ".config/dev-machines/zshrc".source = "${dotfiles}/zshrc.sh";
    ".config/dev-machines/env.sh".source = "${dotfiles}/env.sh";
    ".config/dev-machines/gitconfig".source = "${dotfiles}/gitconfig";
    ".config/starship.toml".source = "${dotfiles}/starship.toml";
    ".config/starship-catppuccin.toml".source = "${dotfiles}/starship-catppuccin.toml";
    ".config/tmux/tmux.conf".source = "${dotfiles}/tmux.conf";
    # tmux.conf loads these from ~/.local/share/tmux/plugins
    ".local/share/tmux/plugins/tmux-resurrect".source = tmuxPlugin pkgs.tmuxPlugins.resurrect "resurrect";
    ".local/share/tmux/plugins/tmux-continuum".source = tmuxPlugin pkgs.tmuxPlugins.continuum "continuum";
  };

  # ~/.zshrc and ~/.gitconfig are yours to edit, so they're created once
  # (never overwritten). Add your git
  # name and email to ~/.gitconfig.
  home.activation.personalFiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/.zshrc" ]; then
      run cp ${dotfiles}/zshrc.user "$HOME/.zshrc"
      run chmod u+w "$HOME/.zshrc"
    fi
    if [ ! -e "$HOME/.gitconfig" ]; then
      run printf '[include]\n\tpath = %s\n' "$HOME/.config/dev-machines/gitconfig" > "$HOME/.gitconfig"
    fi
  '';
}
