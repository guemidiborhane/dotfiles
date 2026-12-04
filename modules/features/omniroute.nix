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
      services.omniroute.enable = true;
    };
}
