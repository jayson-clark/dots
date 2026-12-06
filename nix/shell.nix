# The desk shell: Quickshell.app, signed and started at login, running the
# configuration in ../quickshell straight from this checkout, so edits show
# at once without a rebuild.
{ inputs, user, ... }:
{
  home-manager.users.${user} =
    { config, ... }:
    {
      imports = [ inputs.quickshell.homeManagerModules.darwin ];

      services.quickshell = {
        enable = true;
        config = "desk";
      };

      xdg.configFile."quickshell/desk".source =
        config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Documents/dots/quickshell";
    };
}
