# Hjem

Status: **in use** — chezmoi was replaced by Hjem in December 2026, once Arch
was retired and store symlinks under `$HOME` could no longer dangle. That
constraint was the only thing keeping dotfiles out of the store: while Arch
shared `/home` it booted without `/nix`, so every store symlink dangled there.
Upstream guide:
<https://wiki.hypr.land/nix/configuring-hyprland-with-hjem/>

Hjem is a home-directory module system: an alternative to home-manager that
manages files and packages for a user, without home-manager's `programs.*`
option modules. It is wired up in `flake.nix` via `hjem.nixosModules.default`,
and the user is declared in `home/martin.nix`.

## Layout

| Path | Contents |
|---|---|
| `home/files/` | plain files mirroring `$HOME`, including `.zshrc`, `.ssh/config` and `.config/hypr/hyprland.lua` |
| `home/externals.nix` | pinned `fetchFromGitHub` derivations for the theme archives chezmoi downloaded |
| `home/martin.nix` | the `hjem.users.martin` module: packages, the file tree, per-file theme links |
| `home/noctalia/` | Noctalia's `config.toml` and palette template, linked into `~/.config/noctalia` |

Editing a dotfile is the same as before: edit the file in `home/files`, then
`just switch`.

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

## What replaced what

| chezmoi | Here |
|---|---|
| `.chezmoiexternal.toml` archives (catppuccin themes, tpm) | `home/externals.nix`, pinned by revision and hash. tmux itself is no longer a dotfile: `programs.tmux` takes its plugins from nixpkgs |
| `.tmpl` templates (`.zshrc`, git config, ssh config) | rendered once for Linux with `work_laptop = false`, stored as static files |
| `run_onchange_bat-rebuild-cache.sh.tmp` | run `bat cache --build` by hand after changing bat themes |
| `private_*` 0600 permissions | store symlinks (world-readable); none of the ported files held secrets |
| Arch-era units in `dot_config/systemd` | dropped — NixOS owns audio and Sunshine |

## Things to know

- `clobberFiles = true`, so the first activation replaced chezmoi's real files
  with store symlinks. The old chezmoi source remains at
  `~/.local/share/chezmoi` as a recovery copy; `chezmoi apply` must not be run,
  as it would fight Hjem over the same paths.
- Noctalia's `config.toml` is no longer validated at build time (home-manager's
  `programs.noctalia` used to run `noctalia config validate`). Run
  `noctalia config validate` after editing it.
- Adding a file means dropping it in `home/files` — the linker picks it up on
  the next build, with no entry to write by hand.
