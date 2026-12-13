# home-manager: packages, plus Noctalia's shell config.
#
# Dotfiles otherwise stay in chezmoi. /home/martin is shared with Arch, so
# anything home-manager symlinked into the Nix store would dangle when booting
# Arch (which does not mount /nix). Noctalia is the one exception migrated
# early: its config.toml and palette template are only read on NixOS — Arch
# never runs the shell — so their store symlinks cannot break an Arch session.
# Everything else follows once Arch is retired, at which point chezmoi goes.
{
  config,
  pkgs,
  lib,
  ...
}:

{
  home.username = "martin";
  home.homeDirectory = "/home/martin";
  home.stateVersion = "26.11";

  home.packages = with pkgs; [
    # shell / CLI
    atuin
    bat
    delta
    direnv
    nix-direnv # sourced from chezmoi's .zshrc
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
    tmux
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
    age
    cilium-cli
    cmctl
    fluxcd
    helmfile
    kubernetes-helm
    kubectl
    kustomize
    k9s
    opentofu
    restic
    sops
    talosctl
    vals

    # networking / debugging
    iperf3
    inetutils
    mitmproxy
    tcpdump

    # misc tools
    sqlitebrowser
    vscode-fhs
    yt-dlp
    yubikey-manager
  ];

  # Noctalia shell config, managed here instead of chezmoi. `settings` takes the
  # TOML as a path, so it stays a plain .toml in this repo rather than being
  # rewritten as a Nix attrset; checkConfig (default true) runs
  # `noctalia config validate` inside the build, so a typo or an obsolete key
  # fails `just switch` instead of surfacing later as a runtime notification.
  #
  # systemd.enable stays false on purpose: modules/desktop.nix keeps the
  # uwsm-aware unit (Type=notify, after wayland-session-waitenv, before
  # graphical-session.target) so XDG autostart apps register with the tray.
  # The module's own unit targets wayland.systemd.target, which is
  # graphical-session.target here.
  programs.noctalia = {
    enable = true;
    systemd.enable = false;
    settings = ./noctalia/config.toml;
  };

  # Palette template used by [theme.templates.user.hyprland] in config.toml.
  # Its output (~/.config/hypr/themes/noctalia.lua) stays a real file written by
  # Noctalia, so Hyprland finds it on either OS.
  xdg.configFile."noctalia/templates/hyprland.lua".source = ./noctalia/templates/hyprland.lua;

  # Polkit authentication agent. polkitd already runs system-wide, but without a
  # session agent pkexec has nowhere to prompt: it falls back to a textual agent
  # that needs a controlling tty, which is why root commands from a
  # non-interactive shell failed with "No such device or address".
  #
  # Noctalia now provides that agent (shell.polkit_agent = true in
  # ~/.config/noctalia/config.toml) and it renders inside the shell, so it
  # inherits the wallpaper palette, blur and the noctalia-* layer rules. Exactly
  # one agent may serve a session — two of them race for the prompt and can
  # double-ask or drop it — so this standalone one stays off.
  # Rollback: set this back to true and turn shell.polkit_agent off.
  services.hyprpolkitagent.enable = false;

  # Syncthing: reuses the existing identity at ~/.local/state/syncthing
  # (the module prefers that state-dir config.xml over ~/.config/syncthing).
  # overrideDevices/overrideFolders default to TRUE and would delete devices
  # and folders not declared here — keep them false until pairing and folders
  # are declared properly.
  services.syncthing = {
    enable = true;
    overrideDevices = false;
    overrideFolders = false;
  };
}
