{ self, ... }:
{
  flake.modules = {
    nixos.vm-profile =
      {
        inputs,
        lib,
        pkgs,
        host,
        users,
        features,
        ...
      }:
      {
        imports = with self.modules.nixos; [ headless-profile ];

        boot.kernelPackages = pkgs.linuxPackages_latest;

        # Disable firewall for faster boot and less hassle;
        # we are behind a layer of NAT anyway.
        networking.firewall.enable = lib.mkForce false;
        security.sudo.wheelNeedsPassword = false;

        systemd = {
          network = {
            enable = lib.mkForce true;

            # Static addressing instead of DHCP.
            networks."10-microvm" = {
              networkConfig = {
                DNS = [
                  "1.1.1.1"
                  "8.8.8.8"
                ];
                DHCP = "no";
              };
            };
          };

          # fast shutdowns/reboots! https://mas.to/@zekjur/113109742103219075
          settings.Manager.DefaultTimeoutStopSec = "5s";

          # Fix for microvm shutdown hang (issue #170):
          # Without this, systemd tries to unmount /nix/store during shutdown,
          # but umount lives in /nix/store, causing a deadlock.
          mounts = [
            {
              what = "store";
              where = "/nix/store";
              overrideStrategy = "asDropin";
              unitConfig.DefaultDependencies = false;
            }
          ];
        };

        microvm = {
          # Enable writable nix store overlay so nix-daemon works.
          # This is required for home-manager activation.
          #
          # Lives on the ephemeral `/` (below) so the overlay's upper layer is
          # ephemeral: overlayfs whiteouts from large rebuilds vanish on
          # reboot instead of persisting on a disk image and masking store
          # paths the next boot needs (which made the VM unbootable). We
          # don't build anything in the VM, so transient activation writes
          # are all this ever holds.
          writableStoreOverlay = "/nix/.rw-store";

          # `microvm.shares` (ro-store, VM default shares, and per-host
          # overrides) are assembled on the deploying host in
          # modules/features/microvm.nix, where the host's
          # `features.microvm.<vmName>.shares` is in scope.

          hypervisor = features.hypervisor;

          # Disk-backed `/` instead of the default tmpfs (capped at 50% of
          # RAM). Sparse, so it only uses host disk as it fills.
          volumes = [
            {
              image = "root.img";
              mountPoint = "/";
              size = 64 * 1024;
            }
          ];
          # Recreate it every start to keep `/` ephemeral like the tmpfs was
          # (impermanence and the store overlay above rely on that).
          preStart = "rm -f root.img";
        };
      };

    homeManager.vm-profile = { user, ... }: { };
  };
}
