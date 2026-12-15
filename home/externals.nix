# Pinned sources for the Catppuccin theme archives that chezmoi used to
# download at runtime (see .chezmoiexternal.toml in the old dotfiles repo).
# Pinned by revision so a rebuild fetches the same bytes.
#
# The earlier brew of this config let chezmoi refresh these every week; here a
# bump is a deliberate `just switch`. `nix flake update` does not touch them.
{ pkgs }:
let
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
}
