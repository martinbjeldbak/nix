# Lanzaboote / Secure Boot — deferred

Status: unblocked — Arch retired December 2026. Not enabled yet. Lanzaboote is
at v1.2.0.

Lanzaboote signs NixOS kernels and initrds (as UKIs) and installs a signed
systemd-boot, giving UEFI Secure Boot for NixOS. It can also do measured boot
via `systemd-pcrlock`.

## Why it is not enabled yet

- **Keys are a post-install step.** `sbctl create-keys` writes to
  `/var/lib/sbctl`; the first install uses plain systemd-boot anyway.
- **Esp on the second disk.** The ESP is `nvme1n1p1`, alongside `/home`
  rather than on the NixOS disk. Lanzaboote does not care, but a signed UKI
  means the ESP now holds the only copy of the bootable kernel — worth having
  a live USB before flipping Secure Boot on.

Previously blocking, now resolved by Arch's retirement: the ESP was shared
with an unsigned Arch kernel, and Arch's `bootctl update` could have replaced
the signed systemd-boot. Neither applies any more.

## Enabling it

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

## References

- <https://nix-community.github.io/lanzaboote/>
- <https://github.com/nix-community/lanzaboote/releases/tag/v1.2.0>
