# Core system: identity, locale, users, bootloader, kernel policy, Nix hygiene.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  # Login shell for the Home Assistant service account: see the users section.
  # The shellPath attribute is what makes it a "shell package": NixOS turns it
  # into /run/current-system/sw${shellPath}, so the wrapper is also installed
  # into the system profile (environment.systemPackages below).
  haShell =
    (pkgs.writeShellScriptBin "homeassistant-shell" ''
      export PATH=/run/current-system/sw/bin:$PATH
      exec ${pkgs.bash}/bin/bash "$@"
    '').overrideAttrs
      (_: {
        shellPath = "/bin/homeassistant-shell";
      });
in
{
  system.stateVersion = "26.11";

  # --- boot ---------------------------------------------------------------
  #
  # Secure Boot via lanzaboote. It takes over the ESP (boot.loader.external):
  # each generation becomes a signed UKI in /boot/EFI/Linux, alongside a
  # signed copy of systemd-boot, and stale entries are pruned by the same
  # configurationLimit as before.
  #
  # The signing keys are deliberately not in the flake. `sbctl create-keys`
  # writes them to /var/lib/sbctl (root-only), which is why enabling this on a
  # fresh install is a manual second step: lzbt signs at install time, so the
  # keys have to exist before the first switch that enables it, and the
  # firmware has to be in Setup Mode (`sbctl enroll-keys --microsoft`) before
  # Secure Boot is switched on in the BIOS. Keeping the Microsoft keys is what
  # lets the RTX 3080's signed option ROM load.
  #
  # Nothing else changes under Secure Boot: nixpkgs leaves
  # CONFIG_LOCK_DOWN_IN_EFI_SECURE_BOOT unset, so the kernel does not enter
  # lockdown and the out-of-tree modules (nvidia-open, it87, openrazer,
  # ntsync) keep loading. The chain that is actually verified stops at the UKI.
  #
  # The ESP lives on nvme0n1p2 (1 GB), the same disk as root, so the 970 EVO
  # Plus boots on its own. Keep a live USB around anyway; a UKI is ~45 MB and
  # four of them fit comfortably.
  boot.loader = {
    efi.canTouchEfiVariables = true;

    # Lanzaboote installs the loader now, so the systemd-boot module must stay
    # off or both would write to the ESP. The two options below are still the
    # source of truth: lanzaboote copies `editor` into loader.conf and defaults
    # its own configurationLimit to this one.
    systemd-boot = {
      enable = lib.mkForce false;

      # NixOS defaults this to true: without it anyone standing at the boot menu
      # can add init=/bin/sh and walk away with a root shell. Recovery is still
      # a live ISO away.
      editor = false;

      configurationLimit = 4;
    };
  };

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
  };

  # Measured boot: the firmware's and the stub's measurements become a
  # systemd-pcrlock policy (PCR 4 = UKI/kernel/initrd, PCR 7 = the Secure Boot
  # policy), which is what lets the TPM attest to this exact boot chain rather
  # than merely record it. Nothing consumes the policy yet — root and /home are
  # unencrypted and there is no attestation server — so this buys tamper
  # evidence and groundwork, not access control. Any boot-chain change rewrites
  # it: lzbt re-runs make-policy on every switch and
  # systemd-pcrlock-make-policy.service at boot. PCR 0/1/2 are deliberately left
  # out because they churn on every BIOS update. The policy itself lives in
  # /var/lib/{systemd/pcrlock.json,pcrlock.d}, outside the flake.
  #
  # 4 generations is also the hard ceiling pcrlock allows on the ESP (asserted
  # by the module, and why configurationLimit stays at 4 above).
  boot.lanzaboote.measuredBoot = {
    enable = true;
    pcrs = [
      4
      7
    ];
  };

  # boot.kernelPackages is left at the NixOS default (pkgs.linuxPackages): the
  # lowest-risk choice with nvidia-open, whose module can lag behind
  # linuxPackages_latest. Set boot.kernelPackages = pkgs.linuxPackages_latest
  # if you want the newer graphics stack and are willing to debug the
  # occasional mismatch.

  boot.kernelParams = [
    "zswap.enabled=0"
    "mitigations=off"
    "nowatchdog"
    "preempt=full"
    "amd_pstate=active"
  ];

  # zstd zram; the algorithm, the 50%-of-RAM cap and the priority are all
  # nixpkgs defaults. A smaller cap (25%) overflows past ~6.5G of parked pages,
  # at which point the kernel evicts page cache (i.e. game assets) instead.
  zramSwap.enable = true;

  # On-disk overflow tier, deliberately left unprioritised so the kernel only
  # reaches for it once the compressed pool is genuinely full instead of
  # evicting page cache (game assets) under pressure: an unprioritised swap
  # device gets a negative priority, below zram's default of 5.
  # nixpkgs detects the btrfs parent and creates the file with
  # `btrfs filesystem mkswapfile` (preallocated + NOCOW, as btrfs requires).
  # Kept at / rather than /var/lib/swap so the parent directory always exists:
  # the generated mkswap unit has DefaultDependencies=no, so it would race
  # systemd-tmpfiles-setup if it needed a directory created there.
  swapDevices = [
    {
      device = "/swapfile";
      size = 8192; # MiB
    }
  ];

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

  # /share/doc installs every package's `doc` output, which makes this
  # nixos-unstable revision build Python 3.14's HTML docs — those fail with the
  # shipped Sphinx 9.2.0 (missing tools/static/search_scorer.js). Man pages and
  # info stay enabled.
  documentation.doc.enable = false;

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
    # SSH, the unauthenticated OpenRGB SDK (6742) and the OpenCode web UI
    # (49374, password + one-time pairing link) are LAN-only.
    # 9898 = Backrest web UI (add here if you reach it from another host).
    # 53317 = LocalSend (TCP for transfers, UDP for discovery multicast).
    #
    # Scoped to the onboard NIC's predictable name rather than opened on every
    # interface, because the X570 AORUS ELITE has no WiFi and enp5s0 is the only
    # way in. If that ever changes (USB/PCIe Ethernet, a renamed NIC), add the
    # new interface here: these ports close silently otherwise. This is also
    # why programs.localsend.openFirewall is off (modules/desktop.nix): that
    # option opens its ports on every interface.
    interfaces."enp5s0".allowedTCPPorts = [
      22
      6742
      49374
      53317
    ];
    interfaces."enp5s0".allowedUDPPorts = [
      53317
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
  # Every other locale category (LC_TIME, LC_MONETARY, ...) falls back to LANG.
  i18n.defaultLocale = "en_AU.UTF-8";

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
      # 1Password-backed key.
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOjmGHQL/Lxf+6DWaVRaL6cwB5lLz8zYYhLpayuhFeO3 me@martinbjeldbak.com"
      # windows11
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJT8COxse6v5R1s66CsppcCgdhCNBQ/uPJd4f9eE2CNH windows11"
    ];
  };

  # Home Assistant (the k8s pod at 192.168.20.21) suspends this box when the
  # "Gaming PC" switch is flipped in Apple Home: it SSHes in as homeassistant
  # with /config/id_ed25519 and runs `systemctl suspend -i`. The account has to
  # be declared here, or sshd answers "Invalid user homeassistant" and the
  # switch silently does nothing. It is a machine account with no home
  # directory, like sshd/nscd; the key below lands in
  # /etc/ssh/authorized_keys.d/homeassistant.
  #
  # The shell is a wrapper, not pkgs.bash: sshd runs `exec_command` through the
  # login shell non-interactively, so no rc file is read and the PATH stays
  # sshd's compiled-in /usr/bin:/bin:/usr/sbin:/sbin (which on NixOS has
  # neither systemctl nor pkcheck). Prepending the system profile fixes it
  # without touching sshd's PATH for every other SSH session.
  users.groups.homeassistant.gid = 982;
  users.users.homeassistant = {
    isSystemUser = true;
    uid = 982;
    group = "homeassistant";
    home = "/var/empty";
    createHome = false;
    shell = haShell;
    openssh.authorizedKeys.keys = [
      # /config/id_ed25519.pub from the Home Assistant pod.
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHKB/AjcP/oaWK7LRMD8Ny38bvYStOnlvgcLLv9RAAAC root@f91589cb644f"
    ];
  };

  # An SSH session is inactive, so logind's implicit policy for suspend is
  # auth_admin_keep. Grant that one action to the HA account only; nothing
  # else (poweroff, reboot, hibernate) is allowed.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id.indexOf("org.freedesktop.login1.suspend") === 0 &&
          subject.user === "homeassistant") {
        return polkit.Result.YES;
      }
    });
  '';

  # Valid login shells are listed in /etc/shells; register the wrapper above.
  environment.shells = [ haShell ];

  # Memory-safe sudo implementation; replaces security.sudo. wheelNeedsPassword
  # and users.mutableUsers both default to true, so neither is set explicitly.
  security.sudo-rs.enable = true;

  programs.zsh.enable = true;

  security.apparmor.enable = true;

  # Firmware updates for the board's NVMe/SSD/embedded controllers over LVFS.
  services.fwupd.enable = true;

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

    # Makes /run/current-system/sw/bin/homeassistant-shell exist, which is what
    # the HA account's shellPath resolves to.
    haShell

    # Secure Boot debugging: `sbctl status`, `sbctl verify`, `sbctl enroll-keys`.
    # The keys themselves live in /var/lib/sbctl, not in the flake.
    sbctl
  ];
}
