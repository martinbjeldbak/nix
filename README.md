# corellia — NixOS

Dual-boot NixOS for `corellia` (Ryzen 7 5800X / RTX 3080 / X570), sharing
`/home` and the EFI system partition with the existing Arch Linux install.

**Status: `nix flake check` passes** (evaluated 2026-12-12 against nixpkgs
`a349d4b3`, home-manager `0b24159c`). Not yet installed. Device paths still
need confirmation from `nixos-generate-config` on the installer.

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
- `modules/desktop.nix` — GDM + Hyprland (uwsm), audio, BT, printing, keyd
- `modules/gaming.nix` — Steam/gamescope, scx_lavd, ntsync, BBR, Proton
- `modules/storage.nix` — NAS NFS automounts, btrfs scrub
- `modules/services.nix` — OpenRGB, OpenRazer, CoolerControl, Moonshine, Backrest
- `modules/virtualisation.nix` — rootless podman (docker CLI), libvirt
- `home/martin.nix` — packages only; dotfiles stay in chezmoi

## Commands

```bash
# evaluate the config without touching any disk
nix flake check

# build a runnable QEMU VM of this exact system
nixos-rebuild build-vm --flake .#corellia
./result/bin/run-corellia-vm

# apply from inside the NixOS ISO, with the target mounted at /mnt
nixos-install --flake /mnt/home/martin/Projects/corellia-nixos#corellia --root /mnt
```

## Deliberate omissions

- **No dotfile management.** Shared `/home` + Arch fallback makes home-manager
  file management a footgun; chezmoi keeps that role.
- **No Moonshine pairing settings.** They contain client certificates.
- **No secrets.** 1Password is the vault; no age keys or tokens in the flake.
- **No Hyprland flake input.** nixpkgs-unstable is recent enough and is served
  from `cache.nixos.org`; see `modules/desktop.nix` for the switch-over snippet
  if you later want git Hyprland + plugins.

See `docs/migration-runbook.md`.
