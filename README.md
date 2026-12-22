# Martin's NixOS

[![CI](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml/badge.svg)](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml)

Personal NixOS configuration for my desktop, a Ryzen 7 5800X / RTX 3080
build. `/home` is a separate disk that only this system mounts, so every
dotfile is a plain store symlink under `$HOME`.

I use Hyprland and Wayland and have done my best to avoid X11.

## Hardware

|         |                                                         |
| ------- | ------------------------------------------------------- |
| CPU     | Ryzen 7 5800X                                           |
| GPU     | RTX 3080 (GA102)                                        |
| Board   | Gigabyte X570 AORUS ELITE                               |
| Disks   | 970 EVO Plus (ESP, root, `/nix`) + 980 PRO (`/home`)    |
| Cooling | MasterLiquid 240 Atmos, curves managed by CoolerControl |
| RGB     | OpenRGB: A1 ARGB controller, GPU, X570 board, mice      |

## Design constraints

- **Dotfiles are declared in [Hjem](https://github.com/feel-co/hjem).**
  `home/files` mirrors `$HOME` as plain files and `home/martin.nix` links them
  one by one; the Catppuccin theme trees are pinned derivations in
  `home/externals.nix`. See `docs/hyprland-hjem.md`.
- **disko owns the whole layout.** `hosts/corellia/disko.nix` is both the
  install-time `diskoConfigurations` output and an imported NixOS module, so it
  generates the mounts for `/`, `/nix`, `/boot` and `/home` — `hardware.nix`
  declares none. `/home` is a `nodev` entry: disko mounts it but has no create
  step for it, so `--mode destroy,format,mount` only ever touches `nvme0n1`.

## Usage

The `justfile` wraps the common operations:

| Recipe                        | Does                                                                       |
| ----------------------------- | -------------------------------------------------------------------------- |
| `just switch`                 | build and activate the system                                              |
| `just build`                  | build without activating                                                   |
| `just check`                  | everything CI runs: formatting, `nix flake check`, full closure evaluation |
| `just eval`                   | force the full system closure to evaluate                                  |
| `just vm`                     | bootable QEMU VM of this exact configuration                               |
| `just fmt` / `just fmt-check` | format tracked Nix files / verify only                                     |
| `just hooks`                  | install prek's git hook (formats staged Nix files on commit)               |
| `just gc`                     | delete store paths older than 14 days                                      |
| `just status`                 | current generation and store size                                          |

## Install

From the live ISO: copy the repo to `/tmp`, let disko format `nvme0n1` and
mount everything (it mounts `/home` too), then `nixos-install`:

```bash
nix run github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake /tmp/corellia-nixos#corellia
nixos-install --flake /tmp/corellia-nixos#corellia --root /mnt
```

`/home` is a separate btrfs subvolume on the second disk. disko only mounts it
(`nodev`, no create step), so a reinstall never formats it. If you are
reinstalling over an existing system, remove leftover
user units from `~/.config/systemd/user` (stale `graphical-session.target.wants`
links included) — they can dangle or race with the NixOS services.

lanzaboote does not write a UEFI boot entry, so after a fresh install either
let the firmware discover `\EFI\BOOT\BOOTX64.EFI` or add one explicitly (`-p`
is the ESP partition number — 1 on a fresh disko install, 2 on the current
carved disk):

```bash
sudo efibootmgr -c -d /dev/nvme0n1 -p 1 -L "Linux Boot Manager" \
  -l '\EFI\systemd\systemd-bootx64.efi'
```

Longer notes live in `docs/`: [yazi](docs/yazi.md),
[keybinds](docs/keybinds.md), and [Hyprland via Hjem](docs/hyprland-hjem.md).

## License

WTFPL v2 — see [LICENSE](LICENSE). Do what you want with it.
