# Command line tools this person works with every day.
{ inputs, pkgs, ... }:
{
  home-manager.users.jayson = {
    imports = [ inputs.rex.homeModules.default ];

    # Rex: installs the command, its terminfo entry, and an ssh guard so remote
    # machines are not handed a terminal type they do not know.
    programs.rex.enable = true;

    home.packages = [ pkgs.claude-code ];

    programs.git = {
      enable = true;
      settings.init.defaultBranch = "main";
    };
  };
}
