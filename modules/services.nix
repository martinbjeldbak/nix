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
  # Commands are store paths, so they survive upgrades; nothing here relies on
  # /usr/bin.
  services.moonshine = {
    enable = true;
    user = "martin";
    firewallInterfaces = [ "enp5s0" ];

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

      application = [
        {
          title = "Steam";
          boxart = "${icons}/steam.png";
          command = [
            (lib.getExe pkgs.steam)
            "steam://open/bigpicture"
          ];
          steam_integration = true;
          pre_command = [
            [
              "${pkgs.bash}/bin/bash"
              "-c"
              ''
                if ${pkgs.procps}/bin/pgrep -x steam >/dev/null; then
                  ${lib.getExe pkgs.steam} -shutdown &>/dev/null
                  for i in $(${pkgs.coreutils}/bin/seq 1 30); do
                    ! ${pkgs.procps}/bin/pgrep -x steam >/dev/null && break
                    ${pkgs.coreutils}/bin/sleep 1
                  done
                fi
              ''
            ]
          ];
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
        hdr = false;
        pool_size = 2;
        keyboard = {
          layout = "us";
          variant = "";
          model = "";
        };
      };
    };
  };

  # The module starts the unit from multi-user.target, which can beat logind's
  # runtime directory: it then aborts with "Runtime directory does not exist:
  # /run/user/1000" and only succeeds on Restart=always. Order it after the
  # directory instead. The instance is named after the user, not the uid, so
  # %i cannot be used here; 1000 is the uid update-users-groups assigns.
  systemd.services."moonshine@martin" = {
    wants = [ "user-runtime-dir@1000.service" ];
    after = [ "user-runtime-dir@1000.service" ];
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
}
