# Desktop: GDM + Hyprland (uwsm), audio, Bluetooth, printing, keyd, fonts.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  services.libinput.enable = true;

  # --- session -------------------------------------------------------------
  # greetd + ReGreet: Wayland greeter under cage. Replaces GDM, which dragged
  # in GNOME Shell and a full Xorg server just to draw a login box.
  services.displayManager.regreet = {
    enable = true;
    # Minimal Frappé styling; deliberately not touching theme packages so a
    # mismatched theme name can't leave you without a login screen.
    extraCss = ''
      window, .background {
        background-color: #303446; /* Catppuccin Frappé base */
        color: #c6d0f5;            /* Catppuccin Frappé text */
      }
    '';
  };

  # GDM used to unlock the login keyring through its own PAM service.
  security.pam.services.greetd.enableGnomeKeyring = true;

  # cage (the greeter's Wayland compositor) needs DRM access. logind normally
  # grants it via seat ACLs, but the video group removes that as a failure mode.
  users.users.greeter.extraGroups = [ "video" ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true;

    # Default: Hyprland from nixpkgs-unstable (binary-cached, no compiling).
    #
    # To track the latest git commit instead, add to flake.nix:
    #   inputs.hyprland.url = "github:hyprwm/Hyprland";
    # then uncomment (see https://wiki.hypr.land/nix/installing-hyprland-on-nixos/):
    #
    # package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    # portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
  };

  programs.waybar.enable = true;

  xdg.portal = {
    enable = true;
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
    };
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # --- audio ---------------------------------------------------------------
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- peripherals ---------------------------------------------------------
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;

  services.printing.enable = true;
  services.printing.drivers = [ pkgs.epson-escpr ];

  # capslock -> esc, as in /etc/keyd/default.conf
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.capslock = "esc";
    };
  };

  # --- GNOME bits used by the apps, not the shell --------------------------
  services.gnome.gnome-keyring.enable = true;
  services.gvfs.enable = true;

  # --- secrets / peripherals ----------------------------------------------
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "martin" ];
  };
  programs._1password.enable = true; # CLI + shell integration
  programs.solaar.enable = true; # adds the Logitech udev rules
  hardware.logitech.wireless.enable = true;

  # --- Flatpak -------------------------------------------------------------
  # All four apps are *system*-installed on Arch (/var/lib/flatpak), so the
  # apps themselves do not survive the switch — but their data in ~/.var/app
  # does, because that is in the shared /home. nixpkgs' services.flatpak has no
  # package/remote options, so a one-shot installs them idempotently.
  services.flatpak.enable = true;

  systemd.services.flatpak-corellia-apps = {
    description = "Install corellia Flatpak apps from Flathub";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      flatpak remote-add --if-not-exists flathub \
        https://dl.flathub.org/repo/flathub.flatpakrepo || true
      flatpak install -y --system flathub \
        tv.plex.PlexDesktop \
        com.kagi.OrionGtk \
        com.cakewallet.CakeWallet \
        com.github.tchx84.Flatseal || true
    '';
  };

  # --- fonts ---------------------------------------------------------------
  fonts.packages = with pkgs; [
    corefonts
    font-awesome
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
  };

  environment.systemPackages = with pkgs; [
    # Hyprland ecosystem
    cliphist
    grim
    grimblast
    hypridle
    hyprlock
    hyprpaper
    hyprpicker
    hyprshot
    hyprsunset
    slurp
    swaynotificationcenter
    tofi
    waypaper
    wl-clipboard
    wlr-randr
    wofi
    xclip

    # Terminals / launchers
    ghostty
    vicinae

    # Dotfile and agent tooling (dotfiles stay chezmoi-managed for now)
    chezmoi
    opencode
    polychromatic

    # GNOME apps you actually use
    baobab
    evince
    gnome-calculator
    gnome-calendar
    gnome-characters
    gnome-clocks
    gnome-connections
    gnome-disk-utility
    gnome-font-viewer
    gnome-logs
    gnome-maps
    gnome-music
    gnome-system-monitor
    gnome-text-editor
    gnome-weather
    loupe
    nautilus
    seahorse
    simple-scan
    snapshot
    sushi
    totem

    # Misc desktop
    brightnessctl
    dualsensectl
    easyeffects
    gnome-extension-manager
    gimp
    gnome-tweaks
    helvum
    libreoffice
    mpv
    nwg-look
    obs-studio
    obsidian
    qpwgraph
    solaar
    tecla
    thunderbird
    vlc
    xournalpp
    yubikey-manager

    # Browsers (unfree, allowed in core.nix)
    firefox
    google-chrome
    microsoft-edge
  ];
}
