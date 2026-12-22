# NVIDIA RTX 3080 (GA102), open kernel modules, Wayland-friendly: modeset,
# PreserveVideoMemoryAllocations and the suspend/resume hooks.
{
  config,
  ...
}:

{
  # Keep this even though Xorg is disabled: it is the supported switch that
  # enables the hardware.nvidia module (hardware.nvidia.enabled is read-only and
  # defaults to `elem "nvidia" services.xserver.videoDrivers`). With
  # services.xserver.enable = false no Xorg server is pulled in or started.
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    # nvidia-vaapi-driver is added by hardware.nvidia.videoAcceleration (default
    # true); LIBVA_DRIVER_NAME below points libva at it.
  };
  environment.sessionVariables.LIBVA_DRIVER_NAME = "nvidia";

  hardware.nvidia = {
    open = true;

    # Adds nvidia.NVreg_PreserveVideoMemoryAllocations=1 and enables
    # nvidia-suspend/resume/hibernate, so the session survives VRAM loss.
    powerManagement.enable = true;

    # branch defaults to "stable"; set hardware.nvidia.branch to pin another.

    # 620.85.02 open-module DMA-mapping bug. When a mapping insert fails - which
    # does happen under VRAM pressure, e.g. a 3840x2160 Moonshine stream plus a
    # heavy Proton game - the error path in intermapRegisterDmaMapping()
    # unconditionally unlinks the VirtualMemory from Device::DevMemoryTable even
    # though it still has live mappings. The tree is then corrupt, a later unmap
    # spins while holding the RM rw-semaphore as writer, and every other GPU
    # client (nvml, nvidia-modeset, the compositor) blocks behind it. The desktop
    # freezes and only a hard reset recovers; the log shows
    # "intermapRegisterDmaMapping: Failed to insert new mapping node" followed by
    # gpu_vaspace.c:4155/1846 assertions and a hung-task report with the game
    # process holding the lock.
    #
    # Upstream NVIDIA/open-gpu-kernel-modules#1542 (still open). This makes the
    # cleanup only run when this call actually inserted the node, so a mapping
    # failure stays a recoverable error instead of a deadlock.
    #
    # The patch goes on the `open` kernel-module derivation specifically: with
    # open = true the modules are built from the open-gpu-kernel-modules tarball,
    # not from this package's `modsrc`. `nvidiaPackages.<branch>.override` cannot
    # take it (that override targets the userspace package arguments, not
    # `mkDriver`'s), but the `open` derivation is the kernel-modules.nix call and
    # accepts `patches` directly.
    package = (
      let
        base = config.boot.kernelPackages.nvidiaPackages.${config.hardware.nvidia.branch};
      in
      base
      // {
        open = base.open.override {
          patches = [ ./patches/nvidia-620-dma-mapping-unlink.patch ];
        };
      }
    );
  };

  # The Linux driver ships with Resizable BAR disabled (EnableResizableBar: 0),
  # which keeps BAR1 at 256 MiB on Ampere. Needs "Above 4G Decoding" and
  # "Re-Size BAR Support" enabled in the X570 BIOS (CSM off) to take effect.
  boot.extraModprobeConfig = ''
    options nvidia NVreg_EnableResizableBar=1
  '';

  # CDI spec generation for podman (immich-ml CUDA container).
  hardware.nvidia-container-toolkit.enable = true;
}
