{ config, pkgs, ... }:

{
  programs.bash = {
    enable = true;
    enableCompletion = true;

    shellAliases = {
      # GPU shortcuts
      gpus      = "rocm-smi";
      gputemp   = "rocm-smi --showtemp --showfan --showpower";
      gpuclk    = "rocm-smi --showclocks";
      gpumem    = "rocm-smi --showmeminfo vram";
      gpuvbios  = "rocm-smi --showvbios";
      gpupci    = "lspci -nnk | grep -EA3 'VGA|3D|Display'";

      # General
      ll = "ls -lah";
      ".." = "cd ..";
    };

    initExtra = ''
      export FZF_CTRL_R_OPTS="--height 40% --layout=reverse --border"

      __fzf_history__() {
        local selected
        selected=$(history | tac | fzf --height 40% --layout=reverse --border | sed 's/^ *[0-9]* *//')
        READLINE_LINE="$selected"
        READLINE_POINT=''${#READLINE_LINE}
      }

      bind -x '"\C-r": __fzf_history__'

      # Ctrl-T -> fuzzy file search
      bind -x '"\C-t": READLINE_LINE=$(fzf); READLINE_POINT=''${#READLINE_LINE}'

      # Alt-C -> fuzzy directory jump
      bind -x '"\ec": cd "$(fd -t d | fzf)"'
    '';
  };

  programs.starship = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.fzf = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    nix-direnv.enable = true;
  };
}
