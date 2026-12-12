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

    # Catppuccin Frappé GTK theme, matching the desktop (flamingo accent).
    # The module installs it into the system profile, which the `greeter` user
    # can read. nixpkgs' build drops the old `+default` suffix from the theme
    # directory name, so use the short name here.
    theme = {
      package = pkgs.catppuccin-gtk.override {
        accents = [ "flamingo" ];
        variant = "frappe";
      };
      name = "catppuccin-frappe-flamingo-standard";
    };

    # The cursor theme itself is installed in systemPackages below.
    cursorTheme.name = "catppuccin-frappe-mauve-cursors";

    settings = {
      # Skip the user/session pickers: auto-login the last user with their last
      # used session (Hyprland (uwsm-managed)) and only prompt for the password.
      # ReGreet still cancels rather than logging in if the account needs no auth.
      skip_selection = true;

      # ReGreet's dark-mode switch. The theme is dark already; this also covers
      # anything left to Adwaita (menus, tooltips, the file chooser).
      GTK.application_prefer_dark_theme = true;

      # Wallpaper. The path is interpolated so the image is copied into the Nix
      # store: the greeter runs as `greeter` and cannot read 0700 home dirs.
      background = {
        path = "${../assets/greeter-bg.jpg}";
        fit = "Cover";
      };

      appearance.greeting_msg = "Welcome back";

      # Clock pill on the top edge. One second is plenty for a minute display.
      widget.clock = {
        format = "%A, %H:%M";
        resolution = "1s";
      };
    };

    # Catppuccin card floating over the wallpaper. ReGreet tags both the login
    # card and the clock pill with the `background` class and gives them no IDs,
    # so the styling is structural: card and clock are the two GtkFrames, the
    # clock is the only one whose child is a label.
    extraCss = ''
      /* Catppuccin Frappé, matching the desktop's GTK theme. */
      @define-color cc_base    #303446;
      @define-color cc_mantle  #292c3c;
      @define-color cc_crust   #232634;
      @define-color cc_text    #c6d0f5;
      @define-color cc_subtext #a5adce;
      @define-color cc_surface #414559;
      @define-color cc_overlay #737994;
      @define-color cc_accent  #eebebe; /* flamingo */

      /* Visible while the wallpaper loads, or if it fails to load. */
      window.background {
        background-color: @cc_base;
        color: @cc_text;
      }

      frame.background {
        background-color: alpha(@cc_mantle, 0.88);
        border: 1px solid alpha(@cc_accent, 0.30);
        border-radius: 16px;
        box-shadow: 0 8px 32px alpha(@cc_crust, 0.55);
        padding: 8px;
      }

      label {
        color: @cc_text;
      }

      /* "User:" / "Session:" / password prompts. */
      frame.background > grid > label {
        color: @cc_subtext;
      }

      /* The greeting is the first label in the card's grid. */
      frame.background > grid > label:first-child {
        color: @cc_accent;
        font-size: 1.15em;
      }

      /* Clock: the card's frame holds a grid, the clock's holds a label. */
      frame.background > label {
        color: @cc_accent;
        font-size: 1.25em;
        font-weight: 500;
        padding: 2px 12px;
      }

      entry {
        background-color: alpha(@cc_surface, 0.85);
        border: 1px solid @cc_overlay;
        border-radius: 10px;
        min-height: 36px;
        padding: 4px 12px;
      }

      entry:focus,
      entry:focus-within {
        border-color: @cc_accent;
        box-shadow: inset 0 0 0 1px @cc_accent;
      }

      entry > text > selection {
        background-color: @cc_accent;
        color: @cc_crust;
      }

      combobox button {
        border-radius: 10px;
      }

      popover > contents {
        background-color: alpha(@cc_crust, 0.97);
        border: 1px solid @cc_surface;
        border-radius: 12px;
      }

      popover modelbutton:hover,
      popover modelbutton:selected {
        background-color: alpha(@cc_accent, 0.18);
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

  # Session daemons that Arch started from its packages' user units.
  services.hypridle.enable = true;

  systemd.user.services.hyprpaper = {
    description = "Hyprpaper";
    documentation = [ "https://wiki.hypr.land/Hypr-Ecosystem/hyprpaper/" ];
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    requires = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
    serviceConfig = {
      ExecStart = "${pkgs.hyprpaper}/bin/hyprpaper";
      Restart = "on-failure";
      Slice = "session.slice";
    };
  };

  systemd.user.services.swaync = {
    description = "SwayNC notification daemon";
    documentation = [ "https://github.com/ErikReider/SwayNotificationCenter" ];
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    unitConfig.ConditionEnvironment = "WAYLAND_DISPLAY";
    serviceConfig = {
      Type = "dbus";
      BusName = "org.freedesktop.Notifications";
      ExecStart = "${pkgs.swaynotificationcenter}/bin/swaync";
      ExecReload = "${pkgs.swaynotificationcenter}/bin/swaync-client --reload-config";
      Restart = "on-failure";
    };
  };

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
    # Units get coreutils/findutils/grep/sed/systemd on PATH only, but this
    # daemon launches whatever the .desktop entries say, and nearly every
    # Exec= in /run/current-system/sw/share/applications is a bare name
    # ("blueman-manager", "thunderbird"). Without the profile dirs every
    # launch died with "execve: No such file or directory".
    environment.PATH = lib.mkForce (
      "/run/current-system/sw/bin"
      + ":/etc/profiles/per-user/${config.users.users.martin.name}/bin"
      + ":${config.users.users.martin.home}/.local/bin"
    );
  };

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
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

  # capslock -> esc, as in /etc/keyd/default.conf
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.capslock = "esc";
    };
  };

  # --- GIO/GVFS for GTK apps and portals ------------------------------------
  # gnome-keyring is deliberately not enabled: oo7 below owns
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
  # defaultFonts makes plain "sans-serif"/"serif"/"monospace" requests resolve
  # to these families instead of DejaVu; without it only apps that name a font
  # explicitly see the packages below.
  fonts = {
    packages = with pkgs; [
      corefonts
      font-awesome
      nerd-fonts.jetbrains-mono
      nerd-fonts.monaspace
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      ibm-plex
      inter
      source-serif
    ];

    fontconfig.defaultFonts = {
      sansSerif = [
        "Inter"
        "IBM Plex Sans"
        "Noto Sans"
      ];
      serif = [
        "Source Serif 4"
        "IBM Plex Serif"
        "Noto Serif"
      ];
      monospace = [
        "JetBrainsMono Nerd Font"
        "IBM Plex Mono"
        "Noto Sans Mono"
      ];
      emoji = [ "Noto Color Emoji" ];
    };
  };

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
    opencode-desktop # Electron GUI client for the same agent
    polychromatic

    # Misc desktop
    bluetui
    brightnessctl
    # Cursor theme. The name (catppuccin-frappe-mauve-cursors) is referenced by
    # ~/.config/uwsm/env and the GTK settings; this only puts it in XCURSOR_PATH.
    (catppuccin-cursors.frappeMauve)
    dualsensectl
    easyeffects
    gimp
    helvum
    libnotify
    libreoffice
    mpv
    nwg-look
    obsidian
    # Plex's QtWebEngine GPU process can't create a shared EGL context on the
    # NVIDIA Wayland driver: the webview stays blank white and floods the log
    # with EGL_BAD_CONTEXT. The package's DISABLE_WAYLAND=1 is a no-op (the
    # binary never reads it) and the wrapper unsets QT_QPA_PLATFORM, so force
    # XWayland via extraEnv, which lands after that unset. Qt then uses xcb/GLX
    # and renders fine with GPU accel enabled.
    (plex-desktop.override {
      extraEnv = {
        QT_QPA_PLATFORM = "xcb";
      };
    })
    qpwgraph
    tecla
    thunderbird
    vesktop
    vlc
    xournalpp

    # Browsers (unfree, allowed in core.nix)
    firefox
    google-chrome
  ];
}
