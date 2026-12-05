# The machine itself: Nix, the one user, Homebrew, and the tools the shell calls.
{ inputs, pkgs, ... }:
let
  user = "jayson";
in
{
  imports = [ inputs.home-manager.darwinModules.home-manager ];

  nixpkgs.hostPlatform = "aarch64-darwin";
  nixpkgs.config.allowUnfree = true;

  # Determinate Nix runs the daemon and owns /etc/nix/nix.conf.
  nix.enable = false;

  system.primaryUser = user;
  users.users.${user}.home = "/Users/${user}";

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "before-nix";
    extraSpecialArgs = { inherit inputs; };
    users.${user}.home.stateVersion = "26.05";
  };

  # Homebrew stays for what macOS wants installed its own way (Rift).
  homebrew = {
    enable = true;
    onActivation.cleanup = "none";
  };

  # What the desk's panels run: git for Repos, jq for scripts, gh for CI state.
  environment.systemPackages = with pkgs; [
    git
    gh
    jq
    just
  ];

  # Touch ID for sudo, so darwin-rebuild does not ask for a password every time.
  security.pam.services.sudo_local.touchIdAuth = true;

  system.stateVersion = 6;
}
