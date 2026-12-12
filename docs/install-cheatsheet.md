# Install cheatsheet — corellia

One-screen version of `docs/migration-runbook.md`. Full detail there.

Result: Windows gone, NixOS on `nvme0n1` (970 EVO Plus), Arch still bootable on
`nvme1n1p2`, `/home` (`@home`) and the ESP (`nvme1n1p1`) shared.

---

## Preflight (from Arch)

- [ ] `backrest`: latest snapshot is recent
- [ ] Ventoy upgraded; both NixOS ISOs hash-verified on the stick
- [ ] `git -C ~/Projects/corellia-nixos status` clean and pushed
- [ ] `sudo umount /mnt/win`

## In the live ISO (UEFI boot, graphical ISO)

```bash
sudo -i

# 1. reach the repo on the shared home
mkdir -p /mnt/home
mount -o ro,subvol=@home /dev/nvme1n1p2 /mnt/home
ls /mnt/home/martin/Projects/corellia-nixos

# 2. wipe nvme0n1 and create @nixos/@nix  (type ERASE)
bash /mnt/home/martin/Projects/corellia-nixos/scripts/wipe-windows.sh
umount /mnt/home

# 3. mount everything for the install
OPTS="compress=zstd:3,ssd,discard=async,space_cache=v2,noatime"
mount -o subvol=@nixos,$OPTS /dev/nvme0n1p1 /mnt
mkdir -p /mnt/{nix,home,boot}
mount -o subvol=@nix,$OPTS /dev/nvme0n1p1 /mnt/nix
mount -o subvol=@home,compress=zstd:3,$OPTS /dev/nvme1n1p2 /mnt/home
mount /dev/nvme1n1p1 /mnt/boot
findmnt /mnt /mnt/nix /mnt/home /mnt/boot

# 4. confirm device paths before writing anything
nixos-generate-config --root /mnt --show-hardware-config
#    /home must be UUID c8acbca9-df42-4675-a74f-f85bc2953aa6 subvol=@home
#    /boot must be UUID FCF9-A890
#    if either differs -> STOP

# 5. install
nixos-install --flake /mnt/home/martin/Projects/corellia-nixos#corellia --root /mnt
```

Never format `/mnt/boot`. If `sgdisk` is missing:
`nix-shell -p gptfdisk util-linux btrfs-progs`.

## First boot

```bash
passwd martin

# remove Arch-era user units BEFORE launching the desktop session
rm -f ~/.config/systemd/user/openrgb-server.service
rm -f ~/.config/systemd/user/sunshine.service
rm -f ~/.config/systemd/user/default.target.wants/{syncthing,backrest,openrgb-server}.service
systemctl --user daemon-reload
```

Then: `nvidia-smi`, `scxctl get`, `sysctl net.ipv4.tcp_congestion_control`,
Steam library, `podman run --rm hello-world`, `ls /mnt/data`.

## If it goes wrong

Arch is untouched. Reboot, pick Arch, then:

```bash
sudo efibootmgr -v            # find the nixos entry, delete with -b <XXXX> -B
# optionally delete the new subvolumes
sudo mount /dev/nvme0n1p1 /mnt
sudo btrfs subvolume delete /mnt/@nixos /mnt/@nix
```
