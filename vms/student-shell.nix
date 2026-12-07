{ config, pkgs, ... }:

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
    };
    starship.enable = true;
  };

  # The system zshrc supplies the defaults. A user startup file skips the wizard.
  systemd.tmpfiles.settings."20-lab-student-shell"."${student.home}/.zshrc".f = {
    group = ":${student.group}";
    user = ":${student.name}";
    mode = ":0644";
    argument = "# System-wide Zsh defaults are configured in /etc/zshrc.\n";
  };
}
