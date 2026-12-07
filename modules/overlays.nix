{ inputs, self, ... }:
{
  # The `packages` overlay (our custom pkgs) is generated from the per-module
  # `flake.dex.packages.<name>` specs by modules/dex/packages.nix.
  flake.overlays = {
    # When applied, the stable nixpkgs set (declared in the flake inputs) will
    # be accessible through 'pkgs.stable'
    nixpkgs =
      final: prev:
      let
        config = self.dex.helpers.mkNixPkgsConfig prev.stdenv.hostPlatform.system { };
      in
      {
        unstable = import inputs.nixpkgs-unstable config;
        stable = import inputs.nixpkgs-stable config;
      };
  };
}
