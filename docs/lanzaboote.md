# Lanzaboote / Secure Boot — deferred

Status: evaluated 2026-12-12, not enabled. Lanzaboote is at v1.2.0.

Lanzaboote signs NixOS kernels and initrds (as UKIs) and installs a signed
systemd-boot, giving UEFI Secure Boot for NixOS. It can also do measured boot
via `systemd-pcrlock`.

## Why it is not enabled yet

- **Shared ESP with Arch.** Secure Boot would refuse Arch's unsigned kernel
  and initrd. Arch would need `sbctl sign` plus a pacman hook for every kernel
  update.
- **Bootloader ownership.** Lanzaboote owns the signed systemd-boot on the
  ESP; Arch's `bootctl update` can replace it with an unsigned copy and break
  the chain of trust.
- **Keys are a post-install step.** `sbctl create-keys` writes to
  `/var/lib/sbctl`; the first install uses plain systemd-boot anyway.

## When Arch is retired

1. Add the input:

   ```nix
   lanzaboote = {
     url = "github:nix-community/lanzaboote/v1.2.0";
     inputs.nixpkgs.follows = "nixpkgs";
   };
   ```

2. Import `lanzaboote.nixosModules.lanzaboote` and set:

   ```nix
   boot.loader.systemd-boot.enable = lib.mkForce false;
   boot.lanzaboote = {
     enable = true;
     pkiBundle = "/var/lib/sbctl";
   };
   environment.systemPackages = [ pkgs.sbctl ];
   ```

3. `sudo sbctl create-keys`
4. Enter Setup Mode in the Gigabyte firmware (erase the Platform Key), then
   `sudo sbctl enroll-keys --microsoft` (Microsoft keys keep GPU Option ROMs
   bootable).
5. `sudo nixos-rebuild switch`, `sudo sbctl verify`, reboot, enable Secure
   Boot in the firmware.
6. `bootctl status` should report `Secure Boot: enabled (user)`.

If Arch must stay bootable under Secure Boot, sign its kernel and initrd too
(`sbctl sign -s /boot/vmlinuz-linux`, etc.) and add a pacman hook. Do not let
Arch run `bootctl update` unmodified.

## References

- <https://nix-community.github.io/lanzaboote/>
- <https://github.com/nix-community/lanzaboote/releases/tag/v1.2.0>
