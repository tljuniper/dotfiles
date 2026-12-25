{ pkgs, ... }:
{
  imports = [
    ./atuin.nix
    ./direnv.nix
    ./git.nix
    ./starship.nix
    ./tmux.nix
    ./vim.nix
    ./xdg.nix
    ./zsh.nix
  ];

  programs = {
    autojump.enable = true;
    git.enable = true;
    home-manager.enable = true;
    jq.enable = true;
    fzf = {
      enable = true;
      enableZshIntegration = true;
      enableBashIntegration = true;
      # Widget to change directory with fzf with ALT-C keybinding
      changeDirWidget.options = [
        "--preview 'tree -C {} | head -100'"
      ];
      # Widget to select a file (and copy the path to the command line) with
      # CTRL-T
      fileWidget.options = [
      ];
      # Ctrl-R history search is handled by atuin
      historyWidget.command = "";
      defaultOptions = [
        "--style full"
        "--walker-skip .git,.direnv,result"
        "--preview 'bat -n --color=always {}'"
        "--border --padding 1,2"
        "--border-label ' fzf ' --input-label ' Input ' --header-label ' File Type '"
        "--bind 'focus:transform-preview-label:[[ -n {} ]] && printf \\\" Previewing [%s] \\\" {}' "
        "--bind 'focus:+transform-header:file --brief {} || echo \\\"No file # selected\\\"' "
        "--bind='ctrl-d:abort'"
      ];
    };
  };

  home.packages = with pkgs; [
    age
    sops
  ];
}
