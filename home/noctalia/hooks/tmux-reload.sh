#!/usr/bin/env bash
# Retint every running tmux server after Noctalia rewrote the tmux palette.
#
# post_hook of the [theme.templates.user.tmux] entry in
# ~/.config/noctalia/config.toml: Noctalia has just written
# ~/.config/tmux/themes/noctalia.conf from the active palette, but a server that
# is already running keeps the styles it read at startup, so the file has to be
# sourced again. The hook runs from noctalia.service, which has no $TMUX to
# inherit, hence the walk over sockets -- the same way the community tmux
# template's apply.sh does it.
set -euo pipefail

theme_file="${XDG_CONFIG_HOME:-$HOME/.config}/tmux/themes/noctalia.conf"

if ! command -v tmux >/dev/null 2>&1; then
  echo "Warning: tmux not on PATH, not retinting any tmux server" >&2
  exit 0
fi
[ -f "$theme_file" ] || exit 0

socket_dir="${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)"

for socket_path in "$socket_dir"/*; do
  [ -S "$socket_path" ] || continue

  # Only retint servers that run modules/tmux.nix's config: it is the one that
  # sets the marker, so a stray server with a foreign config is left alone.
  [ "$(tmux -N -S "$socket_path" show -gv @noctalia_managed 2>/dev/null)" = 1 ] || continue

  tmux -N -S "$socket_path" source-file "$theme_file"
done
