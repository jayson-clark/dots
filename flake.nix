{
  description = "Jayson's Mac: Rift, Quickshell and the desk shell";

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
    # The Quickshell macOS port. Local while it lives only on this machine.
    quickshell = {
      url = "git+file:///Users/jayson/Documents/quickshell?ref=macos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nix-darwin, nixpkgs, ... }:
    {
      # `darwin-rebuild switch --flake .#mac` on any of this person's Macs.
      darwinConfigurations.mac = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./nix/system.nix
          ./nix/defaults.nix
          ./nix/fonts.nix
          ./nix/rift.nix
          ./nix/shell.nix
          ./nix/tools.nix
        ];
      };

      formatter.aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-tree;
    };
}
