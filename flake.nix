{
  description = "macOS with nix-darwin: Rift, Quickshell and a desk shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Rex, the terminal multiplexer, from its maker's flake (stable channel).
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # The Quickshell macOS port (github.com/jayson-clark/quickshell, branch
    # macos), built from a local checkout so port changes need no push.
    quickshell = {
      url = "git+file:///Users/jayson/Documents/quickshell?ref=macos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nix-darwin, nixpkgs, ... }:
    let
      # The one user account. install.sh rewrites this line, and the path in the
      # quickshell input above, when the Mac's account has another name.
      user = "jayson";
    in
    {
      # `sudo darwin-rebuild switch --flake .#mac`
      darwinConfigurations.mac = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit inputs user; };
        modules = [
          ./nix/system.nix
          ./nix/defaults.nix
          ./nix/fonts.nix
          ./nix/rift.nix
          ./nix/shell.nix
          ./nix/tools.nix
          ./nix/keyboard.nix
        ];
      };

      formatter.aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-tree;
    };
}
