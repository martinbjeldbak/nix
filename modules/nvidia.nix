# NVIDIA RTX 3080 (GA102), open kernel modules, Wayland-friendly.
# Replaces the Arch setup: nvidia-open 620 + modeset + PreserveVideoMemoryAllocations
# + suspend/resume hooks.
{
  config,
  pkgs,
  lib,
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
    # Hardware video decode in Firefox/Chromium (replaces Arch's libva-nvidia-driver).
    extraPackages = [ pkgs.nvidia-vaapi-driver ];
  };
  environment.sessionVariables.LIBVA_DRIVER_NAME = "nvidia";

  hardware.nvidia = {
    open = true;
    modesetting.enable = true;

    # Adds nvidia.NVreg_PreserveVideoMemoryAllocations=1 and enables
    # nvidia-suspend/resume/hibernate — the thing that was missing on Arch.
    powerManagement.enable = true;

    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  boot.kernelParams = [ "nvidia_drm.fbdev=1" ];

  # CDI spec generation for podman (immich-ml CUDA container).
  hardware.nvidia-container-toolkit.enable = true;
}
