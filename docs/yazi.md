# yazi as the file chooser

Hyprland's `FileChooser` portal is `xdg-desktop-portal-termfilechooser`, using
the maintained `hunkyburrito` fork packaged in nixpkgs. `modules/desktop.nix`
points it at the package's `yazi-wrapper.sh` and launches it in Ghostty:

- `cmd` → `…/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh`
- `TERMCMD` → `${pkgs.ghostty}/bin/ghostty -e`
- `PATH` → `${pkgs.yazi}/bin:/run/current-system/sw/bin:/usr/bin:/bin`

The system config is `/etc/xdg/xdg-desktop-portal-termfilechooser/config`.
A user config in `~/.config/xdg-desktop-portal-termfilechooser/config` wins,
so you can experiment without rebuilding. After changing either, restart the
portal:

```bash
systemctl --user restart xdg-desktop-portal.service
```

If no terminal appears when an app opens a dialog, check
`journalctl --user -u xdg-desktop-portal -b`.

## How a file dialog behaves

The wrapper passes `--chooser-file` to yazi, so **`Enter` picks the entry** and
quits instead of opening it in another application.

- Single file: move to it and press `Enter`.
- Multiple files: `Space` to toggle each, then `Enter`.
- Directory: press `Enter` on it, or enter it and press `q` (the wrapper falls
  back to the current working directory).
- Save dialog: `a` to create the target name (or `r` to rename), then `Enter`.
- Cancel: `Q` (quit without writing the chooser file).

Because `Enter` is the selection key, `Q` is the reliable abort. `q` is still
useful when selecting the directory you are currently in.

## Yazi basics

| Key | Action |
|---|---|
| `h` / `l` | parent / enter directory |
| `j` / `k` | next / previous entry |
| `gg` / `G` | top / bottom |
| `Ctrl+u` / `Ctrl+d` | half page up / down |
| `H` / `L` | back / forward in directory history |
| `Space` | toggle selection |
| `Ctrl+a` | select all |
| `v` | visual selection mode |
| `Enter` | open (or pick, in the portal) |
| `y` / `x` / `p` | yank / cut / paste |
| `d` / `D` | move to trash / delete permanently |
| `a` / `r` | create / rename |
| `.` | toggle hidden files |
| `s` / `S` | search names with fd / contents with ripgrep |
| `z` / `Z` | jump with fzf / zoxide |
| `/` / `?` | find next / previous |
| `[` / `]` | previous / next tab |
| `t t` | new tab |
| `w` | task manager |
| `~` or `F1` | help |

Start with `~`; it lists every binding for the current mode. Press `Esc` to
clear a selection or leave visual mode.

## Configuration

Yazi reads `~/.config/yazi/yazi.toml`, `keymap.toml`, and `theme.toml`.
The defaults are good for learning. A small starting point:

```toml
# ~/.config/yazi/yazi.toml
[mgr]
show_hidden = true
linemode = "size"
ratio = [1, 4, 3]
```

`ya` ships with yazi and manages plugins/flavors (`ya pkg add …`).

## Try it

On Arch, yazi is already installed: run `yazi` in a terminal. On NixOS it is in
`environment.systemPackages`; use `yazi` or `ghostty -e yazi`. The portal only
invokes it when an application opens a file dialog.

Hyprland's `Mod+E` file manager now opens `ghostty -e yazi` in a floating
window, so yazi replaces Nautilus for file browsing too.

## In Neovim

`yazi.nvim` opens yazi in a floating window and sends whatever you pick back
to Neovim. It is the only file manager in the editor (there is no netrw
hijack; `mini.files` was dropped for it).

| Key | Action |
|---|---|
| `<leader>e` | yazi, starting at the current buffer's file |
| `<leader>E` | yazi, starting in Neovim's working directory |

Inside the float, the plugin's own keymaps choose what happens to the picked
file: `<C-v>` vertical split, `<C-x>` horizontal split, `<C-t>` new tab,
`<C-q>` quickfix list, `<C-s>` grep the current yazi directory (via
`mini.pick`), `<C-y>` copy the relative path, `<f1>` help.

Two behaviours worth knowing:

- Yazi is the source of truth for file operations. Renaming, moving or
  deleting a file in yazi updates the open buffer **and** running LSP servers.
- Closing yazi does not change Neovim's working directory
  (`change_neovim_cwd_on_close = false`). Use `:cd` or `<leader>E` if that is
  what you want.

Config lives in `home/files/.config/nvim/lua/config/yazi.lua`; yazi's own
settings are in `~/.config/yazi/` as described above.

