{ lib, config, ... }:
{
  options.flake.caches = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          url = lib.mkOption {
            type = lib.types.str;
            description = "Substituter URL";
          };
          key = lib.mkOption {
            type = lib.types.str;
            description = "Public key for substituter";
          };
        };
      }
    );
    default = { };
    description = "Binary cache substituters declared by modules";
  };

  config = {
    flake.modules.nixos.nix-substituters =
      _:
      let
        allCaches = lib.attrValues config.flake.caches;

        urls = map (s: s.url) allCaches;
        keys = map (s: s.key) allCaches;
      in
      {
        nix.settings = {
          extra-substituters = urls;
          extra-trusted-substituters = urls;
          extra-trusted-public-keys = keys;
          trusted-users = [
            "root"
            "@wheel"
          ];
        };
      };
  };
}
