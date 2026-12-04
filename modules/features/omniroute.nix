_: {
  flake.modules.nixos.omniroute =
    { inputs, pkgs, ... }:
    {
      dex.persist.directories = [
        {
          directory = "/var/lib/private/omniroute";
          mode = "0700";
        }
      ];
      environment.systemPackages = [ pkgs.codegraph ];
      services.omniroute.enable = true;
    };
}
