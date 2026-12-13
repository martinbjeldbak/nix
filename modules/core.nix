# Core system: identity, locale, users, bootloader, kernel policy, Nix hygiene.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  system.stateVersion = "26.11";

  # --- boot ---------------------------------------------------------------
  boot.loader = {
    efi.canTouchEfiVariables = true;

    # Shares the ESP with Arch. NixOS adds its own entries; Arch's entry in
    # /boot/loader/entries is left untouched.
    systemd-boot = {
      enable = true;
      configurationLimit = 4;
      consoleMode = "keep";

      # Without this anyone standing at the boot menu can add init=/bin/sh and
      # walk away with a root shell. Recovery is still a live ISO away.
      editor = false;
    };
    timeout = 5;
  };

  # Default kernel is the lowest-risk choice with nvidia-open (nvidia's module
  # can lag behind linuxPackages_latest). Switch to linuxPackages_latest if you
  # want newer graphics stack and are willing to debug the occasional mismatch.
  boot.kernelPackages = pkgs.linuxPackages;

  boot.kernelParams = [
    "zswap.enabled=0"
    "mitigations=off"
    "nowatchdog"
    "preempt=full"
    "amd_pstate=active"
  ];

  # Same zram shape as the current Arch box: 25% of RAM, zstd.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 25;
    priority = 100;
  };

  # --- Nix ----------------------------------------------------------------
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [
      "root"
      "martin"
    ];

    # Keep build inputs/outputs alive for nix-direnv dev shells across GC.
    keep-outputs = true;
    keep-derivations = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  # Weekly nix-store --optimise; no need for auto-optimise-store on every build.
  nix.optimise.automatic = true;

  # Systemd's default is 10% of the filesystem (up to 4 GiB). This box journals
  # ~80 MB, so a flat 1 GiB keeps weeks of history without letting /var grow.
  services.journald.settings.Journal.SystemMaxUse = "1G";

  nixpkgs.config.allowUnfree = true;

  # Run prebuilt binaries (VS Code server, npm native modules, JetBrains
  # tooling) against the system loader instead of failing on missing /lib64.
  programs.nix-ld.enable = true;

  # Setcap dumpcap and create the "wireshark" group, instead of capturing as root.
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };

  # --- identity -----------------------------------------------------------
  networking.hostName = "corellia";
  networking.networkmanager.enable = true;

  # corellia has no wireless card (only enp5s0 + lo). NetworkManager's NixOS
  # module still forces networking.wireless.enable = true to run a
  # dbus-controlled wpa_supplicant, so without this override a WPA supplicant
  # sits in multi-user.target doing nothing. mkForce is required because that
  # assignment is not a mkDefault.
  networking.wireless.enable = lib.mkForce false;
  networking.firewall = {
    enable = true;
    # SSH, the unauthenticated OpenRGB SDK (6742) and the OpenCode web UI
    # (49374, password + one-time pairing link) are LAN-only.
    # 9898 = Backrest web UI (add here if you reach it from another host).
    #
    # Scoped to the onboard NIC's predictable name rather than opened on every
    # interface, because the X570 AORUS ELITE has no WiFi and enp5s0 is the only
    # way in. If that ever changes (USB/PCIe Ethernet, a renamed NIC), add the
    # new interface here: these ports close silently otherwise.
    interfaces."enp5s0".allowedTCPPorts = [
      22
      6742
      49374
    ];
  };
  services.openssh = {
    enable = true;
    openFirewall = false; # 22 is opened on enp5s0 above
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  time.timeZone = "Australia/Sydney";
  i18n.defaultLocale = "en_AU.UTF-8";
  i18n.extraLocaleSettings = {
    LC_TIME = "en_AU.UTF-8";
    LC_MONETARY = "en_AU.UTF-8";
    LC_MEASUREMENT = "en_AU.UTF-8";
  };
  console.keyMap = "us";

  # --- users --------------------------------------------------------------
  users.users.martin = {
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "input"
      "audio"
      "pipewire"
      "gamemode"
      "libvirtd"
      "wireshark"
      "openrazer"
      "moonshine"
    ];
    openssh.authorizedKeys.keys = [
      # From ~/.ssh/authorized_keys on the Arch install (1Password-backed key).
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOjmGHQL/Lxf+6DWaVRaL6cwB5lLz8zYYhLpayuhFeO3 me@martinbjeldbak.com"
      # windows11
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJT8COxse6v5R1s66CsppcCgdhCNBQ/uPJd4f9eE2CNH windows11"
    ];
  };
  users.mutableUsers = true;

  # Memory-safe sudo implementation; replaces security.sudo.
  security.sudo-rs = {
    enable = true;
    wheelNeedsPassword = true;
  };

  programs.zsh.enable = true;

  security.apparmor.enable = true;

  # Firmware updates for the board's NVMe/SSD/embedded controllers over LVFS.
  services.fwupd.enable = true;

  services.fstrim.enable = true;
  services.udisks2.enable = true;
  services.upower.enable = true;

  # Noctalia's power-profile widget/OSD needs a profile daemon; without it the
  # control center shows no profile. PPD drives the amd_pstate=active driver
  # already set on the kernel command line, and does not conflict with
  # scx-loader (sched_ext). `services.tuned` would be the alternative, but the
  # two are mutually exclusive and scx_lavd already covers the scheduler side.
  services.power-profiles-daemon.enable = true;

  environment.localBinInPath = true; # ~/.local/bin for GUI/systemd, not just zsh

  # --- baseline CLI -------------------------------------------------------
  environment.systemPackages = with pkgs; [
    btop
    curl
    file
    git
    htop
    jq
    less
    lsof
    pciutils
    rsync
    sysstat
    tree
    unzip
    usbutils
    wget
    yq
  ];
}
