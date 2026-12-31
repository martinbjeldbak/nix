# ~/martin — Hjem user configuration.
#
# Every dotfile here is a normal symlink into the store: /home is only ever
# mounted by this system, so nothing can end up reading a dangling link.
#
# Files live under ./files as plain files mirroring $HOME, so editing one is
# exactly like editing a dotfile — then `just switch`.
{ pkgs, lib, ... }:
let
  externals = import ./externals.nix { inherit pkgs; };

  # Recursively expand a directory into hjem `files` entries.
  #
  # Deliberately links individual files, never directories: several managed
  # directories are written into at runtime (Noctalia drops
  # ~/.config/hypr/themes/noctalia.lua, nvim and rpcs3 create sibling files),
  # and a read-only directory symlink would break them.
  linkTree =
    dir: prefix:
    lib.concatMapAttrs (
      name: type:
      let
        rel = if prefix == "" then name else "${prefix}/${name}";
        path = dir + "/${name}";
      in
      if type == "directory" then
        linkTree path rel
      else
        {
          ${rel}.source = path;
        }
    ) (builtins.readDir dir);
in
{
  hjem.users.martin = {
    user = "martin";
    directory = "/home/martin";

    # Adopt real files already present on the first activation rather than
    # refusing to overwrite them.
    clobberFiles = true;

    packages = with pkgs; [
      # shell / CLI
      atuin
      bat
      delta
      direnv
      nix-direnv # sourced from .zshrc in ./files
      eza
      fastfetch
      fd
      fzf
      gh
      just
      lazygit
      mise
      neovim
      ripgrep
      starship # prompt; .zshrc evals `starship init zsh`
      trash-cli
      zoxide

      # languages / runtimes
      devenv
      go
      nodejs
      pnpm
      python3
      rustup
      uv

      # nix tooling
      nixd
      nixfmt

      # editor tooling — LSP servers, conform formatters and nvim-lint linters
      # (see home/files/.config/nvim/lua/config/{lsp,format,lint}.lua)
      actionlint
      basedpyright
      bash-language-server
      buf
      checkmake
      dockerfile-language-server
      gcc # C compiler for tree-sitter parser builds
      gopls
      gotools # goimports
      hadolint
      lua-language-server
      marksman
      prettierd
      ruff
      stylua
      taplo
      typescript
      typescript-language-server
      vscode-langservers-extracted # jsonls, eslint-ls
      yaml-language-server # yamlls

      # lint / format
      markdownlint-cli2
      prek
      prettier
      shellcheck
      shfmt
      typos
      tree-sitter
      vale
      yamllint

      # infra / k8s
      cilium-cli
      cmctl
      fluxcd
      helmfile
      kubernetes-helm
      kubectl
      kustomize
      k9s
      restic
      sops
      talosctl

      # networking / debugging
      iperf3
      inetutils
      mitmproxy
      tcpdump

      # game development
      # 4.8 explicitly: nixpkgs' bare `godot` is still 4.7.2. The export
      # templates linked in ./files below are built from the same attribute, so
      # bump both together or exports will fail with "no export template found".
      godot_4_8

      # misc tools
      vscode-fhs
      yt-dlp
      yubikey-manager

      # desktop shell (unit lives in modules/desktop.nix)
      noctalia
    ];

    files = linkTree ./files "" // {
      # Noctalia shell config. Nothing validates it at build time, so check by
      # hand after editing: noctalia config validate
      ".config/noctalia/config.toml".source = ./noctalia/config.toml;

      # The active palette, declared here rather than chosen in the GUI:
      # noctalia-theme.service (modules/desktop.nix) re-asserts it at login.
      # v2 palette format, converted from the "Catppuccin Frappe Mauve"
      # community palette; Frappé for dark, Latte for light.
      ".config/noctalia/palettes/catppuccin-frappe.json".source =
        ./noctalia/palettes/catppuccin-frappe.json;

      # Palette templates used by [theme.templates.user.*]. Their outputs
      # (~/.config/hypr/themes/noctalia.lua, ~/.config/tmux/themes/noctalia.conf,
      # ~/.config/git/delta-mode.gitconfig, ~/.config/starship.toml) are written
      # by Noctalia at runtime, which is why those directories are not directory
      # links and why ~/.config/starship.toml is no longer a file in ./files.
      ".config/noctalia/templates/hyprland.lua".source = ./noctalia/templates/hyprland.lua;
      ".config/noctalia/templates/tmux.conf".source = ./noctalia/templates/tmux.conf;
      ".config/noctalia/templates/delta-dark.gitconfig".source =
        ./noctalia/templates/delta-dark.gitconfig;
      ".config/noctalia/templates/delta-light.gitconfig".source =
        ./noctalia/templates/delta-light.gitconfig;
      ".config/noctalia/templates/starship.toml".source = ./noctalia/templates/starship.toml;
      # Runs as the tmux template's post_hook. Not executable in the store, so
      # the hook invokes it as `bash <path>`.
      ".config/noctalia/hooks/tmux-reload.sh".source = ./noctalia/hooks/tmux-reload.sh;

      # Catppuccin Hyprland palette, linked file by file so the directory
      # stays writable for the generated noctalia.lua.
      ".config/hypr/themes/catppuccin-frappe.lua".source = "${externals.hyprland}/catppuccin-frappe.lua";
      ".config/hypr/themes/catppuccin-latte.lua".source = "${externals.hyprland}/catppuccin-latte.lua";
      ".config/hypr/themes/catppuccin-macchiato.lua".source =
        "${externals.hyprland}/catppuccin-macchiato.lua";
      ".config/hypr/themes/catppuccin-mocha.lua".source = "${externals.hyprland}/catppuccin-mocha.lua";

      # Read-only theme trees (nothing writes into these).
      ".config/alacritty/themes".source = externals.alacritty;
      ".config/atuin/themes".source = externals.atuin;
      ".config/bat/themes".source = externals.bat;
      # Noctalia's btop template writes ~/.config/btop/themes/noctalia.theme on
      # every palette change. Link the Catppuccin fallbacks file-by-file so the
      # directory itself stays writable (same rule as the Hyprland themes
      # above): linking the whole directory made every render fail with
      # "failed to write template output .../btop/themes/noctalia.theme".
      ".config/btop/themes/catppuccin_frappe.theme".source = "${externals.btop}/catppuccin_frappe.theme";
      ".config/btop/themes/catppuccin_latte.theme".source = "${externals.btop}/catppuccin_latte.theme";
      ".config/btop/themes/catppuccin_macchiato.theme".source =
        "${externals.btop}/catppuccin_macchiato.theme";
      ".config/btop/themes/catppuccin_mocha.theme".source = "${externals.btop}/catppuccin_mocha.theme";
      ".local/share/delta-catppuccin".source = externals.delta;

      # Godot looks for export templates in ~/.local/share/godot/export_templates
      # (the editor's "Manage Export Templates" writes there). Linked from the
      # store so Export works offline out of the box; the version directory
      # inside (4.8.stable) must match the editor, hence the same
      # `godot_4_8` attribute as the package above. Safe to make a read-only
      # directory link: nothing writes here unless the editor downloads a
      # different template set by hand.
      ".local/share/godot/export_templates".source =
        "${pkgs.godot_4_8.export-templates-bin}/share/godot/export_templates";
    };
  };
}
