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

    # Rex.app keeps its settings in macOS defaults rather than a file, so they
    # are written here on each rebuild. A change made in Rex's Settings window
    # lasts until the next rebuild, and belongs here to stay.
    targets.darwin.defaults."com.superlogical.rex" = {
      # Settings › General › Remote Control: lets `rex -C … do …` drive the
      # app, which ⌘ + Caps + a digit needs to change sessions.
      "rex.client.remoteControl" = true;

      "Workspace.appearance" = "dark";
      "Workspace.darkThemeID" = "charcoal-atelier";
      "Workspace.lightThemeID" = "merino-light";
      "Workspace.interfaceStyle" = "blendTheme";
      "Workspace.appIcon" = "spook";
      "Workspace.sidebarPosition" = "right";
      "Workspace.tabBarEdge" = "bottom";
      "Workspace.tabStyle" = "horizontal";
      "Workspace.tabIconTintMode" = "off";
    };

    home.packages = [ pkgs.claude-code ];

    programs.git = {
      enable = true;
      settings.init.defaultBranch = "main";
    };
  };
}
