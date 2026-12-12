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

  # oo7's NixOS module only hooks the `login` PAM service. greetd/ReGreet
  # authenticates through its own service, so wire the unlock up here too.
  security.pam.services.greetd.oo7.enable = true;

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

  # Vicinae runs as a session daemon; both `vicinae toggle` and `vicinae dmenu`
  # talk to it. The package ships this unit, but NixOS only auto-links system
  # units, so define the user unit here and start it with the session.
  systemd.user.services.vicinae = {
    description = "Vicinae Launcher Daemon";
    documentation = [ "https://docs.vicinae.com" ];
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    requires = [ "dbus.socket" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.vicinae}/bin/vicinae server --replace";
      ExecReload = "${pkgs.coreutils}/bin/kill -HUP $MAINPID";
      Restart = "always";
      RestartSec = 60;
      KillMode = "process";
    };
  };

  xdg.portal = {
    enable = true;
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = [ "termfilechooser" ];
      "org.freedesktop.impl.portal.Secret" = [ "oo7-portal" ];
    };
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      pkgs.xdg-desktop-portal-termfilechooser
    ];
  };

  # Terminal file chooser: apps get a Ghostty window running yazi. The wrapper
  # ships with the portal package; a user config in
  # ~/.config/xdg-desktop-portal-termfilechooser/ overrides this one.
  environment.etc."xdg/xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
    default_dir=$HOME
    env=TERMCMD=${pkgs.ghostty}/bin/ghostty -e
    env=PATH=${pkgs.yazi}/bin:/run/current-system/sw/bin:/usr/bin:/bin
    open_mode=suggested
    save_mode=suggested
  '';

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

  # Scanner support for simple-scan; sane-airscan covers network/eSCL devices.
  hardware.sane.enable = true;
  hardware.sane.extraBackends = [ pkgs.sane-airscan ];

  # capslock -> esc, as in /etc/keyd/default.conf
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.capslock = "esc";
    };
  };

  # --- GNOME bits used by the apps, not the shell --------------------------
  # services.gnome.gnome-keyring is deliberately not enabled: oo7 below owns
  # org.freedesktop.secrets. Running both would race for the D-Bus name.
  services.gvfs.enable = true;

  # --- secrets / peripherals ----------------------------------------------
  # oo7 is the freedesktop Secret Service implementation that replaced
  # gnome-keyring in GNOME OS and Fedora 45. Chrome, VS Code and libsecret
  # apps use it for their secret storage. 1Password remains the password
  # vault; it is not a Secret Service provider.
  services.oo7.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "martin" ];
  };
  programs._1password.enable = true; # CLI + shell integration
  programs.solaar.enable = true; # adds the Logitech udev rules
  hardware.logitech.wireless.enable = true;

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
    # Make GTK apps and Firefox use the portal (and therefore yazi) for file dialogs.
    GTK_USE_PORTAL = "1";
  };

  environment.systemPackages = with pkgs; [
    # Hyprland ecosystem
    cliphist
    grimblast # maintained screenshot helper (output/active/area)
    hypridle
    hyprlock
    hyprpaper
    hyprpicker
    hyprshutdown
    hyprsunset
    swaynotificationcenter
    waypaper
    wl-clipboard
    wlr-randr
    xclip

    # Terminals / launchers
    ghostty
    vicinae
    yazi # TUI file manager; also the portal file chooser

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
    simple-scan
    snapshot
    sushi
    totem

    # Misc desktop
    bluetui
    brightnessctl
    dualsensectl
    easyeffects
    gimp
    helvum
    libnotify
    libreoffice
    mpv
    nwg-look
    obsidian
    plex-desktop
    qpwgraph
    tecla
    thunderbird
    vlc
    xournalpp

    # Browsers (unfree, allowed in core.nix)
    firefox
    google-chrome
    microsoft-edge
  ];
}
