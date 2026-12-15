# Pinned sources for the Catppuccin theme archives and the tmux plugins, which
# chezmoi and the tmux plugin manager used to download at runtime (see
# .chezmoiexternal.toml in the old dotfiles repo). Pinned by revision so a
# rebuild fetches the same bytes.
#
# The earlier brew of this config let chezmoi refresh these every week; here a
# bump is a deliberate `just switch`. `nix flake update` does not touch them.
{ pkgs }:
let
  github =
    owner: repo: rev: hash:
    pkgs.fetchFromGitHub {
      inherit
        owner
        repo
        rev
        hash
        ;
    };

  catppuccin =
    repo: rev: hash:
    pkgs.fetchFromGitHub {
      owner = "catppuccin";
      inherit repo rev hash;
    };

  # Repos that keep their themes in a `themes/` directory: copy just that.
  themeTree =
    name: src:
    pkgs.runCommandLocal "catppuccin-${name}-themes" { } ''
      mkdir -p $out
      cp -rL ${src}/themes/. $out/
    '';
in
{
  delta =
    catppuccin "delta" "011516f5d14f66b771b3e716f29c77231e008c74"
      "sha256-lztkxX9O41YossvRzpR7tqxMhDNT1Efy2JvkCwtsiXQ=";

  # Themes live in themes/ upstream; expose the directory contents as $out.
  atuin = themeTree "atuin" (
    catppuccin "atuin" "68aa64b77573c235044b614e752a781701af4eec"
      "sha256-4V9Rz37PlBLB1E3JVVYzrJwe9XXlKAFAO5gxWW/cTCw="
  );
  bat = themeTree "bat" (
    catppuccin "bat" "6810349b28055dce54076712fc05fc68da4b8ec0"
      "sha256-lJapSgRVENTrbmpVyn+UQabC9fpV1G1e+CdlJ090uvg="
  );
  btop = themeTree "btop" (
    catppuccin "btop" "f437574b600f1c6d932627050b15ff5153b58fa3"
      "sha256-mEGZwScVPWGu+Vbtddc/sJ+mNdD2kKienGZVUcTSl+c="
  );

  # Hyprland palette: v2.0.0, the version hyprland.lua's fallback expects.
  # Flattened so individual files can be linked (see home/martin.nix): the
  # directory itself must stay writable because Noctalia generates
  # themes/noctalia.lua into it.
  hyprland = themeTree "hyprland" (
    catppuccin "hyprland" "f62df0599e8c2e8adae74edac6faa268838d7644"
      "sha256-jGqBpSQa793phan9PeU2yXMX1nxzYClthQSeTwdqgEQ="
  );

  # Alacritty keeps its themes at the repository root.
  alacritty = pkgs.runCommandLocal "catppuccin-alacritty-themes" { } ''
    mkdir -p $out
    cp -L ${
      catppuccin "alacritty" "3471f96779050275eacc173b540e2d47e7b8820f"
        "sha256-zazXTzO3Jwuhlt82IysHiRbmDPEB1xvNc291nONmvHA="
    }/catppuccin-*.toml $out/
  '';

  # tmux plugins. home/martin.nix links each as a directory under
  # ~/.config/tmux/plugins and tmux.conf runs its entry script. Pinned to the
  # commits the tmux plugin manager had installed, so updating one is a
  # revision bump here rather than `prefix + U`.
  tmuxPlugins = {
    tmux-yank =
      github "tmux-plugins" "tmux-yank" "acfd36e4fcba99f8310a7dfb432111c242fe7392"
        "sha256-/5HPaoOx2U2d8lZZJo5dKmemu6hKgHJYq23hxkddXpA=";
    vim-tmux-navigator =
      github "christoomey" "vim-tmux-navigator" "c45243dc1f32ac6bcf6068e5300f3b2b237e576a"
        "sha256-IEPnr/GdsAnHzdTjFnXCuMyoNLm3/Jz4cBAM0AJBrj8=";
    # The plugin manager filed catppuccin/tmux under its repository name.
    tmux =
      github "catppuccin" "tmux" "9d21d7ccd50df82bd732be2850ce2798e78b6391"
        "sha256-Xk3LogY3B2bZbUWyTHa2nap4Rn0bU2QgYlHlkngMPsk=";
    tmux-open =
      github "tmux-plugins" "tmux-open" "763d0a852e6703ce0f5090a508330012a7e6788e"
        "sha256-Thii7D21MKodtjn/MzMjOGbJX8BwnS+fQqAtYv8CjPc=";
    tmux-resurrect =
      github "tmux-plugins" "tmux-resurrect" "cff343cf9e81983d3da0c8562b01616f12e8d548"
        "sha256-FcSjYyWjXM1B+WmiK2bqUNJYtH7sJBUsY2IjSur5TjY=";
    tmux-cpu =
      github "tmux-plugins" "tmux-cpu" "bcb110d754ab2417de824c464730c412a3eb2769"
        "sha256-OrQAPVJHM9ZACyN36tlUDO7l213tX2a5lewDon8lauc=";
  };
}
