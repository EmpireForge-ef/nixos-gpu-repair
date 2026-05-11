{ config, pkgs, ... }:

let
  ksb = pkgs.vimPlugins.kitty-scrollback-nvim;
in
{
  programs.kitty = {
    enable = true;

    keybindings = {
      "ctrl+shift+c" = "copy_to_clipboard";
    };

    settings = {
      # Required by kitty-scrollback.nvim
      allow_remote_control = "yes";
      listen_on = "unix:/tmp/kitty-scrollback-$USER";
    };

    extraConfig = ''
      action_alias kitty_scrollback_nvim kitten ${ksb}/python/kitty_scrollback_nvim.py

      map ctrl+shift+h kitty_scrollback_nvim
      map ctrl+shift+g kitty_scrollback_nvim --config ksb_builtin_last_cmd_output
    '';
  };
}
