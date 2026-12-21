{ inputs, ... }:

{
  imports = [
    ./hardware.nix

    # Replaces the systemd-boot module with a signed UKI installer; see the
    # boot section of modules/core.nix.
    inputs.lanzaboote.nixosModules.lanzaboote

    ../../modules/core.nix
    ../../modules/nvidia.nix
    ../../modules/desktop.nix
    ../../modules/gaming.nix
    ../../modules/storage.nix
    ../../modules/services.nix
    ../../modules/tmux.nix
    ../../modules/virtualisation.nix
  ];
}
