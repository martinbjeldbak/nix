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
    nix-direnv # chezmoi's zshrc must source share/nix-direnv/direnvrc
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
    zoxide

    # languages / runtimes
    devenv
    go
    nodejs
    pnpm
    python3
    rustup
    uv

    # lint / format
    markdownlint-cli2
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

  # Syncthing: enable once the existing ~/.config/syncthing identity is
  # confirmed to be reused (the module defaults to the same paths). Left off
  # for the first boot so it cannot rewrite config.xml unexpectedly.
  # services.syncthing.enable = true;
}
