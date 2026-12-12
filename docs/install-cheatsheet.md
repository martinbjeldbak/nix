# Install cheatsheet — corellia

Historical record of the Arch -> NixOS install; the migration is complete.
Kept for the disko layout and the live-ISO sequence.

Result: Windows gone, NixOS on `nvme0n1` (970 EVO Plus), Arch still bootable on
`nvme1n1p2`, `/home` (`@home`) and the ESP (`nvme1n1p1`) shared.

---

## Preflight (from Arch)

- [ ] `backrest`: latest snapshot is recent
- [ ] Ventoy upgraded; both NixOS ISOs hash-verified on the stick
- [ ] `git -C ~/Projects/corellia-nixos status` clean and pushed
- [ ] `hosts/corellia/disko.nix` committed (flakes ignore untracked files)
- [ ] `sudo umount /mnt/win`

## In the live ISO (UEFI boot, graphical ISO)

```bash
sudo -i

# 1. copy the repo to /tmp (disko mounts over /mnt)
mkdir -p /mnt/home
mount -o ro,subvol=@home /dev/nvme1n1p2 /mnt/home
cp -a /mnt/home/martin/Projects/corellia-nixos /tmp/corellia-nixos
umount /mnt/home

# 2. partition, format and mount with disko (wipes only the 970 EVO Plus)
lsblk -o NAME,SIZE,MODEL,SERIAL   # confirm the 970 EVO Plus
nix run github:nix-community/disko/latest -- \
  --mode destroy,format,mount \
  --flake /tmp/corellia-nixos#corellia

# 3. mount the shared ESP and /home
mkdir -p /mnt/boot /mnt/home
mount /dev/disk/by-uuid/FCF9-A890 /mnt/boot
mount -o subvol=@home,compress=zstd:3,noatime \
  /dev/disk/by-uuid/c8acbca9-df42-4675-a74f-f85bc2953aa6 /mnt/home
findmnt /mnt /mnt/nix /mnt/boot /mnt/home

# 4. install
nixos-install --flake /tmp/corellia-nixos#corellia --root /mnt
```

disko never touches `/mnt/boot`; it is the existing shared ESP on `nvme1n1p1`.

## First boot

```bash
passwd martin

# remove Arch-era user units BEFORE launching the desktop session
rm -f ~/.config/systemd/user/openrgb-server.service
rm -f ~/.config/systemd/user/sunshine.service
rm -f ~/.config/systemd/user/default.target.wants/{syncthing,backrest,openrgb-server}.service
rm -f ~/.config/systemd/user/graphical-session.target.wants/{vicinae,waybar,hypridle,hyprpaper,swaync}.service
rm -f ~/.config/systemd/user/wayland-session@hyprland.desktop.target.wants/hyprpanel.service
systemctl --user daemon-reload
```

Then: `nvidia-smi`, `scxctl get`, `sysctl net.ipv4.tcp_congestion_control`,
Steam library, `podman run --rm hello-world`, `oo7-cli list-collections`,
`systemctl --user status {vicinae,waybar,hypridle,hyprpaper,swaync}`,
`ls /mnt/data`.

## If it goes wrong

Arch is untouched. Reboot, pick Arch, then:

```bash
sudo efibootmgr -v            # find the nixos entry, delete with -b <XXXX> -B
# optionally delete the new subvolumes
sudo mount /dev/nvme0n1p1 /mnt
sudo btrfs subvolume delete /mnt/@nixos /mnt/@nix
```
