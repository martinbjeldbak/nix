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
    auto-optimise-store = true;
    trusted-users = [
      "root"
      "martin"
    ];

    # Only needed if you switch Hyprland to the upstream flake
    # (modules/desktop.nix); harmless otherwise.
    substituters = [ "https://hyprland.cachix.org" ];
    trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM5YPp6LD+X7tj0=" ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.optimise.automatic = true;

  nixpkgs.config.allowUnfree = true;

  # --- identity -----------------------------------------------------------
  networking.hostName = "corellia";
  networking.networkmanager.enable = true;
  networking.firewall = {
    enable = true;
    # 22 = sshd, 6742 = OpenRGB SDK server for the Home Assistant integration.
    # 9898 = Backrest web UI (uncomment if you reach it from another host).
    allowedTCPPorts = [
      22
      6742
    ];
  };
  services.openssh.enable = true;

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
    # Add your own public keys here, or leave sshd key-only access to Arch.
    # openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAA... martin@corellia" ];
  };
  users.mutableUsers = true;
  security.sudo.wheelNeedsPassword = true;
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
