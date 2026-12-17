# Filesystems beyond root/boot/home: NAS automounts, btrfs maintenance.
{ ... }:

let
  # NFS4 shares on the NAS, automounted on first access and dropped again after
  # 300s idle.
  nfsMount = path: {
    device = "alderaan.internal:${path}";
    fsType = "nfs4";
    options = [
      "rw"
      "noatime"
      "soft"
      "timeo=30"
      "retrans=2"
      "vers=4.1"
      "_netdev"
      "x-systemd.automount"
      "x-systemd.idle-timeout=300"
    ];
  };
in
{
  boot.supportedFilesystems = [
    "nfs"
    "ntfs"
    "exfat"
  ];

  fileSystems = {
    "/mnt/data" = nfsMount "/volume1/data";
    "/mnt/docker" = nfsMount "/volume4/docker";
    "/mnt/paperless-inbox" = nfsMount "/volume4/paperless-inbox";
    "/mnt/calibre-web-automated-inbox" = nfsMount "/volume4/calibre-web-automated-inbox";
  };

  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [
      "/"
      "/home"
    ];
  };
}
