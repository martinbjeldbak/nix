{ inputs, ... }:

{
  imports = [
    ./hardware.nix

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
