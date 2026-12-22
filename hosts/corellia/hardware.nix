# Hardware configuration for corellia.
#
# Mounts are not declared here: hosts/corellia/disko.nix is imported as a
# NixOS module and generates fileSystems for every mount. This file keeps what
# disko does not own — kernel modules, microcode and the it87 workaround.
#
# Layout that disko describes:
#   nvme0n1p1  btrfs LABEL=NIXOS   -> / (@nixos), /nix (@nix)
#   nvme0n1p2  vfat  ESP           -> /boot (partlabel disk-nixos-esp)
#   nvme1n1p1  vfat  old ESP       -> unused (retired, kept for rollback)
#   nvme1n1p2  btrfs               -> /home (@home), mounted but never formatted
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

  # File systems (/ , /nix, /boot, /home) come from hosts/corellia/disko.nix,
  # imported as a module in flake.nix.

  # Swap is declared in modules/core.nix (zram in RAM + /swapfile on root).

  hardware.cpu.amd.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
