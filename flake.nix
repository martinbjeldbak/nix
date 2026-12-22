{
  description = "corellia — NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The same hosts/corellia/disko.nix is both the install-time config and a
    # NixOS module here, so it is the single source of every mount.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Secure Boot: signs every generation's UKI and systemd-boot itself with
    # the local sbctl keys. Pinned to a release tag so Renovate can bump it.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Native RuneLite launcher for Jagex accounts (no Chromium/CEF).
    rlshim = {
      url = "github:RdrSeraphim/rlshim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Native Rust launcher for WoW.
    lightforge = {
      url = "github:LightforgeProject/lightforge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      disko,
      hjem,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.corellia = nixpkgs.lib.nixosSystem {
        inherit system;
        # Lets modules reach `inputs` (needed if you ever switch Hyprland to
        # the upstream flake for the latest git commit).
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/corellia
          disko.nixosModules.disko
          ./hosts/corellia/disko.nix
          hjem.nixosModules.default
          ./home/martin.nix
        ];
      };

      # Read by `nix run github:nix-community/disko/latest -- --flake .#corellia`.
      # The same file is imported above as a module, so the install-time layout
      # and the running system's mounts cannot drift apart.
      diskoConfigurations.corellia = import ./hosts/corellia/disko.nix;

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}
