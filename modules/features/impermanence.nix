{ lib, ... }:
let
  inherit (lib) mkOption types;

  persistentPath = "/persistent";

  persistEntry =
    key:
    types.either types.str (
      types.submodule {
        freeformType = types.attrsOf types.anything;
        options.${key} = mkOption {
          type = types.str;
          description = "Path to persist.";
        };
      }
    );

  persistEntries = {
    directories = mkOption {
      type = types.listOf (persistEntry "directory");
      default = [ ];
      example = [
        "/var/lib/foo"
        {
          directory = "/var/lib/private";
          mode = "0700";
        }
      ];
      description = ''
        Directories to persist across boots. Either a path string or an
        impermanence directory attrset (`directory`, `mode`, `user`, `group`, ...).
      '';
    };

    files = mkOption {
      type = types.listOf (persistEntry "file");
      default = [ ];
      example = [
        "/etc/foo.conf"
        {
          file = "/etc/ssh/ssh_host_ed25519_key";
          parentDirectory = {
            mode = "0755";
          };
        }
      ];
      description = ''
        Files to persist across boots. Either a path string or an
        impermanence file attrset (`file`, `parentDirectory`, ...).
      '';
    };
  };

  optionsModule = _: { options.dex.persist = persistEntries; };
in
{

  config = {
    flake-file.inputs.impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "";
      inputs.home-manager.follows = "";
    };

    flake.modules = {
      nixos.dex-persist = optionsModule;
      homeManager.dex-persist = optionsModule;

      nixos.impermanence =
        {
          inputs,
          host,
          hardware,
          config,
          lib,
          ...
        }:
        let
          cfg = config.dex.persist;
        in
        {
          assertions = [
            {
              assertion = hardware.isMicroVM;
              message = "dex.persist is set on ${host.name} (a bare metal host), persistence isn't supported there.";
            }
          ];

          microvm.shares = [
            {
              proto = "virtiofs";
              tag = "persistent";
              source = "/var/lib/microvms/${host.name}/${lib.removePrefix "/" persistentPath}";
              mountPoint = persistentPath;
            }
          ];

          imports = [ inputs.impermanence.nixosModules.impermanence ];
          # TODO: loop through microvm.{shares,volumes}
          fileSystems."${persistentPath}".neededForBoot = lib.mkForce true;
          environment.persistence."${persistentPath}" = {
            hideMounts = true;
            directories = [
              "/var/log"
              "/var/lib/nixos"
              "/var/lib/systemd/coredump"
            ]
            ++ (lib.unique (cfg.directories or [ ]));

            files = [ "/etc/machine-id" ] ++ (cfg.files or [ ]);
          };
        };

      homeManager.impermanence =
        {
          user,
          hardware,
          config,
          ...
        }:
        let
          cfg = config.dex.persist;
        in
        {
          home.persistence."${persistentPath}/users/${user.username}" = {
            directories = map (
              entry:
              if builtins.isString entry then
                {
                  directory = entry;
                  mode = "0700";
                }
              else
                entry
            ) ((lib.unique (cfg.directories or [ ])) ++ [ ".ssh" ]);

            files = cfg.files or [ ];
          };
        };
    };
  };
}
