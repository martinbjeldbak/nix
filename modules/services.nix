# Hardware-facing services: RGB, cooling, game streaming, backups.
{
  config,
  pkgs,
  lib,
  ...
}:

let
  # Box art is versioned in the repo rather than taken from package outputs.
  # Moonshine rejects SVG and pads these square PNGs onto its 600x801 canvas.
  icons = ../assets/moonshine;

  steamBigPicture = [
    (lib.getExe pkgs.steam)
    "steam://open/bigpicture"
  ];
in
{
  # --- RGB ----------------------------------------------------------------
  # The NixOS module runs the SDK server as root with state in /var/lib/OpenRGB.
  # Profiles live in /var/lib/OpenRGB/profiles/ (OpenRGB.json sits next to
  # them), so the A1 comes up in the Catppuccin scene instead of its firmware
  # rainbow until Home Assistant or a profile select takes over.
  services.hardware.openrgb = {
    enable = true;
    server = {
      host = "0.0.0.0"; # Home Assistant's OpenRGB integration connects remotely
      port = 6742;
    };

    # Bare profile name, no extension: OpenRGB 1.1 appends ".json" itself in
    # ReadProfileJSON(), so "cc-frappe.json" would look for cc-frappe.json.json.
    startupProfile = "cc-frappe";
  };

  hardware.openrazer = {
    enable = true;
    users = [ "martin" ];
  };

  # --- cooling ------------------------------------------------------------
  programs.coolercontrol.enable = true;

  # --- game streaming -----------------------------------------------------
  # The NixOS module runs Moonshine with the config generated from `settings`,
  # not ~/.config/moonshine/config.toml. That directory is still used for
  # cert.pem/key.pem, and pairing data stays in
  # ~/.local/share/moonshine/state.toml on purpose: it contains client
  # certificates and must not enter the Nix store.
  #
  # The module is upstream's (see hosts/corellia/default.nix), because 0.23 runs
  # a pipewire and wireplumber of its own per session and the unit's PATH has to
  # contain them; nixpkgs' 0.22 module only puts `extraPackages` there.
  #
  # Commands are store paths, so they survive upgrades; nothing here relies on
  # /usr/bin.
  services.moonshine = {
    enable = true;
    user = "martin";

    # The 0.23 module orders the unit after user@<uid>.service and asserts on a
    # concrete uid. users.users.martin declares no uid (see modules/desktop.nix),
    # so it cannot derive one. 1000 is what update-users-groups assigns.
    uid = 1000;

    settings = {
      name = "Moonshine";
      address = "0.0.0.0";
      inhibit_sleep = true;

      # No [webserver] table: leaving it out applies the upstream defaults
      # (ports 47989/47984, pairing on, certs in ~/.config/moonshine).
      # A partial table would fail: WebserverConfig has no serde(default).

      stream = {
        port = 48010;
        timeout = 60;

        video = {
          port = 47998;
          fec_percentage = 5;
          encrypt = false;
          log_frame_spikes = true;
          rate_control = "vbr";
          # Measure each HDR picture's light so the stream carries HDR10+ (and
          # Nightjar picks Dolby Vision on the Apple TV). SDR streams are not
          # affected.
          dynamic_hdr = true;
        };

        audio = {
          port = 48000;
          microphone = false;
        };

        control = {
          port = 47999;
          gamepad.home_button = {
            hold_ms = 0;
            rumble_duration_ms = 50;
            rumble_intensity = 0.5;
            suppress_home = false;
          };
        };
      };

      # Instant Replay and clip recording, kept in ~/Videos/Moonshine by
      # default (XDG video dir). The buffer is only armed for Nightjar clients;
      # Moonlight clients ignore it. 30 s ring, 20 GB quota, keyframe every 2 s.
      dvr.enabled = true;

      # The control panel: one-time PIN pairing, per-device permissions and
      # limits on the Clients page, which is what the Nightjar clients use.
      # Without a wider range it only listens on loopback; anyone inside an
      # allowed range can edit the configuration and run commands as martin, so
      # this is the TRUSTED VLAN only. Loopback stays listed because setting the
      # list replaces the default rather than adding to it.
      ui.allowed_networks = [
        "127.0.0.1/32"
        "::1/128"
        "192.168.20.0/24"
      ];

      application = [
        # Steam runs in a profile: a home folder of its own, mounted over ~ in
        # the sandbox. Steam allows one instance per home, so without this a
        # stream's launch lands in the desktop's Steam and opens Big Picture
        # there (upstream #134) — which is why this entry used to shut a desktop
        # Steam down first. With the profile the two clients do not see each
        # other, so the desktop's Steam can stay open and play its own thing.
        # Log in inside the stream once; Steam keeps the login in the profile.
        # The same account is fine: Steam plays one game per account at a time,
        # so the desktop should sit in the library while the stream plays.
        {
          title = "Steam";
          boxart = "${icons}/steam.png";
          command = steamBigPicture;
          steam_integration = true;
          profile = "steam";
          launch_timeout_secs = 2;
          host_gamepads = true;
        }
        {
          title = "ES-DE";
          boxart = "${icons}/es-de.png";
          command = [
            (lib.getExe pkgs.es-de)
            "--no-splash"
          ];
          env.SDL_AUDIODRIVER = "pulseaudio";
          host_gamepads = true;
        }
        {
          title = "RetroArch";
          boxart = "${icons}/retroarch.png";
          command = [ (lib.getExe pkgs.retroarch) ];
          launch_timeout_secs = 2;
        }
        {
          title = "Dolphin";
          boxart = "${icons}/dolphin.png";
          command = [ (lib.getExe pkgs.dolphin-emu) ];
          host_gamepads = true;
        }
        {
          title = "PCSX2";
          boxart = "${icons}/pcsx2.png";
          command = [ (lib.getExe pkgs.pcsx2) ];
          host_gamepads = true;
        }
        {
          title = "RPCS3";
          boxart = "${icons}/rpcs3.png";
          command = [ (lib.getExe pkgs.rpcs3) ];
          host_gamepads = true;
        }
      ];

      application_scanner = [
        {
          type = "heroic";
          config_dir = "$HOME/.config/heroic";
          command = [
            (lib.getExe pkgs.heroic)
            "--no-gui"
            "heroic://launch?appName={app_name}&runner={runner}"
          ];
          launch_timeout_secs = 2;
        }
      ];

      compositor = {
        hdr = true;
        pool_size = 2;
        keyboard = {
          layout = "us";
          variant = "";
          model = "";
        };
      };
    };
  };

  # The 0.23 module only offers a blanket `openFirewall`; keep the ports on the
  # LAN NIC like the old `firewallInterfaces` did, so they stay closed on
  # tailscale0 and the container bridges. These are the module's defaults plus
  # the overrides above.
  networking.firewall.interfaces.enp5s0 = {
    allowedTCPPorts = [
      47989 # HTTP pairing/discovery
      47984 # HTTPS
      47990 # control panel (one-time PIN, per-device permissions)
      48010 # RTSP
      5533 # atvloadly, the Apple TV sideloading UI
    ];
    allowedUDPPorts = [
      5353 # mDNS
      47990 # control panel / browser stream
      47998 # video
      47999 # control
      48000 # audio
    ];
  };

  # The 0.23 module already orders the unit after user@1000.service, which
  # creates /run/user/1000. Keep this as belt and braces for the older failure
  # ("Runtime directory does not exist: /run/user/1000"): the instance is named
  # after the user, not the uid, so %i cannot be used here.
  systemd.services."moonshine@martin" = {
    wants = [ "user-runtime-dir@1000.service" ];
    after = [ "user-runtime-dir@1000.service" ];
  };

  # Steam's game library, reachable from a Moonshine profile. A profile is a
  # home folder of its own mounted over ~, so it hides ~/.local/share/Steam and
  # with it the 845 GB library; everything outside the home stays visible in the
  # sandbox (it binds the whole root). This bind puts the same steamapps on a
  # path outside the home, so the stream's Steam adds it once as a library
  # folder (Settings -> Storage -> Add Drive, /home/steam-library) and shares the
  # installed games and Proton prefixes with the desktop Steam instead of
  # downloading them again. Nothing is copied: same files, two library paths.
  fileSystems."/home/steam-library/steamapps" = {
    device = "/home/martin/.local/share/Steam/steamapps";
    fsType = "none";
    options = [
      "bind"
      # The source lives on /home, so order this after home.mount; otherwise it
      # could bind the empty directory under the mount point.
      "x-systemd.requires-mounts-for=/home/martin/.local/share/Steam/steamapps"
      # A missing Steam folder must not take the boot down with it.
      "nofail"
    ];
  };

  # --- backups ------------------------------------------------------------
  # Backrest has a package but no NixOS module, so declare it here as a system
  # service running as martin. It reuses ~/.config/backrest.
  systemd.services.backrest = {
    description = "Backrest backup orchestrator";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    environment = {
      HOME = "/home/martin";
      BACKREST_RESTIC_COMMAND = "${pkgs.restic}/bin/restic";
    };
    serviceConfig = {
      Type = "simple";
      User = "martin";
      Group = "users";
      Restart = "on-failure";
      ExecStart = "${pkgs.backrest}/bin/backrest";
    };
  };

  # --- notes backup -------------------------------------------------------
  # The Obsidian vault in ~/Documents/main is a git repo (martinbjeldbak/notes,
  # private). The Obsidian Git plugin used to commit it, but syncing signs in
  # through the 1Password agent, and the vault locks — so it asked for the
  # master password on nearly every sync and eventually stopped committing
  # altogether (last push 2026-11-08). This timer does the same job from
  # outside the editor, using a deploy key scoped to that one repo (write
  # access, no passphrase, no keyring), so it never needs a human. The plugin's
  # own auto-backup is switched off so the two cannot race on the same index.
  systemd.user.services.notes-backup = {
    description = "Commit and push the Obsidian notes vault";
    # User units are global; the greeter's manager must not run this. Its timer
    # still starts there, but the service is skipped.
    unitConfig.ConditionUser = "martin";
    path = with pkgs; [
      git
      openssh
      coreutils
    ];
    environment.GIT_SSH_COMMAND = "${lib.getExe' pkgs.openssh "ssh"} -i /home/martin/.ssh/id_ed25519_notes_backup -o IdentitiesOnly=yes -o IdentityAgent=none";
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "/home/martin/Documents/main";
      ExecStart = pkgs.writeShellScript "notes-backup" ''
        set -euo pipefail

        # Untracked files count too: new notes start life untracked.
        if [ -z "$(git status --porcelain)" ]; then
          echo "notes-backup: nothing to commit"
          exit 0
        fi

        git add -A
        # Vault history is unsigned; signing would need the 1Password agent.
        git -c commit.gpgsign=false commit -m "vault backup: $(date '+%Y-%m-%d %H:%M:%S')"

        # Another machine may have pushed in the meantime; keep history linear.
        git pull --rebase --autostash --quiet origin main
        git push --quiet origin main
        echo "notes-backup: pushed $(git rev-parse --short HEAD)"
      '';
    };
  };

  systemd.user.timers.notes-backup = {
    description = "Hourly commit and push of the notes vault";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "hourly";
      # Catch up after a shutdown instead of waiting for the next full hour.
      Persistent = true;
      RandomizedDelaySec = 120;
    };
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  # --- Apple TV sideloading -----------------------------------------------
  # Nightjar's tvOS build cannot be produced on Linux: it needs Xcode and the
  # tvOS SDK, and the release IPA's ad-hoc signature has to be replaced with an
  # Apple TV provisioning profile. atvloadly (Impactor under the hood) pairs the
  # Apple TV over the network, signs with an Apple ID and renews the free
  # team's 7-day signature on its own, so no Mac and no weekly manual re-sign.
  #
  # Impactor browses _remotepairing-manual-pairing._tcp through the host's
  # avahi (above) and wants the D-Bus socket, and it spawns helpers with their
  # own namespaces, hence the unconfined seccomp profile. The service has no
  # login of its own: the enp5s0 firewall rule and the trusted VLAN are what
  # keep it private.
  systemd.tmpfiles.rules = [
    "d /var/lib/atvloadly 0700 root root -"
  ];

  virtualisation.oci-containers = {
    backend = "podman";
    containers.atvloadly = {
      image = "docker.io/bitxeno/atvloadly:v0.9.6";
      ports = [ "5533:80" ];
      volumes = [
        "/var/lib/atvloadly:/data"
        "/var/run/dbus:/var/run/dbus"
        "/var/run/avahi-daemon:/var/run/avahi-daemon"
      ];
      extraOptions = [
        "--security-opt"
        "seccomp=unconfined"
      ];
    };
  };
}
