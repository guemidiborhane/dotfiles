{ lib, ... }:
{
  flake.dex.rules = [
    (
      { features, ... }:
      lib.optional (
        (features.libvirtd or false) && (features.virtualbox or false)
      ) "features.libvirtd and features.virtualbox cannot both be enabled (KVM vs vboxdrv conflict)."
    )
  ];

  flake.modules.nixos.libvirtd =
    { ... }:
    {

      virtualisation.libvirtd = {
        enable = true;
        qemu.runAsRoot = false;
      };
      programs.virt-manager.enable = true;
    };
}
