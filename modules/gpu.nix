{ config, pkgs, ... }:

{
  hardware.enableRedistributableFirmware = true;
  # Load amdgpu early so the splash screen comes up on the card under test.
  boot.initrd.kernelModules = [ "amdgpu" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      # Userspace bits expected by ROCm / Vulkan / VAAPI test loads.
      # Vulkan is provided by RADV (mesa); amdvlk was removed upstream.
      rocmPackages.clr.icd
      libva
      vaapiVdpau
      libvdpau-va-gl
    ];
  };

  services.xserver.videoDrivers = [ "amdgpu" ];

  # Expose ROCm libraries via a stable path so rocm-smi, rocminfo, and clinfo
  # find them without needing per-shell env wrangling.
  systemd.tmpfiles.rules = [
    "L+ /opt/rocm/hip - - - - ${pkgs.rocmPackages.clr}"
  ];

  # GPU clocks/voltage tuning via amdgpu sysfs typically needs amdgpu.ppfeaturemask.
  # 0xffffffff unlocks overclocking sysfs entries — useful when testing a card
  # under stress to confirm it doesn't crash at stock vs. underclocked.
  boot.kernelParams = [
    "amdgpu.ppfeaturemask=0xffffffff"
  ];
}
