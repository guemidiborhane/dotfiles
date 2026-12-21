{ self, ... }:
{
  flake.modules.nixos.podman =
    _: {
      imports = [ self.modules.nixos.containers ];
      virtualisation.oci-containers.backend = "podman";
      virtualisation.podman = {
        enable = true;
        dockerCompat = true;
        defaultNetwork.settings.dns_enabled = true;
      };

      # Rootless named volumes + the db that registers them survive the
      # ephemeral `/`; images/layers stay ephemeral (overlay storage on
      # virtiofs is unreliable).
      home-manager.sharedModules = [
        {
          dex.persist = {
            directories = [ ".local/share/containers/storage/volumes" ];
            files = [ ".local/share/containers/storage/db.sql" ];
          };
        }
      ];

      environment.extraInit = ''
        if [ -z "$DOCKER_HOST" -a -n "$XDG_RUNTIME_DIR" ]; then
          export DOCKER_HOST="unix://$XDG_RUNTIME_DIR/podman/podman.sock"
        fi
      '';

      programs.fish.shellAbbrs = {
        docker = "podman";
        dc = "docker-compose";
        dcb = "docker-compose build";
        dcup = "docker-compose up";
        dcupd = "docker-compose up -d";
        dcdn = "docker-compose down";
        dce = "docker-compose exec";
        dclf = "docker-compose logs -f";
        dcps = "docker-compose ps";
      };
    };
}
