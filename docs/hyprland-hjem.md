# Hjem

Status: **in use**. Upstream guide:
<https://wiki.hypr.land/nix/configuring-hyprland-with-hjem/>

Hjem is a home-directory module system: an alternative to home-manager that
manages files and packages for a user, without home-manager's `programs.*`
option modules. It is wired up in `flake.nix` via `hjem.nixosModules.default`,
and the user is declared in `home/martin.nix`.

Because `/home` is a separate disk that only this system mounts, every managed
dotfile is a plain symlink into the store — there is no second OS that could
boot and find the links dangling.

## Layout

| Path | Contents |
|---|---|
| `home/files/` | plain files mirroring `$HOME`, including `.zshrc`, `.ssh/config` and `.config/hypr/hyprland.lua` |
| `home/externals.nix` | pinned `fetchFromGitHub` derivations for the Catppuccin theme trees |
| `home/martin.nix` | the `hjem.users.martin` module: packages, the file tree, per-file theme links |
| `home/noctalia/` | Noctalia's `config.toml` and palette template, linked into `~/.config/noctalia` |

Editing a dotfile: edit the file in `home/files`, then `just switch`.

## Where this differs from the guide

- **The compositor config is a plain source, not inline text.** `hyprland.lua`
  is linked verbatim, so it stays a normal editable file rather than a Nix
  string with interpolation. Monitor descriptions and modes are literals in
  that file; there is no `custom.host.monitors` option.
- **Files are linked individually, never as directories.** `linkTree` in
  `home/martin.nix` walks `home/files` and emits one entry per file. A
  directory link would be read-only, and several managed directories are
  written at runtime — Noctalia generates `~/.config/hypr/themes/noctalia.lua`,
  which is why `~/.config/hypr/themes` must stay a real directory with only the
  four Catppuccin palettes linked into it.
- **Theme trees that nothing writes to are directory links.** bat, btop, atuin,
  alacritty and delta are read-only by nature, so those are symlinked as whole
  directories.
- **tmux is not a dotfile here.** `programs.tmux` in `modules/tmux.nix` writes
  `/etc/tmux.conf` and takes its plugins from nixpkgs, so they update with the
  flake lock. There is no plugin manager: `prefix + I` and `prefix + U` do
  nothing.
- **No `hjem-impure`.** Dotfiles are edited in this repo and activated with
  `just switch`; there is no writable-symlink shim to forget to copy back.
  `hjem-impure` remains an option if live-editing configs becomes worth it.

## Things to know

- `clobberFiles = true`, so the first activation replaced the real files that
  were already in `$HOME` with store symlinks.
- bat's theme cache is a binary blob in `~/.cache/bat`, so it cannot be
  declared. `bat-cache.service` (`modules/desktop.nix`) rebuilds it at login;
  without that, a theme bump leaves the cache stale and bat refuses to start.
- Noctalia's `config.toml` is not validated at build time. Run
  `noctalia config validate` after editing it.
- Adding a file means dropping it in `home/files` — the linker picks it up on
  the next build, with no entry to write by hand.
