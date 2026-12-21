# Hardware configuration for corellia.
#
# UUIDs below are from the machine as it was installed (2026-12-12). To
# re-check them, boot the NixOS ISO with the disk mounted on /mnt and diff the
# output of
#
#   nixos-generate-config --root /mnt --show-hardware-config
#
# against this file.
#
# Layout this expects:
#   nvme0n1p1  btrfs LABEL=NIXOS   -> /  (subvol @nixos), /nix (subvol @nix)
#   nvme0n1p2  vfat  ESP           -> /boot  (partlabel disk-nixos-esp)
#   nvme1n1p1  vfat  old ESP       -> unused (retired, kept for rollback)
#   nvme1n1p2  btrfs               -> /home (subvol @home)
{
  config,
  lib,
  pkgs,
  modulesPath,
  ...
}:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "xhci_pci"
    "ahci"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  # ntsync is declared in modules/gaming.nix.
  boot.kernelModules = [
    "kvm-amd"
    "it87"
  ];

  # X570 AORUS ELITE uses an ITE IT8688E Super I/O, which the in-tree it87
  # driver does not know. The out-of-tree module plus a forced ID restores
  # fan/pump sensors and PWM (which is what CoolerControl needs; without it
  # the board's fans show up "Unmanaged").
  boot.extraModulePackages = [ config.boot.kernelPackages.it87 ];

  # Kernel 6.18 also builds its own it87.ko (CONFIG_SENSORS_IT87=m) and its
  # chip table has no IT8688E, so it cannot bind this board. Two modules with
  # the same path also make buildEnv fail, so drop the in-tree driver.
  boot.kernelPatches = [
    {
      name = "it87-in-tree-off";
      patch = null;
      structuredExtraConfig.SENSORS_IT87 = lib.mkForce lib.kernel.no;
    }
  ];
  boot.extraModprobeConfig = ''
    options it87 force_id=0x8688 ignore_resource_conflict=1
  '';

  fileSystems."/" = {
    device = "/dev/disk/by-label/NIXOS";
    fsType = "btrfs";
    options = [
      "subvol=@nixos"
      "compress=zstd:3"
      "ssd"
      "discard=async"
      "space_cache=v2"
      "noatime"
    ];
  };

  fileSystems."/nix" = {
    device = "/dev/disk/by-label/NIXOS";
    fsType = "btrfs";
    options = [
      "subvol=@nix"
      "compress=zstd:3"
      "ssd"
      "discard=async"
      "space_cache=v2"
      "noatime"
    ];
  };

  # Separate disk from the NixOS root, same uid 1000. Mounted, never reformatted.
  fileSystems."/home" = {
    device = "/dev/disk/by-uuid/c8acbca9-df42-4675-a74f-f85bc2953aa6";
    fsType = "btrfs";
    options = [
      "subvol=@home"
      "compress=zstd:3"
      "ssd"
      "discard=async"
      "space_cache=v2"
      "relatime"
    ];
  };

  # The ESP lives on the OS disk itself (nvme0n1p2), so the 970 EVO Plus boots
  # on its own and the 980 PRO is data only. Addressed by partlabel rather than
  # UUID because a reinstall recreates the filesystem but keeps the label that
  # disko assigns.
  # 0077 rather than 0022: bootctl refuses to accept the random seed on a
  # world-accessible ESP ("security hole" at every boot).
  fileSystems."/boot" = {
    device = "/dev/disk/by-partlabel/disk-nixos-esp";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  # Swap is declared in modules/core.nix (zram in RAM + /swapfile on root).

  hardware.cpu.amd.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
