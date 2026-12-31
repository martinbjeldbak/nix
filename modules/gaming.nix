# Gaming: sched_ext, ntsync, Steam + gamescope, BBR, zram watermarks, big
# max_map_count.
{
  config,
  inputs,
  pkgs,
  lib,
  ...
}:

let
  # rlshim: native RuneLite launcher for Jagex accounts, no Chromium/CEF.
  # - Forced onto its encrypted file vault: the libsecret lookup hangs here
  #   (no unlock prompt ever appears), which left the launcher silent.
  # - Given its own JDK so RuneLite doesn't depend on `java` in the session PATH.
  # - Given a GL library path: the client dlopens librlawt.so from /tmp, which
  #   links libGL.so.1, and NixOS has no /usr/lib or ld.so cache to resolve it
  #   (117 HD dies with UnsatisfiedLinkError without this). /run/opengl-driver
  #   lets libglvnd pick the NVIDIA GLX vendor.
  rlshim = pkgs.symlinkJoin {
    name = "rlshim";
    paths = [ inputs.rlshim.packages.${pkgs.stdenv.hostPlatform.system}.default ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/rlshim \
        --set RLSHIM_CREDENTIAL_BACKEND vault \
        --prefix PATH : ${pkgs.jdk21}/bin \
        --prefix LD_LIBRARY_PATH : "${
          pkgs.lib.makeLibraryPath [
            pkgs.libglvnd
            pkgs.libx11
            pkgs.libxext
            pkgs.libxrandr
            pkgs.libxcursor
            pkgs.libxi
            pkgs.libxfixes
            pkgs.libxrender
            pkgs.libxxf86vm
          ]
        }:/run/opengl-driver/lib"
    '';
  };

  # rpcs3 comes from the pinned nixpkgs input (see flake.nix): it is unfree, so
  # Hydra never caches it, and every nixpkgs bump would recompile it from
  # source. allowUnfree is repeated here because this instance is separate from
  # the system's nixpkgs, where `nixpkgs.config` sets it.
  pkgs-rpcs3 = import inputs.nixpkgs-rpcs3 {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };
in
{
  # Point pkgs.rpcs3 at the pinned build, so both the package list below and the
  # ES-DE entry in services.nix pick it up without changes there.
  nixpkgs.overlays = [
    (final: prev: {
      rpcs3 = pkgs-rpcs3.rpcs3;
    })
  ];

  # udev rules for controllers / Steam hardware.
  hardware.steam-hardware.enable = true;
  hardware.uinput.enable = true;

  programs.steam = {
    enable = true;
    gamescopeSession.enable = true;
    remotePlay.openFirewall = true;
    # Proton-GE from nixpkgs, so there is no compatibilitytools.d drop-in to
    # keep in sync.
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  programs.gamemode.enable = true;

  # Scheduler: scx_lavd, with --performance applied in Gaming mode.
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
    wowup-cf
    # WoW without Battle.net or Steam. The flake's default package wraps the
    # GUI in steam-run-free so Proton finds a 32-bit loader (steam-run would
    # pull in the unfree Steam package). `lightforge-cli` is also available
    # if we ever want the CLI without the GUI.
    inputs.lightforge.packages.${pkgs.stdenv.hostPlatform.system}.default
    # Native Jagex-account launcher for RuneLite. Bolt (CEF) and the official
    # launcher (Electron) both fail to load their UI on this machine.
    rlshim

    # Emulation
    dolphin-emu
    es-de
    pcsx2
    retroarch
    rpcs3

    # Streaming
    moonshine
    obs-studio
  ];
}
