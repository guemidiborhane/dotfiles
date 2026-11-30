_: {
  flake.modules.nixos.extra-packages =
    ctx@{ pkgs, config, ... }:
    {
      environment.systemPackages =
        with pkgs;
        [
          rustup
          libnotify
          bc
          bandwhich
          lm_sensors
          config.boot.kernelPackages.cpupower
          trashy
          nvtop
          wol
          statix
          nix-index
          squashfsTools
        ]
        ++ (ctx.host.extraPkgs or [ ]);
    };
}
