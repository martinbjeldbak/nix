# Hardware configuration for corellia.
#
# GENERATED-STYLE DRAFT. Do not trust the device paths blindly: after the
# NixOS ISO is booted with the new disk mounted on /mnt, run
#
#   nixos-generate-config --root /mnt --show-hardware-config
#
# and diff its output against this file. UUIDs below are from the running Arch
# system (2026-12-12).
#
# Layout this expects:
#   nvme0n1p1  btrfs LABEL=NIXOS   -> /  (subvol @nixos), /nix (subvol @nix)
#   nvme1n1p1  vfat  ESP           -> /boot  (SHARED with Arch)
#   nvme1n1p2  btrfs               -> /home (subvol @home, SHARED with Arch)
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
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];
  boot.kernelModules = [
    "kvm-amd"
    "ntsync"
  ];
  boot.extraModulePackages = [ ];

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

  # Shared with Arch: same subvolume, same uid 1000. Mounted, never reformatted.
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

  # Shared with Arch: Arch's kernels and NixOS generations live side by side.
  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/FCF9-A890";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  swapDevices = [ ];

  hardware.cpu.amd.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
