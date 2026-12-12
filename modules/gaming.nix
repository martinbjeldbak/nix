# Gaming parity with the tuned Arch box: sched_ext, ntsync, Steam + gamescope,
# BBR, zram watermarks, big max_map_count.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  # udev rules for controllers / Steam hardware.
  hardware.steam-hardware.enable = true;
  hardware.uinput.enable = true;

  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = false;
    # Declarative Proton-GE instead of Arch's AUR build in compatibilitytools.d
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  programs.gamemode.enable = true;

  # Same as /etc/scx_loader/config.toml on Arch.
  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = "Gaming";
      scheds.scx_lavd.gaming_mode = [ "--performance" ];
    };
  };

  boot.kernelModules = [ "ntsync" ];

  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.max_map_count" = 2147483642;
    "kernel.split_lock_mitigate" = 0;

    "net.core.default_qdisc" = "fq";
    "net.ipv4.tcp_congestion_control" = "bbr";
  };

  environment.systemPackages = with pkgs; [
    # Wine / Proton
    proton-ge-bin
    protonplus
    wine-staging
    winetricks

    # Launchers and tooling
    faugus-launcher
    goverlay
    heroic
    lutris
    mangohud
    gamescope
    steam-run

    # Emulation
    dolphin-emu
    es-de
    pcsx2
    retroarch
    rpcs3

    # Streaming
    moonshine
    obs-studio
    streamlink
  ];
}
