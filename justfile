# corellia NixOS — task runner
#
#   just            list recipes
#   just switch     build + activate
#   just check      what CI runs
host   := "corellia"
flake  := ".#" + host
# Plain `nix eval` needs the full attribute path; nixos-rebuild resolves `.#<host>`.
system := ".#nixosConfigurations." + host

default:
    @just --list

# Build and activate the system (sudo prompts for a password)
switch:
    sudo nixos-rebuild switch --flake {{flake}}

# Build the system without activating it
build:
    nixos-rebuild build --flake {{flake}}

# Everything CI runs: formatting, flake outputs, full closure evaluation
check: fmt-check
    nix flake check
    nix eval --raw {{system}}.config.system.build.toplevel.drvPath > /dev/null

# Force the full system closure to evaluate (catches bad package/option names)
eval:
    nix eval --raw {{system}}.config.system.build.toplevel.drvPath

# Bootable QEMU VM of this exact configuration
vm:
    nixos-rebuild build-vm --flake {{flake}}
    @echo "run: ./result/bin/run-{{host}}-vm"

# Format all tracked Nix files
fmt:
    nix fmt $(git ls-files '*.nix')

# Formatting check only (same command as CI)
fmt-check:
    nix fmt -- --check $(git ls-files '*.nix')

# Install prek's pre-commit hook (once per clone)
hooks:
    prek install

# Delete store paths older than 14 days
gc:
    sudo nix-collect-garbage --delete-older-than 14d

# Bump the flake inputs Renovate cannot: tag and commit pins (see scripts/bump-pins.sh)
bump-pins:
    ./scripts/bump-pins.sh

# Show the current generation and store size
status:
    @nixos-version
    @echo "generation: $(readlink /run/current-system | sed 's|.*-||')"
    @du -sh /nix/store 2>/dev/null | cut -f1 | xargs -I{} echo "store: {}"
