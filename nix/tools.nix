# Everyday command line tools.
{ inputs, pkgs, user, ... }:
{
  home-manager.users.${user} = {
    imports = [ inputs.rex.homeModules.default ];

    # Rex: installs the command, its terminfo entry, and an ssh guard so remote
    # machines are not handed a terminal type they do not know.
    programs.rex.enable = true;
    # ~/.ssh/config stays hand-written (its hosts do not belong in this repo),
    # so the guard is added there by running `rex terminfo setup` once.
    programs.rex.sshGuard = false;

    home.packages = [ pkgs.claude-code ];

    programs.git = {
      enable = true;
      settings.init.defaultBranch = "main";
    };
  };
}
