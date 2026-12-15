# Desktop: Noctalia greeter + Hyprland (uwsm), audio, Bluetooth, printing, keyd,
# fonts.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  services.libinput.enable = true;

  # --- session -------------------------------------------------------------
  # Noctalia Greeter: greetd + a minimal greeter that matches the shell's look.
  # Replaces GDM, which dragged in GNOME Shell and a full Xorg server just to
  # draw a login box, and then ReGreet (greetd + cage + a Catppuccin GTK theme +
  # ~80 lines of hand-written CSS that had to be kept in sync with the desktop
  # by hand). Rebuilds without a running greeter fall back to a TTY.
  services.displayManager.noctalia-greeter = {
    enable = true;

    # Let the shell push its wallpaper and palette to the greeter without a
    # polkit prompt. This sync is appearance-only: it cannot change the session
    # command, so it cannot be used to run anything as the greeter.
    passwordlessSyncUsers = [ "martin" ];

    settings = {
      # Matches XCURSOR_SIZE=24 in ~/.config/uwsm/env and the GTK settings
      # (both deployed by Hjem), so the pointer does not change size at login.
      cursor.size = 24;
      # Hyprland's input.kb_layout is "us" only on purpose (hyprland.lua), so the
      # greeter offers the same single layout. Add ",dk" here and in Hyprland if
      # that ever changes; the two used to disagree.
      keyboard.layout = "us";
    };

    # The greeter is a native Wayland compositor, so it needs DRM access; the
    # video group removes seat-ACL failures as a mode. Cursor theme matches the
    # desktop's (named in the GTK settings and ~/.config/uwsm/env).
    cursorTheme = {
      package = pkgs.catppuccin-cursors.frappeMauve;
      name = "catppuccin-frappe-mauve-cursors";
    };
  };

  # oo7's NixOS module only hooks the `login` PAM service. greetd authenticates
  # through its own service, so wire the unlock up here too.
  security.pam.services.greetd.oo7.enable = true;

  # The greeter runs its own Wayland compositor and needs DRM access. logind
  # normally grants it via seat ACLs, but the video group removes that as a
  # failure mode. greetd creates this account; we only add the group.
  users.users.greeter.extraGroups = [ "video" ];

  programs.hyprland = {
    enable = true;
    withUWSM = true;

    # Default: Hyprland from nixpkgs-unstable (binary-cached, no compiling).
    #
    # To track the latest git commit instead, add to flake.nix:
    #   inputs.hyprland.url = "github:hyprwm/Hyprland";
    # then uncomment (see https://wiki.hypr.land/nix/installing-hyprland-on-nixos/):
    #
    # package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    # portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
  };

  # Waybar retired: Noctalia draws the bar (see the noctalia.service unit).
  # Hypridle is gone too (see below). Neither is enabled anywhere, and NixOS
  # defaults both off, so there are no `= false` lines to keep. To revert, add
  # programs.waybar.enable / services.hypridle.enable back here plus the
  # swaync/hyprpaper units from git history.
  #
  # Idle handling moved to Noctalia ([idle.behavior.*] in its config.toml),
  # which also owns the lock screen that hypridle used to call hyprlock for.

  # Noctalia is the whole shell now: bar, launcher, notifications, wallpaper,
  # lock screen, idle, clipboard, OSDs and the palette generator. Started as a
  # Type=notify user unit rather than from hyprland.lua, which is what upstream
  # recommends for uwsm-managed Hyprland: the session target only becomes ready
  # once Noctalia is listening, so XDG autostart apps can register with the
  # systray instead of racing it.
  systemd.user.services.noctalia = {
    description = "Noctalia Wayland shell";
    documentation = [ "https://docs.noctalia.dev" ];
    partOf = [ "graphical-session.target" ];
    before = [ "graphical-session.target" ];
    # uwsm exports WAYLAND_DISPLAY and friends here, i.e. the compositor is up.
    after = [ "wayland-session-waitenv.service" ];
    wantedBy = [ "wayland-session@hyprland.desktop.target" ];
    serviceConfig = {
      Type = "notify";
      ExecStart = "${pkgs.noctalia}/bin/noctalia";
      Restart = "on-failure";
    };
    # Apps launched from Noctalia inherit this environment; without a PATH that
    # includes the system profile, bare-name Exec= lines fail to spawn.
    environment.PATH = lib.mkForce (
      "/run/current-system/sw/bin"
      + ":/etc/profiles/per-user/${config.users.users.martin.name}/bin"
      + ":${config.users.users.martin.home}/.local/bin"
    );
  };

  # Theme is declared in Nix, not chosen in the GUI. Settings → Appearance
  # writes ~/.local/state/noctalia/settings.toml, which loads *after*
  # config.toml and wins, so a GUI click would silently beat a declarative
  # [theme]. This oneshot re-asserts the Nix palette once Noctalia is up:
  #   - ~/.config/noctalia/palettes/catppuccin-frappe.json is linked from this
  #     repo by Hjem (home/martin.nix) and carries both variants (Frappé dark,
  #     Latte light) plus real Catppuccin terminal colours,
  #   - `color-scheme-set custom …` also persists to settings.toml, so a
  #     Noctalia restart (Restart=on-failure above) keeps the same theme.
  # GUI colour changes still apply immediately, but are reverted at next login.
  systemd.user.services.noctalia-theme = {
    description = "Apply the Nix-declared Noctalia palette";
    partOf = [ "graphical-session.target" ];
    after = [ "noctalia.service" ];
    wantedBy = [ "wayland-session@hyprland.desktop.target" ];
    serviceConfig = {
      Type = "oneshot";
      # oneshot runs multiple ExecStart lines in order
      ExecStart = [
        "${pkgs.noctalia}/bin/noctalia msg color-scheme-set custom catppuccin-frappe"
        "${pkgs.noctalia}/bin/noctalia msg theme-mode-set auto"
      ];
    };
  };

  # Syncthing as a user unit, replacing home-manager's services.syncthing.
  # The module wrote no config here (overrideDevices/overrideFolders were false),
  # so this is the same invocation: it picks up the existing identity and
  # config.xml from XDG state (~/.local/state/syncthing) because it runs with
  # HOME set to martin's home.
  systemd.user.services.syncthing = {
    description = "Syncthing - Open Source Continuous File Synchronization";
    documentation = [ "man:syncthing(1)" ];
    after = [ "network.target" ];
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.syncthing}/bin/syncthing serve --no-browser --no-restart --no-upgrade --gui-address=127.0.0.1:8384";
      Restart = "on-failure";
      RestartForceExitStatus = [
        3
        4
      ];
      SuccessExitStatus = [
        3
        4
      ];
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      NoNewPrivileges = true;
      PrivateUsers = true;
      RestrictNamespaces = true;
      SystemCallArchitectures = "native";
      SystemCallFilter = [ "@system-service" ];
    };
  };

  # Retired in favour of Noctalia. Both the units and the packages are gone
  # from this file; git history has them if a single piece is ever wanted back:
  #   hyprpaper.service  -> [wallpaper] + [wallpaper.automation]
  #   swaync.service     -> [notification] enable_daemon
  #   matugen-wallpaper  -> [theme] source = "wallpaper" + [theme.templates]
  #   vicinae.service    -> [shell.launcher], bound with `noctalia msg`
  #   hypridle + hyprlock-> [idle.behavior.*] + [lockscreen]

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      # Luciole (Noctalia's file manager) draws the Open/Save dialogs in the
      # session itself; gtk stays as the fallback if the backend is missing.
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
      "org.freedesktop.impl.portal.Secret" = [ "oo7-portal" ];
    };
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      # Registers share/xdg-desktop-portal/portals/luciole.portal so the
      # frontend can find the backend. Being in systemPackages is not enough:
      # the portal service only scans extraPortals.
      pkgs.luciole
    ];
  };

  # --- audio ---------------------------------------------------------------
  # PipeWire replaces PulseAudio entirely; services.pulseaudio is left unset
  # because it already defaults to false.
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
    # Make GTK apps and Firefox use the portal (and therefore Luciole's picker)
    # for file dialogs.
    GTK_USE_PORTAL = "1";
  };

  environment.systemPackages = with pkgs; [
    # Hyprland ecosystem
    # Noctalia replaced: hyprlock, hyprpaper, swaync, matugen, waypaper,
    # cliphist, grimblast (screenshots), hyprsunset (night light),
    # hyprshutdown (session menu) and hyprpicker (color pick).
    # The shell itself: bar, launcher, notifications, wallpaper, lock, idle,
    # OSD, clipboard and the palette. Installed by Hjem
    # (home/martin.nix); the unit below runs the same pkgs.noctalia build, so
    # it is deliberately not duplicated here.
    wl-clipboard
    wlr-randr

    # Terminals / launchers
    ghostty
    luciole # native Wayland file manager; also the portal Open/Save dialog
    yazi # TUI file manager (the portal picker is Luciole now, not this)

    # Agent tooling (the dotfiles themselves are deployed by Hjem). The old
    # chezmoi source is kept at ~/.local/share/chezmoi as plain files; never
    # run a chezmoi release against this home, it would fight Hjem.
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
