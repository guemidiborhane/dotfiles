{ self, lib, ... }:
{
  options.flake.secrets = lib.mkOption {
    type = lib.types.raw;
    default = { };
    description = "Non-public configuration values, read from git-crypt encrypted secrets.toml.";
  };

  config.flake.secrets =
    let
      raw = builtins.readFile ./secrets.toml;
    in
    if lib.hasPrefix "\u0000GITCRYPT" raw then
      throw "modules/config/secrets.toml is encrypted with git-crypt; run 'git-crypt unlock' before evaluating the flake."
    else
      builtins.fromTOML raw;
}
