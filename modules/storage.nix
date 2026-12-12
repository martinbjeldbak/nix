# Filesystems beyond root/boot/home: NAS automounts, btrfs maintenance.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  boot.supportedFilesystems = [
    "nfs"
    "ntfs"
    "exfat"
  ];

  # Same NFS4 shares and options as /etc/fstab on Arch.
  fileSystems."/mnt/data" = {
    device = "alderaan.internal:/volume1/data";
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

  fileSystems."/mnt/docker" = {
    device = "alderaan.internal:/volume4/docker";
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

  fileSystems."/mnt/paperless-inbox" = {
    device = "alderaan.internal:/volume4/paperless-inbox";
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

  fileSystems."/mnt/calibre-web-automated-inbox" = {
    device = "alderaan.internal:/volume4/calibre-web-automated-inbox";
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

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [
      "/"
      "/home"
    ];
  };
}
