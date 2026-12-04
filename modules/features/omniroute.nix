_: {
  # TODO: track main once PR gets merged
  flake-file.inputs.omniroute.url = "github:diegosouzapw/OmniRoute/pull/13076/head";

  flake.modules.homeManager.omniroute =
    { inputs, pkgs, ... }:
    let
      omniroute = inputs.omniroute.packages.${pkgs.stdenv.hostPlatform.system}.omniroute;
    in
    {
      dex.persist.directories = [ ".omniroute" ];
      home.packages = [
        omniroute
        pkgs.codegraph
      ];
      systemd.user.services.omniroute = {
        Unit = {
          Description = "Open Source AI Router";
        };

        Service = {
          Type = "simple";
          ExecStart = "${omniroute}/bin/omniroute";
        };

        Install = {
          WantedBy = [ "default.target" ];
        };
      };
    };
}
