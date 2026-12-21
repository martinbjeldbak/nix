# corellia — NixOS

[![CI](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml/badge.svg)](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml)

Personal NixOS configuration for **corellia**, a Ryzen 7 5800X / RTX 3080
desktop. `/home` is a separate disk that only this system mounts, so every
dotfile is a plain store symlink under `$HOME`.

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

- **Dotfiles are declared in Hjem.** `home/files` mirrors `$HOME` as plain
  files and `home/martin.nix` links them one by one; the Catppuccin theme trees
  are pinned derivations in `home/externals.nix`. tmux is declared with
  `programs.tmux` in `modules/tmux.nix`, plugins from nixpkgs included. See
  `docs/hyprland-hjem.md`.
- **disko only ever touches `nvme0n1`.** The ESP and `/home` on `nvme1n1` are
  mounted by UUID and never formatted. A read-only btrfs snapshot,
  `@arch-backup`, still sits on `nvme1n1p2` holding roughly 69G of the previous
  install; drop it once nothing is left to recover:

  ```bash
  sudo mount -o subvolid=5 /dev/nvme1n1p2 /mnt/p2
  sudo btrfs subvolume delete /mnt/p2/@arch-backup
  sudo umount /mnt/p2
  ```
- **No secrets in the flake.** 1Password is the vault; there are no sops files
  or tokens. Moonshine's pairing state and client certificates stay in `$HOME`
  and are deliberately not declared here.
- **Conservative kernel.** `linuxPackages` rather than `_latest`, because
  nvidia-open's module can lag behind the newest kernel.
- **Tuned for latency, not benchmarks.** zram plus an unprioritised on-disk swap
  tier, BBR, sched_ext (`scx_lavd`), ntsync and a large `max_map_count`; see
  `modules/core.nix` and `modules/gaming.nix`.
- **Secure Boot with self-signed keys.** Lanzaboote signs each generation's UKI
  and systemd-boot with the keys `sbctl` keeps in `/var/lib/sbctl` — created
  once by hand, enrolled with `--microsoft` so the GPU's option ROM stays
  bootable. NixOS leaves kernel lockdown off under Secure Boot, so the
  out-of-tree modules (`nvidia-open`, `it87`) still load. See the boot section
  of `modules/core.nix`. The revocation list is not in the flake either: `dbx`
  was seeded once with Microsoft's current list re-signed by the local KEK,
  because this board rejects the 2010 timestamp Microsoft ships it with — a
  reinstall falls back to the stale `dbxDefault` in the firmware.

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
user units from `~/.config/systemd/user` (stale `graphical-session.target.wants`
links included) — they can dangle or race with the NixOS services.

Longer notes live in `docs/`: [yazi](docs/yazi.md),
[keybinds](docs/keybinds.md), and [Hyprland via Hjem](docs/hyprland-hjem.md).

## License

WTFPL v2 — see [LICENSE](LICENSE). Do what you want with it.
