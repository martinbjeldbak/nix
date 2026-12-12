#!/usr/bin/env bash
# Move (never delete) obvious Arch-era config leftovers into a quarantine dir.
# Dry-run by default; nothing moves until you pass --apply.
#
#   bash scripts/prune-arch-config.sh            # show what would move
#   bash scripts/prune-arch-config.sh --apply    # move it
#
# Run AFTER the first NixOS boot, before launching desktop apps.
set -euo pipefail

CONFIG="${HOME}/.config"
DATA="${HOME}/.local/share"
STAMP="$(date +%Y%m%d)"
QUARANTINE="${CONFIG}/.arch-cruft-${STAMP}"
APPLY=0
[[ "${1:-}" == "--apply" ]] && APPLY=1

# Clearly dead: Arch-only tooling, manual backups, replaced services.
DEAD=(
  "${CONFIG}/yay"
  "${CONFIG}/dunst"
  "${CONFIG}/i3"
  "${CONFIG}/xfce4"
  "${CONFIG}/sunshine"
  "${CONFIG}/hyprpanel"
  "${CONFIG}/ulauncher"
  "${CONFIG}/walker"
  "${CONFIG}/wal"
  "${CONFIG}/rofi-backup"
  "${CONFIG}/waybar-backup"
  "${CONFIG}/OpenRGB-bak"
  "${CONFIG}/nvim-bak"
  "${CONFIG}/nvim-bak2"
  "${CONFIG}/nvim-bak-pre-012"
  "${CONFIG}/electron-builder.json"
  "${CONFIG}/monitors.xml~"
  "${DATA}/nvim-pre-012"
)

# Review before removing: only if you don't use that app on NixOS.
REVIEW=(
  "${CONFIG}/hexchat"
  "${CONFIG}/transmission-remote-gtk"
  "${CONFIG}/spotify-tui"
  "${CONFIG}/gwe"
  "${CONFIG}/fcitx"
  "${CONFIG}/fcitx5"
  "${CONFIG}/ibus"
  "${CONFIG}/balenaEtcher"
  "${CONFIG}/beekeeper-studio"
  "${CONFIG}/adept"
  "${CONFIG}/astro"
  "${CONFIG}/WebCord"
  "${CONFIG}/discord"
  "${CONFIG}/BraveSoftware"
  "${CONFIG}/vivaldi"
  "${CONFIG}/vivaldi-snapshot"
  "${CONFIG}/chromium"
  "${CONFIG}/epiphany"
  "${CONFIG}/FreeTube"
  "${CONFIG}/microsoft-edge-dev"
  "${CONFIG}/google-chrome-beta"
  "${CONFIG}/google-chrome-unstable"
  "${CONFIG}/flutter"
  "${CONFIG}/fvm"
  "${CONFIG}/yarn"
  "${CONFIG}/go"
  "${CONFIG}/dlv"
  "${CONFIG}/menus"
  "${CONFIG}/tool_state"
  "${CONFIG}/Ultralytics"
  "${CONFIG}/unity3d"
  "${CONFIG}/cef_user_data"
  "${CONFIG}/ow-electron"
  "${CONFIG}/simple-update-notifier"
)

show() {
  local label="$1"; shift
  local found=0
  echo "== ${label} =="
  for p in "$@"; do
    if [ -e "$p" ]; then
      found=1
      printf '  %-6s %s\n' "$(du -sh "$p" 2>/dev/null | cut -f1)" "$p"
    fi
  done
  [ "$found" = 0 ] && echo "  (none present)"
}

show "clearly dead" "${DEAD[@]}"
echo
show "review (only if you don't use the app)" "${REVIEW[@]}"

if [ "$APPLY" = 1 ]; then
  echo
  echo "moving dead entries to $QUARANTINE"
  mkdir -p "$QUARANTINE"
  for p in "${DEAD[@]}"; do
    [ -e "$p" ] || continue
    mv -- "$p" "$QUARANTINE/$(basename "$p")"
    echo "  moved $(basename "$p")"
  done
  echo
  echo "Done. Delete $QUARANTINE once you're happy."
else
  echo
  echo "Dry run. Re-run with --apply to move the 'clearly dead' entries."
fi
