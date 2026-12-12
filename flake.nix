{
  description = "corellia — NixOS, dual-booted alongside Arch Linux";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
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
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "hm-bak";
            home-manager.users.martin = import ./home/martin.nix;
          }
        ];
      };

      # Read by `nix run github:nix-community/disko/latest -- --flake .#corellia`.
      # No disko flake input is needed for this output.
      diskoConfigurations.corellia = import ./hosts/corellia/disko.nix;

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;
    };
}
