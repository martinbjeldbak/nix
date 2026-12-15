# corellia — NixOS

[![CI](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml/badge.svg)](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml)

Personal NixOS configuration for **corellia**, a Ryzen 7 5800X / RTX 3080
desktop that runs NixOS only. It dual-booted Arch Linux until December 2026;
Arch is retired and `/home` is no longer shared, so the old constraint that
forbade store symlinks under `$HOME` is gone.

It is published as a working reference rather than a template. Copy the
structure, not the identifiers — device paths and UUIDs are specific to this
machine.

## Hardware

| | |
|---|---|
| CPU | Ryzen 7 5800X |
| GPU | RTX 3080 (GA102) — `nvidia-open`, Wayland-only |
| Board | Gigabyte X570 AORUS ELITE (BIOS: Above 4G + ReBAR, CSM off) |
| Disks | 970 EVO Plus (`nvme0n1`) — NixOS root + `/nix`; 980 PRO (`nvme1n1`) — ESP + `/home` |
| Cooling | MasterLiquid 240 Atmos, curves managed by CoolerControl |
| RGB | OpenRGB: A1 ARGB controller, GPU, X570 board, mice |
| NAS | Synology `alderaan` over NFS4 |

## Design constraints

- **Dotfiles are declared in Hjem, not chezmoi.** Arch retired in December 2026,
  so store symlinks under `$HOME` can no longer dangle. `home/files` mirrors
  `$HOME` as plain files and `home/martin.nix` links them one by one; the theme
  archives chezmoi used to download are pinned derivations in
  `home/externals.nix`. tmux is declared with `programs.tmux` in
  `modules/tmux.nix`, plugins from nixpkgs included. See `docs/hyprland-hjem.md`.
- **Arch is retired.** Nothing on `nvme1n1` is formatted on its behalf; disko
  only ever touches `nvme0n1`. Arch's old root survives as a read-only btrfs
  snapshot, `@arch-backup`, still holding roughly 69G. Once nothing is left to
  recover from it, drop it:

  ```bash
  sudo mount -o subvolid=5 /dev/nvme1n1p2 /mnt/p2
  sudo btrfs subvolume delete /mnt/p2/@arch-backup
  sudo umount /mnt/p2
  ```
- **No secrets in the flake.** 1Password is the vault; there are no age keys,
  sops files, or tokens. Moonshine's pairing state and client certificates stay
  in `$HOME` and are deliberately not declared here.
- **Conservative kernel.** `linuxPackages` rather than `_latest`, because
  nvidia-open's module can lag behind the newest kernel.
- **Everything else mirrors a tuned Arch setup.** zram, BBR, sched_ext, ntsync,
  OpenRGB, CoolerControl and Moonshine were ported from Arch and kept exactly
  as they were, so the switch to NixOS changed as little visible behaviour as
  possible.

## Usage

The `justfile` wraps the common operations:

| Recipe | Does |
|---|---|
| `just switch` | build and activate the system |
| `just build` | build without activating |
| `just check` | everything CI runs: formatting, `nix flake check`, full closure evaluation |
| `just eval` | force the full system closure to evaluate |
| `just vm` | bootable QEMU VM of this exact configuration |
| `just fmt` / `just fmt-check` | format tracked Nix files / verify only |
| `just hooks` | install prek's git hook (formats staged Nix files on commit) |
| `just gc` | delete store paths older than 14 days |
| `just status` | current generation and store size |

Without `just`:

```bash
nix fmt $(git ls-files '*.nix')          # reformat every Nix file
nix flake check                          # evaluate without touching any disk
nixos-rebuild build-vm --flake .#corellia
./result/bin/run-corellia-vm

sudo nixos-rebuild switch --flake .#corellia
```

## Install

From the live ISO: copy the repo to `/tmp`, let disko format only `nvme0n1`,
mount the ESP and `/home` by UUID, then `nixos-install`:

```bash
nix run github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake /tmp/corellia-nixos#corellia
nixos-install --flake /tmp/corellia-nixos#corellia --root /mnt
```

`/home` is a separate btrfs subvolume on the second disk and is never
formatted. If you are reinstalling over an existing system, remove leftover
user units from `~/.config/systemd/user` (`openrgb-server`, `backrest`,
`sunshine`, `hyprpanel`, and stale `graphical-session.target.wants` links) —
they can dangle or race with the NixOS services.

Longer notes live in `docs/`: [Secure Boot](docs/lanzaboote.md),
[yazi](docs/yazi.md), [keybinds](docs/keybinds.md), and
[Hyprland via Hjem](docs/hyprland-hjem.md) — which also covers how the
dotfiles moved out of chezmoi.

## License

WTFPL v2 — see [LICENSE](LICENSE). Do what you want with it.
