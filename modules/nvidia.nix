# NVIDIA RTX 3080 (GA102), open kernel modules, Wayland-friendly.
# Replaces the Arch setup: nvidia-open 620 + modeset + PreserveVideoMemoryAllocations
# + suspend/resume hooks.
{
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
    modesetting.enable = true;

    # Adds nvidia.NVreg_PreserveVideoMemoryAllocations=1 and enables
    # nvidia-suspend/resume/hibernate — the thing that was missing on Arch.
    powerManagement.enable = true;

    nvidiaSettings = true;
    # branch defaults to "stable"; set hardware.nvidia.branch to pin another.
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
