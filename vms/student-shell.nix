{
  config,
  lib,
  pkgs,
  ...
}:

let
  student = config.users.users.student;
in
{
  users.users.student.shell = pkgs.zsh;

  programs = {
    zsh = {
      enable = true;
      histSize = 10000;
      histFile = "$HOME/.zsh_history";
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      # Load before the autosuggestions and syntax-highlighting hooks, which
      # NixOS appends to this option later in /etc/zshrc. The completion
      # system (compinit) has already run at this point.
      interactiveShellInit = lib.mkBefore ''
        source ${pkgs.zsh-history-substring-search}/share/zsh-history-substring-search/zsh-history-substring-search.zsh

        if [[ -n "''${terminfo[kcuu1]}" && -n "''${terminfo[kcud1]}" ]]; then
          bindkey "''${terminfo[kcuu1]}" history-substring-search-up
          bindkey "''${terminfo[kcud1]}" history-substring-search-down
        fi
      '';
    };
    starship.enable = true;
  };

  environment.systemPackages = [ pkgs.zsh-completions ];

  # The system zshrc supplies the defaults. A user startup file skips the wizard.
  systemd.tmpfiles.settings."20-lab-student-shell"."${student.home}/.zshrc".f = {
    group = ":${student.group}";
    user = ":${student.name}";
    mode = ":0644";
    argument = "# System-wide Zsh defaults are configured in /etc/zshrc.\n";
  };
}
