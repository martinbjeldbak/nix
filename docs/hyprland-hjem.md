# Hyprland config via Hjem

Status: idea, not implemented. Upstream guide:
<https://wiki.hypr.land/nix/configuring-hyprland-with-hjem/>

Hjem is a home-directory module system (an alternative to home-manager) that
can deploy files under `~/.config` from the Nix config. For Hyprland, that
means `~/.config/hypr/hyprland.lua` can be generated inline or sourced from
this repo.

## From the guide

- Inline with Nix string interpolation:

  ```nix
  hjem.users.martin.xdg.config.files."hypr/hyprland.lua".text = /* lua */ ''
    local monitor1 = "${config.custom.host.monitors."1"}"
    -- ...
  '';
  ```

- Source an existing file instead (no interpolation):

  ```nix
  hjem.users.martin.xdg.config.files."hypr/hyprland.lua".source =
    ./hypr/hyprland.lua;
  ```

- Split it into `rules.lua`, `keybinds.lua`, `animations.lua`, etc. and source
  each one.
- Linking a whole directory makes it read-only. `findFiles.nix`
  (<https://github.com/Michael-C-Buckley/findFiles.nix>) links the files inside
  it recursively instead.
- For iteration, `hjem-impure`
  (<https://github.com/Rexcrazy804/hjem-impure>) replaces the Hjem symlinks with
  writable files so you can edit and reload without rebuilding. Those edits are
  lost on the next `nixos-rebuild switch` or reboot, so copy them back into the
  repo.

## Caveat for corellia

`/home` is shared with Arch, and Arch does not mount `/nix`. Hjem, like
home-manager, would leave dangling symlinks in `~/.config/hypr` when booting
Arch. chezmoi owns dotfiles today for exactly this reason. Resolve that first
(e.g. only adopt Hjem after Arch is retired, or use a strategy that does not
point into the Nix store) before moving the Hyprland config to Hjem.
