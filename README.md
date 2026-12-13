# corellia — NixOS

[![CI](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml/badge.svg)](https://github.com/martinbjeldbak/nix/actions/workflows/ci.yaml)

Personal NixOS configuration for **corellia**, a Ryzen 7 5800X / RTX 3080
desktop that dual-boots NixOS and Arch Linux. The two systems share `/home` and
the EFI system partition, which is the main constraint on the design: most of
the choices here exist to keep Arch bootable and the shared home directory
intact.

It is published as a working reference rather than a template. Copy the
structure, not the identifiers — device paths and UUIDs are specific to this
machine.

## Hardware

| | |
|---|---|
| CPU | Ryzen 7 5800X |
| GPU | RTX 3080 (GA102) — `nvidia-open`, Wayland-only |
| Board | Gigabyte X570 AORUS ELITE (BIOS: Above 4G + ReBAR, CSM off) |
| Disks | 970 EVO Plus (`nvme0n1`) — NixOS; 980 PRO (`nvme1n1`) — Arch + shared `/home` |
| Cooling | MasterLiquid 240 Atmos, curves managed by CoolerControl |
| RGB | OpenRGB: A1 ARGB controller, GPU, X570 board, mice |
| NAS | Synology `alderaan` over NFS4 |

## Design constraints

- **`/home` is shared, so home-manager manages no files.** Anything symlinked
  into the Nix store dangles when Arch boots without `/nix` mounted.
  `home/martin.nix` is packages only; chezmoi stays authoritative for shell and
  compositor config. See `docs/hyprland-hjem.md` for the Hjem option.
- **Arch remains installed.** Nothing on the shared partitions is formatted or
  renamed on its behalf; disko only ever touches `nvme0n1`.
- **No secrets in the flake.** 1Password is the vault; there are no age keys,
  sops files, or tokens. Moonshine's pairing state and client certificates stay
  in `$HOME` and are deliberately not declared here.
- **Conservative kernel.** `linuxPackages` rather than `_latest`, because
  nvidia-open's module can lag behind the newest kernel.
- **Everything else mirrors a tuned Arch setup.** zram, BBR, sched_ext, ntsync,
  OpenRGB, CoolerControl and Moonshine are configured to behave like their Arch
  counterparts, so switching between boots is not disruptive.

## Usage

The `justfile` wraps the common operations:

| Recipe | Does |
|---|---|
| `just switch` | build and activate the system |
| `just build` | build without activating |
| `just check` | `nix flake check` (fast; what CI runs first) |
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

From the live ISO: copy the repo to `/tmp` (disko mounts the new root at
`/mnt`, which would hide a repo under the shared `/home`), let disko format only
`nvme0n1`, mount the shared ESP and `/home` by UUID, then `nixos-install`:

```bash
nix run github:nix-community/disko/latest -- \
  --mode destroy,format,mount --flake /tmp/corellia-nixos#corellia
nixos-install --flake /tmp/corellia-nixos#corellia --root /mnt
```

Before the first login, remove Arch-era user units from `~/.config/systemd/user`
(`openrgb-server`, `backrest`, `sunshine`, `hyprpanel`, and the old
`graphical-session.target.wants` links) — they point into `/usr/lib` and will
either dangle or race with the NixOS services.

Longer notes live in `docs/`: [Secure Boot](docs/lanzaboote.md),
[yazi](docs/yazi.md), [keybinds](docs/keybinds.md),
[Hyprland via Hjem](docs/hyprland-hjem.md), and
[retiring Arch](docs/retire-arch.md) — the prerequisite for the first and last.

## License

WTFPL v2 — see [LICENSE](LICENSE). Do what you want with it.
