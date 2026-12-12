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
  networking.firewall = {
    enable = true;
    # SSH, the unauthenticated OpenRGB SDK (6742) and the OpenCode web UI
    # (49374, password + one-time pairing link) are LAN-only.
    # 9898 = Backrest web UI (add here if you reach it from another host).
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
  services.fstrim.enable = true;
  services.udisks2.enable = true;
  services.upower.enable = true;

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
