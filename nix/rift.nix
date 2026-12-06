# Rift, the tiling window manager. Homebrew installs it, because macOS grants
# Accessibility to an app at a stable path; a launchd agent keeps it running.
{ user, ... }:
{
  homebrew = {
    taps = [ "acsandmann/tap" ];
    brews = [ "acsandmann/tap/rift" ];
  };

  # Accessibility can only be granted to an app the file picker can reach.
  system.activationScripts.postActivation.text = ''
    if [ -d /opt/homebrew/opt/rift/Rift.app ]; then
      ln -sfn /opt/homebrew/opt/rift/Rift.app /Applications/Rift.app
    fi
  '';

  home-manager.users.${user} =
    { config, ... }:
    {
      xdg.configFile."rift/config.toml".source = ../config/rift/config.toml;

      launchd.agents.rift = {
        enable = true;
        config = {
          ProgramArguments = [
            "/opt/homebrew/opt/rift/Rift.app/Contents/MacOS/rift"
            "--restore"
          ];
          RunAtLoad = true;
          KeepAlive.SuccessfulExit = false;
          ProcessType = "Interactive";
          EnvironmentVariables.RUST_LOG = "warn";
          StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/rift.log";
        };
      };
    };
}
