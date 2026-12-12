# corellia — NixOS

[![CI](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml/badge.svg)](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml)

Dual-boot NixOS for `corellia` (Ryzen 7 5800X / RTX 3080 / X570), sharing
`/home` and the EFI system partition with the existing Arch Linux install.

**Status: `nix flake check`, formatting, and full system evaluation pass**
(checked 2026-12-12 against nixpkgs `a349d4b3`, home-manager `0b24159c`).
Not yet installed. Device paths still need confirmation from
`nixos-generate-config` on the installer.

## Layout

| Mount | Device | Notes |
|---|---|---|
| `/` | `nvme0n1p1`, `subvol=@nixos` | new; Windows is wiped |
| `/nix` | `nvme0n1p1`, `subvol=@nix` | new, dedicated store |
| `/home` | `nvme1n1p2`, `subvol=@home` | **shared with Arch**, never formatted |
| `/boot` | `nvme1n1p1` (ESP) | **shared with Arch** |

Arch stays on `nvme1n1p2` (`subvol=@`) as the fallback until parity.

## Files

- `flake.nix` — nixpkgs unstable + home-manager
- `hosts/corellia/hardware.nix` — filesystems, kernel modules, microcode
- `modules/core.nix` — boot, kernel params, zram, sysctls, users, locale
- `modules/nvidia.nix` — nvidia-open, modeset, suspend hooks, CDI
- `modules/desktop.nix` — greetd + ReGreet login, Hyprland (uwsm), audio, BT, printing, keyd
- `modules/gaming.nix` — Steam/gamescope, scx_lavd, ntsync, BBR, Proton
- `modules/storage.nix` — NAS NFS automounts, btrfs scrub
- `modules/services.nix` — OpenRGB, OpenRazer, CoolerControl, Moonshine, Backrest
- `modules/virtualisation.nix` — rootless podman (docker CLI), libvirt
- `home/martin.nix` — packages only; dotfiles stay in chezmoi
- `docs/hyprland-hjem.md` — note on managing Hyprland config with Hjem
- `.github/workflows/ci.yaml` — format, flake-check, and full-evaluation CI
- `.renovaterc.json5` — Renovate updates for `flake.lock` and GitHub Actions

## Commands

```bash
# reformat every Nix file
nix fmt

# evaluate the config without touching any disk
nix flake check

# build a runnable QEMU VM of this exact system
nixos-rebuild build-vm --flake .#corellia
./result/bin/run-corellia-vm

# apply from inside the NixOS ISO, with the target mounted at /mnt
nixos-install --flake /mnt/home/martin/Projects/corellia-nixos#corellia --root /mnt
```

## CI

`.github/workflows/ci.yaml` runs on pushes to `main`, pull requests, and on
demand:

- `nix flake check`
- `nix fmt -- --check` (`nix fmt` fixes it)
- a full evaluation of `nixosConfigurations.corellia`

`nix flake check` only evaluates the NixOS configuration shallowly, so the full
evaluation is what catches renamed packages and bad option values.

Renovate (`.renovaterc.json5`) opens PRs in a daily early-morning window for
`flake.lock` inputs and the pinned GitHub Actions. Nix support is opt-in/beta
in Renovate, so the config enables it explicitly; branch-ref inputs such as
`nixpkgs` and `home-manager` are refreshed through lock file maintenance. The
Renovate app must be enabled for this repository. CI runs on Renovate's PRs, so
the updated lock is evaluated before merge.

A full system build is intentionally not run in CI: it compiles hundreds of
derivations and pulls tens of GiB. Build locally with `nixos-rebuild build`.

## Deliberate omissions

- **No dotfile management.** Shared `/home` + Arch fallback makes home-manager
  file management a footgun; chezmoi keeps that role. See
  `docs/hyprland-hjem.md` for the Hjem option for Hyprland config.
- **No Moonshine pairing settings.** They contain client certificates.
- **No secrets.** 1Password is the vault; no age keys or tokens in the flake.
- **No Hyprland flake input.** nixpkgs-unstable is recent enough and is served
  from `cache.nixos.org`; see `modules/desktop.nix` for the switch-over snippet
  if you later want git Hyprland + plugins.

See `docs/migration-runbook.md`.
