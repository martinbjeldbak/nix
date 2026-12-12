#!/usr/bin/env bash
# Read-only inspection of the Windows disk before wiping it.
# Run with: sudo bash /tmp/opencode/inspect-windows.sh
# Mounts /dev/nvme0n1p3 read-only at /mnt/win and reports what is on it.
set -euo pipefail

DEV=/dev/nvme0n1p3
MNT=/mnt/win

mkdir -p "$MNT"
if mountpoint -q "$MNT"; then
  echo "$MNT already mounted"
else
  mount -o ro "$DEV" "$MNT"
  echo "mounted $DEV read-only at $MNT"
fi

echo
echo "===== top level (sizes) ====="
du -xhd1 "$MNT" 2>/dev/null | sort -h | tail -20

echo
echo "===== users ====="
ls -la "$MNT/Users" 2>/dev/null

echo
echo "===== per-user profile sizes ====="
for u in "$MNT"/Users/*/; do
  [ -d "$u" ] || continue
  sz=$(du -shx "$u" 2>/dev/null | cut -f1)
  echo "$sz  $(basename "$u")"
done

echo
echo "===== biggest files (top 30) ====="
find "$MNT" -xdev -type f -size +200M -printf '%s\t%p\n' 2>/dev/null \
  | sort -nr | head -30 \
  | awk -F'\t' '{printf "%8.1f GB  %s\n", $1/1073741824, $2}'

echo
echo "===== steam libraries ====="
find "$MNT" -xdev -maxdepth 5 -type d -name "steamapps" 2>/dev/null

echo
echo "===== shadow copies / hibernation (informational) ====="
ls -lh "$MNT/hiberfil.sys" "$MNT/pagefile.sys" "$MNT/swapfile.sys" 2>/dev/null || true

echo
echo "Still mounted read-only at $MNT — browse it, copy what you need."
echo "Copy example:"
echo "  rsync -a --info=progress2 \"$MNT/Users/<name>/Documents/\" ~/Downloads/from-windows/Documents/"
echo "Unmount when done:"
echo "  sudo umount $MNT"
