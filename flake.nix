{
  description = "corellia — NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # rpcs3 gets its own nixpkgs. nixpkgs lists its licence as
    # [gpl2Only gpl3Plus unfree], and Hydra never builds unfree, so there has
    # been no rpcs3 on cache.nixos.org since 0.0.39 (2026-04-23). Any nixpkgs
    # bump that moves a dependency (qt6, ffmpeg, vulkan-loader, ...) therefore
    # recompiles it here from source, ~30 minutes. Pinned to a commit, not a
    # branch, so `nix flake update` and Renovate leave it alone: rpcs3 only
    # rebuilds when we bump this on purpose, which `just bump-pins` does monthly
    # via .github/workflows/pins.yaml. To do that by hand, replace the revision
    # with the current one and re-lock:
    #   nix flake metadata github:NixOS/nixpkgs/nixos-unstable --json | jq -r .revision
    nixpkgs-rpcs3.url = "github:NixOS/nixpkgs/8c59a3b4ffbac844840f757bb7ba96126542fd11";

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
    # the local sbctl keys. Pinned to a release tag; Renovate cannot move a tag
    # pin, so `just bump-pins` does.
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Native RuneLite launcher for Jagex accounts (no Chromium/CEF).
    rlshim = {
      url = "github:RdrSeraphim/rlshim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Tern, the multiplexing terminal. nixpkgs' own `tern` is jackc's Postgres
    # migration tool, so it comes from upstream (stencil-hq/tern), whose flake
    # landed in PR #74 on 2026-12-31. No release tag carries flake.nix yet, so
    # this tracks a main commit; switch to `github:stencil-hq/tern/vX.Y.Z` and
    # let Renovate bump the tag once one does. Built against this flake's
    # nixpkgs so it links the host's glibc and finds the Vulkan driver, Wayland
    # and PulseAudio libs.
    tern = {
      url = "github:stencil-hq/tern/f7fd42bef6c5bffeb674e13b2eac74eca8ccebbf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Native Rust launcher for WoW.
    lightforge = {
      url = "github:LightforgeProject/lightforge";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Darkline, the PDF reader: not in nixpkgs, and upstream ships the
    # derivation itself (packaging/nix/package.nix) as `packages.default`.
    # Pinned to a release tag; Renovate cannot move a tag pin, so `just
    # bump-pins` does. Built against this flake's nixpkgs so it links the host's
    # glibc and finds the Vulkan driver and GStreamer plugins at run time
    # (package.nix RPATHs them by path).
    darkline = {
      url = "github:anomalyco/darkline/v1.7.1";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Moonshine from upstream rather than nixpkgs: nixos-unstable still packages
    # 0.22.0, and 0.23.0 is what adds the Nightjar protocol (PyroWave, dynamic
    # HDR, live bitrate, DVR, ...) that the Apple TV client needs. Pinned to a
    # release tag; Renovate cannot move a tag pin, so `just bump-pins` does.
    # Built against this flake's nixpkgs so it links the host's glibc and
    # resolves the run-time GPU driver.
    moonshine = {
      url = "github:hgaiser/moonshine/v0.23.0";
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
