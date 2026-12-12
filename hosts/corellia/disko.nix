# Declarative layout for the NixOS system disk (nvme0n1, 970 EVO Plus).
#
# This only touches that disk. The shared ESP (nvme1n1p1) and /home
# (nvme1n1p2, subvol=@home) live on the 980 PRO and are mounted separately
# during install; see hosts/corellia/hardware.nix.
#
# Usage: see "Alternative: disko" in docs/migration-runbook.md.
{
  disko.devices.disk.nixos = {
    type = "disk";
    device = "/dev/disk/by-id/nvme-Samsung_SSD_970_EVO_Plus_1TB_S4EWNMFN805547B";
    content = {
      type = "gpt";
      partitions.root = {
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
}
