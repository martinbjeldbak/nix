# Declarative layout for the NixOS system disk (nvme0n1, 970 EVO Plus): ESP,
# root and /nix, so that disk boots and runs on its own.
#
# This file is used twice: as the flake's diskoConfigurations.corellia (what
# `nix run disko -- --mode destroy,format,mount` acts on) and as an imported
# NixOS module whose generated fileSystems are the live mounts. It is the
# single source of truth for every mount on the machine; hardware.nix declares
# none.
#
# /home (nvme1n1p2, subvol=@home) lives on the 980 PRO and is declared as a
# `nodev`: disko mounts it and emits its fileSystems entry, but that type has
# no create step at all, so nothing here can ever format it. The destroy and
# format modes only touch nvme0n1.
#
# Partition order follows `priority` (normal 1000; a size="100%" partition is
# forced last), so a fresh install is p1=ESP, p2=root. The live disk was carved
# the other way round (p1=root, p2=ESP); every mount resolves by label, so both
# layouts work.
#
# Usage: see the Install section of the README.
{
  disko.devices.disk.nixos = {
    type = "disk";
    device = "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_1TB_S4EWNMFN805547B";
    content = {
      type = "gpt";
      partitions = {
        esp = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            extraArgs = [
              "-F"
              "32"
              "-n"
              "NIXBOOT"
            ];
            mountpoint = "/boot";
            mountOptions = [
              "fmask=0077"
              "dmask=0077"
            ];
          };
        };
        root = {
          size = "100%";
          content = {
            type = "btrfs";
            extraArgs = [
              "-L"
              "NIXOS"
              "-f"
            ];
            subvolumes = {
              "@nixos" = {
                mountpoint = "/";
                mountOptions = [
                  "compress=zstd:3"
                  "ssd"
                  "discard=async"
                  "space_cache=v2"
                  "noatime"
                ];
              };
              "@nix" = {
                mountpoint = "/nix";
                mountOptions = [
                  "compress=zstd:3"
                  "ssd"
                  "discard=async"
                  "space_cache=v2"
                  "noatime"
                ];
              };
            };
          };
        };
      };
    };
  };

  # Mount-only: no partition table, no filesystem creation. disko mounts this
  # and emits fileSystems."/home"; it cannot format it even in
  # destroy,format,mount mode.
  disko.devices.nodev.home = {
    type = "nodev";
    fsType = "btrfs";
    device = "/dev/disk/by-uuid/c8acbca9-df42-4675-a74f-f85bc2953aa6";
    mountpoint = "/home";
    mountOptions = [
      "subvol=@home"
      "compress=zstd:3"
      "ssd"
      "discard=async"
      "space_cache=v2"
      "relatime"
    ];
  };
}
