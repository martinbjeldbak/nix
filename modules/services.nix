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
  # Pairing data stays in ~/.local/share/moonshine/state.toml on purpose:
  # it contains client certificates and must not enter the Nix store.
  services.moonshine = {
    enable = true;
    user = "martin";
    firewallInterfaces = [ "enp5s0" ];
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
