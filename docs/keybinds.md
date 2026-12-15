# Keybinds

`mainMod` is **ALT** (`hyprland.lua`, the `local mainMod = "ALT"` line) — not SUPER.

Sources of truth:

- `home/files/.config/hypr/hyprland.lua`, linked into `~/.config/hypr` by Hjem.
- `hyprctl binds` prints the live list, including anything changed at runtime.

This file is hand-maintained; update it when the binds change.

## Launch and panels

| Bind | Action |
| --- | --- |
| `ALT+Q` | Ghostty terminal |
| `ALT+E` | Luciole file manager |
| `ALT+SHIFT+E` | yazi, in a floating Ghostty |
| `ALT+SPACE` | Noctalia launcher |
| `ALT+S` | Noctalia control center |
| `ALT+COMMA` | Noctalia settings |
| `ALT+ESCAPE` | Session menu (lock, logout, reboot, shutdown) |
| `ALT+SHIFT+V` | Clipboard history |
| `ALT+TAB` | Window switcher (hold) |
| `ALT+SHIFT+O` | Toggle every Noctalia OSD popup off/on |
| `ALT+\` | 1Password on the special workspace (keycode 51) |

## Windows

| Bind | Action |
| --- | --- |
| `ALT+C` | Close window |
| `ALT+V` | Toggle floating |
| `ALT+F` | Toggle fullscreen |
| `ALT+P` | Toggle pseudo-tile (dwindle only) |
| `ALT+LEFT` / `ALT+H` | Focus left |
| `ALT+RIGHT` / `ALT+L` | Focus right |
| `ALT+UP` / `ALT+K` | Focus up |
| `ALT+DOWN` / `ALT+J` | Focus down |
| `ALT+LMB` drag | Move window |
| `ALT+RMB` drag | Resize window |
| `ALT+G` | Move window to the special workspace |
| `ALT+T` | Toggle the special workspace |

## Workspaces

| Bind | Action |
| --- | --- |
| `ALT+1` … `ALT+9`, `ALT+0` | Focus workspace (0 = 10) |
| `ALT+SHIFT+1` … `ALT+0` | Move focused window to workspace |
| `ALT+scroll up` / `ALT+scroll down` | Previous / next workspace |
| `ALT+SHIFT+SPACE` | Next keyboard layout (currently US only) |

## Layouts

The startup layout is **master** (`general.layout` in `hyprland.lua`). The three
switches below are runtime-only: they apply immediately and reset to master at
the next login.

| Bind | Action |
| --- | --- |
| `ALT+SHIFT+D` | Dwindle |
| `ALT+SHIFT+M` | Master |
| `ALT+SHIFT+S` | Scrolling (niri-style tape) |
| `ALT+RETURN` | `swapwithmaster`: swap the focused window in as master |
| `ALT+SHIFT+RETURN` | `focusmaster`: toggle focus master ↔ first child |
| `ALT+]` / `ALT+[` | `cyclenext` / `cycleprev` through the stack |

`swapwithmaster` keeps focus on the window it promotes; pressing it again while
the master is focused rotates the next stack window in. The master messages are
no-ops in dwindle and scrolling.

## Screenshots

| Bind | Action |
| --- | --- |
| `PRINT` | Full monitor |
| `ALT+PRINT` | Focused window |
| `SHIFT+PRINT` | Region |

Noctalia saves to `~/Pictures/Screenshots` and copies to the clipboard
(`[shell.screenshot]` in the Noctalia config).

## Media keys

| Key | Action |
| --- | --- |
| Volume up / down / mute | `noctalia msg volume-*`, with the Noctalia OSD |
| Brightness up / down | `noctalia msg brightness-*`, with the OSD |
| Play/pause, previous, next | `playerctl` |

## Inside Noctalia panels

Noctalia's default `[keybinds]`, used inside its panels, Settings, Control
Center, session menu and screenshot selection. These are shell-local, never
global.

| Key | Action |
| --- | --- |
| `RETURN` / `KP_ENTER` | Activate the focused control |
| `ESCAPE` | Close the panel or dismiss the operation |
| Arrows | Move within the focused pane |
| `TAB` / `SHIFT+TAB` | Switch sidebar ↔ content (Settings, Control Center) |
| `CTRL+TAB` / `CTRL+SHIFT+TAB` | Cycle categories / tabs |
| `CTRL+C` / `CTRL+S` | Copy / save (screenshots) |
| `CTRL+A` | Select all monitors (region capture) |
| `DELETE` | Delete the selected item (for example a clipboard entry) |

Override them in `[keybinds]` in the Noctalia config, or in Settings → Shell →
Keybinds. Chords recorded in the GUI are written to
`~/.local/state/noctalia/settings.toml` and take priority over the Nix-managed
`config.toml`. `SUPER` chords are rejected there because the compositor owns
them.
