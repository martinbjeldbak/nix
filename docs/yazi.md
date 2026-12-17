# yazi

yazi is the TUI file manager. `ALT+SHIFT+E` opens it in a floating Ghostty
(`hyprland.lua`), `yazi.nvim` uses it inside Neovim, and the `y` function in
`.zshrc` runs it in a terminal and follows it into the last directory you
visited.

The desktop's Open/Save dialogs are **not** yazi: the `FileChooser` portal is
Luciole, which draws the picker in the session itself (see `xdg.portal` in
`modules/desktop.nix`). `GTK_USE_PORTAL=1` is set system-wide so GTK apps and
Firefox use it.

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
| `Enter` | open |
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

yazi is in `environment.systemPackages`; run `yazi`, or `ghostty -e yazi` for a
window of its own. `ALT+E` opens Luciole for GUI file browsing.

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
