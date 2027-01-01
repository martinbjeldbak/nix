# Desktop: Noctalia greeter + Hyprland (uwsm), audio, Bluetooth, printing, keyd,
# fonts.
{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  services.libinput.enable = true;

  # --- session -------------------------------------------------------------
  # Noctalia Greeter: greetd + a minimal greeter that matches the shell's look,
  # with no GNOME Shell or Xorg server behind it. Rebuilds without a running
  # greeter fall back to a TTY.
  services.displayManager.noctalia-greeter = {
    enable = true;

    # Let the shell push its wallpaper and palette to the greeter without a
    # polkit prompt. This sync is appearance-only: it cannot change the session
    # command, so it cannot be used to run anything as the greeter.
    passwordlessSyncUsers = [ "martin" ];

    settings = {
      # Start on this account's password step instead of the user picker;
      # Esc returns to the picker.
      user.default = "martin";

      # Matches XCURSOR_SIZE=24 in ~/.config/uwsm/env and the GTK settings
      # (both deployed by Hjem), so the pointer does not change size at login.
      cursor.size = 24;
      # Hyprland's input.kb_layout is "us" only on purpose (hyprland.lua), so the
      # greeter offers the same single layout. Add ",dk" here and in Hyprland if
      # that ever changes; the two used to disagree.
      keyboard.layout = "us";
    };

    # The greeter is a native Wayland compositor, so it needs DRM access; the
    # video group removes seat-ACL failures as a mode.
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

  # Noctalia is the whole shell: bar, launcher, notifications, wallpaper,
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

  # Resuming from sleep with the output already DPMS-off leaves the panel black:
  # aquamarine restores the CRTC but never re-enables the connector's DPMS, and
  # Hyprland then keeps its remembered "off" state. Nothing forces a transition
  # later, so the session stays invisible until someone runs wlr-randr by hand.
  # misc.key_press_enables_dpms in hyprland.lua covers the input path; this pair
  # covers the resume path.
  #
  # wlr-randr speaks wlr-output-power-management, so the request goes through the
  # compositor instead of poking DRM directly, and an explicit off -> on is used
  # because a bare "on" is skipped while Hyprland's dpmsStatus is stale (it can
  # report DPMS on while the panel is in fact dark).
  systemd.user.services.wake-display = {
    description = "Re-enable the DP-3 output after resume from sleep";
    serviceConfig = {
      # oneshot runs multiple ExecStart lines in order.
      Type = "oneshot";
      ExecStart = [
        "${pkgs.coreutils}/bin/sleep 1" # let the CRTC restore settle first
        "-${pkgs.wlr-randr}/bin/wlr-randr --output DP-3 --off"
        "${pkgs.coreutils}/bin/sleep 0.5"
        "${pkgs.wlr-randr}/bin/wlr-randr --output DP-3 --on"
      ];
    };
  };

  # The user manager has no suspend.target (checked: systemd ships it only in the
  # system instance), so the resume hook has to be a system unit that asks the
  # user manager to run the unit above. Doing it that way keeps the Wayland
  # environment where uwsm put it: WAYLAND_DISPLAY is already exported into the
  # user manager, so nothing here has to guess the socket name.
  systemd.services.wake-display = {
    description = "Wake the display after resume from sleep";
    after = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    wantedBy = [
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    serviceConfig = {
      Type = "oneshot";
      # Resolve the uid at runtime: users.users.martin has no explicit uid here,
      # so config.users.users.martin.uid evaluates to null at build time.
      ExecStart = pkgs.writeShellScript "wake-display-trigger" ''
        exec ${pkgs.util-linux}/bin/runuser -u ${config.users.users.martin.name} -- env \
          XDG_RUNTIME_DIR=/run/user/$(${pkgs.coreutils}/bin/id -u ${config.users.users.martin.name}) \
          ${pkgs.systemd}/bin/systemctl --user start wake-display.service
      '';
    };
  };

  # Syncthing as a user unit: it picks up the existing identity and config.xml
  # from XDG state (~/.local/state/syncthing) because it runs with HOME set to
  # martin's home. No config is generated here; the GUI and API own config.xml.
  systemd.user.services.syncthing = {
    description = "Syncthing - Open Source Continuous File Synchronization";
    documentation = [ "man:syncthing(1)" ];
    after = [ "network.target" ];
    wantedBy = [ "default.target" ];
    # User units are global: the greeter's manager (uid 997, HOME=/var/empty)
    # starts them too and cannot create ~/.local, so it failed five times per
    # boot until start-limit-hit.
    unitConfig.ConditionUser = "martin";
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

  # bat's theme cache is a binary blob in ~/.cache/bat, so it cannot be
  # declared. Rebuild it at login: the Catppuccin themes are store symlinks, so
  # every theme bump changes their paths and leaves the cache stale — bat then
  # refuses to start ("binary caches ... are not compatible with this version")
  # and `cat` (aliased to bat) fails with it.
  systemd.user.services.bat-cache = {
    description = "Rebuild bat's theme cache";
    wantedBy = [ "default.target" ];
    # See syncthing above: skip it in the greeter's manager.
    unitConfig.ConditionUser = "martin";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bat}/bin/bat cache --build";
    };
  };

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

  # Default handler for PDFs, so Open in Luciole, Firefox's download list and
  # the file pickers all land in Darkline. The entry is named by the app's
  # BUNDLE_ID (apps/desktop/src/brand.rs -> "anomaly.darkline"), and the
  # package installs share/applications/anomaly.darkline.desktop.
  xdg.mime.defaultApplications = {
    "application/pdf" = [ "anomaly.darkline.desktop" ];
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

    # Razer Naga Trinity, 12-button side plate (the 3x4 grid).
    #
    # The plate's firmware speaks two interfaces: side buttons 1..11 send the
    # number-row keys 1..9, 0, minus on the if02 keyboard node, and button 12
    # sends BTN_SIDE (keyd's mouse1) on the mouse node. The ids end in keyd's
    # capability hash, which is what separates the three same-named Naga
    # interfaces; the 1532:0067 prefix alone would match all of them. Explicit
    # ids outrank default's "*", so these devices leave the default map and
    # the physical keyboard keeps its own number row and minus.
    #
    # mouse1 = kpplus makes keyd grab the mouse node as well and re-emit
    # pointer motion through its virtual pointer. Side effect: on the 2- and
    # 7-button plates the side back button (also BTN_SIDE) types kpplus.
    keyboards.razer-naga = {
      ids = [
        "1532:0067:7714fed4" # if02 keyboard: side buttons 1-11
        "1532:0067:76a19db9" # mouse: side button 12 (BTN_SIDE)
      ];
      settings.main = {
        "1" = "kp1";
        "2" = "kp2";
        "3" = "kp3";
        "4" = "kp4";
        "5" = "kp5";
        "6" = "kp6";
        "7" = "kp7";
        "8" = "kp8";
        "9" = "kp9";
        "0" = "kp0";
        minus = "kpminus";
        mouse1 = "kpplus";
      };
    };
  };

  users.groups.keyd = { };
  systemd.services.keyd.serviceConfig.Group = "keyd";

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

  # LocalSend: AirDrop-like file transfer to phones and other machines on the
  # LAN. openFirewall is off because the NixOS module opens 53317 on every
  # interface; the port is scoped to enp5s0 in modules/core.nix like the rest.
  programs.localsend = {
    enable = true;
    openFirewall = false;
  };

  # --- fonts ---------------------------------------------------------------
  # defaultFonts makes plain "sans-serif"/"serif"/"monospace" requests resolve
  # to these families instead of DejaVu; without it only apps that name a font
  # explicitly see the packages below.
  fonts = {
    packages = with pkgs; [
      corefonts
      font-awesome
      nerd-fonts.jetbrains-mono
      nerd-fonts.monaspice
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
    # Hyprland ecosystem. The shell itself (bar, launcher, notifications,
    # wallpaper, lock, idle, OSD, clipboard and the palette) is Noctalia,
    # installed by Hjem (home/martin.nix); the unit above runs the same
    # pkgs.noctalia build, so it is deliberately not duplicated here.
    wl-clipboard
    wlr-randr

    # Terminals / launchers
    # Tern, the multiplexing terminal and the one hyprland.lua launches. Not in
    # nixpkgs (that `tern` is jackc's Postgres migration tool), so it is built
    # from the `tern` flake input — upstream's own derivation, still an unmerged
    # PR. A source build with the self-updater disabled, so Renovate owns the
    # version.
    inputs.tern.packages.${pkgs.stdenv.hostPlatform.system}.default
    luciole # native Wayland file manager; also the portal Open/Save dialog
    yazi # TUI file manager (the portal picker is Luciole now, not this)

    # Agent tooling (the dotfiles themselves are deployed by Hjem).
    opencode
    opencode-desktop # Electron GUI client for the same agent
    omp

    polychromatic
    # PDF reader. Not in nixpkgs: built from the `darkline` flake input, which
    # is upstream's own derivation. A source build, so its update checker is
    # compiled out and Renovate owns the version.
    inputs.darkline.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Misc desktop
    bluetui
    brightnessctl
    # Cursor theme: puts catppuccin-frappe-mauve-cursors in XCURSOR_PATH. The
    # greeter names the same theme in its cursorTheme option above.
    (catppuccin-cursors.frappeMauve)
    # GTK theme named by ~/.config/gtk-3.0/settings.ini and ~/.gtkrc-2.0. The
    # nixpkgs build calls it catppuccin-frappe-flamingo-standard; the "+default"
    # suffix only appears when tweaks are passed.
    (catppuccin-gtk.override {
      variant = "frappe";
      accents = [ "flamingo" ];
    })
    # Icon theme named by the GTK/xsettingsd settings and read by Noctalia
    # (gtk-icon-theme-name). Without it only the empty hicolor fallback exists.
    papirus-icon-theme
    dualsensectl
    easyeffects
    gimp
    helvum
    libnotify
    libreoffice
    mpv
    nwg-look
    obsidian
    playerctl # media keys in hyprland.lua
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
    libation

    # Browsers (unfree, allowed in core.nix)
    firefox
    google-chrome
  ];
}
