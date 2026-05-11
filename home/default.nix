{ config, pkgs, ... }:

{
  imports = [
    ./shell.nix
    ./neovim.nix
    ./hyprland.nix
    ./waybar.nix
    ./kitty.nix
  ];

  home.username = "empireforge";
  home.homeDirectory = "/home/empireforge";
  home.stateVersion = "25.11";

  # GPU bench scripts
  home.file.".local/bin/gpu-info" = {
    source = ../scripts/gpu-info;
    executable = true;
  };
  home.file.".local/bin/gpu-stress" = {
    source = ../scripts/gpu-stress;
    executable = true;
  };

  home.file.".config/nvim/CHEATSHEET.md".source = ../dotfiles/neovim-cheatsheet.md;

  home.sessionPath = [ "$HOME/.local/bin" ];

  programs.home-manager.enable = true;
}
