#!/usr/bin/env bash
# DESTRUCTIVE: wipe the Windows disk (nvme0n1) and prepare it for NixOS.
#
# Works both from Arch and from the NixOS installer ISO.
#   sudo bash scripts/wipe-windows.sh
#
# Safety: refuses unless the target is the 970 EVO Plus, the shared /home is on
# a different btrfs disk, nothing from the target is mounted, and you type ERASE.
set -euo pipefail

TARGET=/dev/nvme0n1
SHARED_HOME_DEV=/dev/nvme1n1p2
MNT=/mnt/nixos

for tool in wipefs sgdisk mkfs.btrfs lsblk findmnt partprobe; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "ABORT: '$tool' not found."
    echo "On the NixOS ISO: nix-shell -p gptfdisk util-linux btrfs-progs"
    exit 1
  }
done

echo "This will DESTROY every partition on $TARGET (Windows)."
lsblk -o NAME,SIZE,FSTYPE,PARTTYPENAME,MODEL "$TARGET"
echo

model=$(lsblk -dno MODEL "$TARGET")
case "$model" in
  *"970 EVO Plus"*) ;;
  *) echo "ABORT: $TARGET is '$model', not the 970 EVO Plus"; exit 1 ;;
esac

# Refuse if the target currently backs /, /home or /boot.
for mp in / /home /boot; do
  src=$(findmnt -no SOURCE --target "$mp" 2>/dev/null || true)
  case "$src" in
    "$TARGET"*) echo "ABORT: $mp is served by $src"; exit 1 ;;
  esac
done

# Shared /home must be a different disk, and must be btrfs — whether or not it
# happens to be mounted right now (it is not, on the installer ISO).
if findmnt -q --target /home; then
  home_dev=$(findmnt -no SOURCE --target /home)
else
  home_dev=$SHARED_HOME_DEV
fi
home_fs=$(lsblk -no FSTYPE "$home_dev" 2>/dev/null | head -1)
echo "shared /home device: $home_dev ($home_fs)"
case "$home_fs" in
  btrfs*) ;;
  *) echo "ABORT: $home_dev is not btrfs; refusing to continue"; exit 1 ;;
esac

read -r -p "Type ERASE to wipe $TARGET: " ans
[[ "$ans" == "ERASE" ]] || { echo "aborted"; exit 1; }

# Unmount anything still on the target, then verify it really is clear.
umount "${TARGET}"* 2>/dev/null || true
still=$(findmnt -rno SOURCE | grep -E "^${TARGET}" || true)
if [ -n "$still" ]; then
  echo "ABORT: still mounted: $still"
  exit 1
fi

wipefs -a "$TARGET"
sgdisk --zap-all "$TARGET"
sgdisk -n 1:0:0 -t 1:8300 -c 1:NIXOS "$TARGET"
partprobe "$TARGET"
sleep 1

mkfs.btrfs -L NIXOS -f "${TARGET}p1"

mkdir -p "$MNT"
mount "${TARGET}p1" "$MNT"
btrfs subvolume create "$MNT/@nixos"
btrfs subvolume create "$MNT/@nix"
umount "$MNT"

echo
echo "Done: $TARGET has one btrfs partition labelled NIXOS with @nixos and @nix."
echo
echo "Next: follow docs/migration-runbook.md step 4, i.e."
echo "  OPTS=compress=zstd:3,ssd,discard=async,space_cache=v2,noatime"
echo "  mount -o subvol=@nixos,\$OPTS /dev/nvme0n1p1 /mnt"
echo "  mkdir -p /mnt/{nix,home,boot}"
echo "  mount -o subvol=@nix,\$OPTS /dev/nvme0n1p1 /mnt/nix"
echo "  mount -o subvol=@home,compress=zstd:3,\$OPTS $SHARED_HOME_DEV /mnt/home"
echo "  mount /dev/nvme1n1p1 /mnt/boot"
echo "  nixos-install --flake /mnt/home/martin/Projects/corellia-nixos#corellia --root /mnt"
echo
echo "Stale firmware entries (optional, after the install boots):"
echo "  efibootmgr -v | grep -i windows"
echo "  efibootmgr -b <XXXX> -B"
