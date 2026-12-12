# Hardware-facing services: RGB, cooling, game streaming, backups.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  # --- RGB ----------------------------------------------------------------
  # Replaces the root openrgb.service plus the user openrgb-server.service.
  # NOTE: the NixOS module runs as root with state in /var/lib/OpenRGB.
  # Copy ~/.config/OpenRGB/profiles/*.orp there after first boot, then set
  # startupProfile = "cc-frappe.orp" below if you want a default scene.
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
    server = {
      host = "0.0.0.0"; # Home Assistant's OpenRGB integration connects remotely
      port = 6742;
    };
    # startupProfile = "cc-frappe.orp";
  };

  hardware.openrazer = {
    enable = true;
    users = [ "martin" ];
  };

  # --- cooling ------------------------------------------------------------
  programs.coolercontrol.enable = true;

  # --- game streaming -----------------------------------------------------
  # The NixOS module runs Moonshine with the config generated from `settings`,
  # not ~/.config/moonshine/config.toml. That file is still used for
  # cert.pem/key.pem, and pairing data stays in
  # ~/.local/share/moonshine/state.toml on purpose: it contains client
  # certificates and must not enter the Nix store.
  #
  # Applications are ported from the Arch config. Commands use store paths
  # because the old /usr/bin/... paths do not exist on NixOS.
  services.moonshine = {
    enable = true;
    user = "martin";
    firewallInterfaces = [ "enp5s0" ];

    settings = {
      name = "Moonshine";
      address = "0.0.0.0";
      inhibit_sleep = true;

      webserver = {
        port = 47989;
        port_https = 47984;
        enable_pairing = true;
        # WebserverConfig has no #[serde(default)]: a partial table must still
        # spell these out. Same files/folder as on Arch, so pairings survive.
        certificate = "$HOME/.config/moonshine/cert.pem";
        private_key = "$HOME/.config/moonshine/key.pem";
      };

      stream = {
        port = 48010;
        timeout = 60;

        video = {
          port = 47998;
          fec_percentage = 10; # Arch value; upstream default is 20
          encrypt = false;
          log_frame_spikes = false;
          rate_control = "vbr";
        };

        audio.port = 48000;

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
          command = [
            (lib.getExe pkgs.es-de)
            "--no-splash"
          ];
          env.SDL_AUDIODRIVER = "pulseaudio";
          host_gamepads = true;
        }
        {
          title = "RetroArch";
          boxart = "~/Pictures/retroarch.png";
          command = [ (lib.getExe pkgs.retroarch) ];
          launch_timeout_secs = 2;
        }
        {
          title = "Dolphin";
          command = [ (lib.getExe pkgs.dolphin-emu) ];
          host_gamepads = true;
        }
        {
          title = "PCSX2";
          command = [ (lib.getExe pkgs.pcsx2) ];
          host_gamepads = true;
        }
        {
          title = "RPCS3";
          command = [ (lib.getExe pkgs.rpcs3) ];
          host_gamepads = true;
        }
      ];

      application_scanner = [
        {
          type = "steam";
          library = "$HOME/.local/share/Steam";
          command = [
            (lib.getExe pkgs.steam)
            "-bigpicture"
            "steam://rungameid/{game_id}"
          ];
          launch_timeout_secs = 2;
        }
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
        hdr = false; # the display is not HDR; upstream default is now true
        keyboard = {
          layout = "us";
          variant = "";
          model = "";
        };
      };
    };
  };

  # --- backups ------------------------------------------------------------
  # Backrest has a package but no NixOS module, so replicate the Arch user unit
  # as a system service running as martin. It reuses ~/.config/backrest.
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

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
