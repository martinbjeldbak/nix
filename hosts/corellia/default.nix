{ inputs, ... }:

{
  imports = [
    ./hardware.nix

    # Replaces the systemd-boot module with a signed UKI installer; see the
    # boot section of modules/core.nix.
    inputs.lanzaboote.nixosModules.lanzaboote

    # Moonshine 0.23's own services.moonshine module. It disables nixpkgs'
    # services/networking/moonshine.nix, whose options are the 0.22 ones
    # (`firewallInterfaces` instead of `openFirewall`, no `uid`), and gives the
    # unit the pipewire/wireplumber that 0.23 runs per session.
    inputs.moonshine.nixosModules.default

    ../../modules/core.nix
    ../../modules/nvidia.nix
    ../../modules/desktop.nix
    ../../modules/gaming.nix
    ../../modules/storage.nix
    ../../modules/services.nix
    ../../modules/tmux.nix
    ../../modules/virtualisation.nix
  ];

  # Temporary workarounds for regressions in the pinned nixos-unstable rev.
  # Both are fixed on master but not promoted to nixos-unstable yet, so they
  # can be dropped once the nixpkgs input is next updated.
  nixpkgs.overlays = [
    # nixpkgs builds its Nix 2.37 pre-release components against libgit2 2.0.0,
    # which dropped git_status_foreach_ext. devenv 2.4.0 reuses that component
    # set with its own Nix 2.35 source, inherits libgit2 2.0.0 and fails to
    # compile. Give devenv's Nix the libgit2 1.9.7 it expects:
    # https://github.com/NixOS/nixpkgs/issues/606560
    (final: prev: {
      devenv = prev.devenv.override {
        nixVersions = prev.nixVersions // {
          nixComponents_git = prev.nixVersions.nixComponents_git.overrideScope (
            _: _: { libgit2 = prev.libgit2; }
          );
        };
      };
    })

    # hid-parser (pulled in by solaar) requires flit_core <4, while this rev
    # ships flit-core 4.2.0. flit 4 still reads the [project] table hid-parser
    # uses, so relaxing the bound is enough:
    # https://github.com/NixOS/nixpkgs/pull/607160
    (final: prev: {
      python3Packages = prev.python3Packages.overrideScope (
        pyFinal: pyPrev: {
          hid-parser = pyPrev.hid-parser.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace pyproject.toml --replace-fail "'flit_core >=3.2,<4'" "'flit_core'"
            '';
          });
        }
      );
    })

    # opencode-desktop's terminal crate gives its `zig build` step a 600 s
    # wall-clock limit (crates/terminal/build.rs). That is too tight when
    # cargo is compiling the rest of the app in parallel, so give it an hour.
    (final: prev: {
      opencode-desktop = prev.opencode-desktop.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace crates/terminal/build.rs \
            --replace-fail "Duration::from_secs(600)" "Duration::from_secs(3600)"
        '';
      });
    })
  ];
}
