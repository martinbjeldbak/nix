# home-manager: PACKAGES ONLY.
#
# Deliberately does not manage dotfiles. /home/martin is shared with Arch,
# so anything home-manager symlinked into the Nix store would dangle when you
# boot Arch (which does not mount /nix). chezmoi stays authoritative for
# shell/compositor config until Arch is retired.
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

  # Polkit authentication agent. polkitd already runs system-wide, but without a
  # session agent pkexec has nowhere to prompt: it falls back to a textual agent
  # that needs a controlling tty, which is why root commands from a
  # non-interactive shell failed with "No such device or address". This is a
  # systemd user service bound to wayland.systemd.target, so it starts with the
  # Hyprland session. It manages no dotfiles, so the packages-only rule above
  # still holds.
  services.hyprpolkitagent.enable = true;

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
