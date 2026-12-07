_: {
  flake.modules.nixos.auto-upgrade =
    { features, metadata, ... }:
    {
      system.autoUpgrade = {
        enable = true;
        allowReboot = features.autoReboot or false;
        flake = metadata.repository;
        flags = [ "-L" ];
        dates = "daily";
        randomizedDelaySec = "45min";
      };
    };
}
