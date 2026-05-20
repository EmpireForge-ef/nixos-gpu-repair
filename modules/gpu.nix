{ config, lib, pkgs, ... }:

let
  # PCI slots (domain:bus:device.function) of the card under test. Each
  # listed slot is bound to vfio-pci in early initrd, before amdgpu can
  # probe it — so a broken card can't hang the kernel on driver bind, and
  # vfio-pci also lets the same card be passed through to a libvirt guest
  # for isolated driver testing.
  #
  # Find slots with:  lspci -Dnn | grep -iE 'vga|display|audio'
  # Always include the card's HDMI audio function (the .1 sibling) too,
  # otherwise snd_hda_intel may still latch on to the broken card.
  #
  # Leave empty to let amdgpu drive every GPU (normal mode, no isolation).
  isolatedSlots = [
    "0000:01:00.0"  # Radeon RX 550 — card under test
    "0000:01:00.1"  # ...its HDMI audio function
  ];

  # Panic switch: when the card under test dies so hard that even vfio
  # binding hangs the kernel, blacklist amdgpu entirely and fall back to
  # the EFI framebuffer (simpledrm). Reaches a TTY/SSH but no hardware
  # acceleration, no Sunshine encoding. Set isolatedSlots = [] when using
  # this — there is nothing for vfio to do.
  disableAmdgpu = false;

  isolate = isolatedSlots != [] && !disableAmdgpu;
in
{
  hardware.enableRedistributableFirmware = true;

  # Module load order: vfio-pci before amdgpu, so the isolated slots are
  # claimed first. softdep enforces the order even outside the initrd.
  boot.initrd.kernelModules =
       lib.optional isolate "vfio-pci"
    ++ lib.optional (!disableAmdgpu) "amdgpu";

  boot.blacklistedKernelModules = lib.optionals disableAmdgpu [ "amdgpu" ];

  boot.extraModprobeConfig = lib.optionalString isolate ''
    softdep amdgpu pre: vfio-pci
  '';

  # Pin the driver for each isolated slot before any module tries to bind.
  # Runs in initrd before systemd-udev-trigger fires modaliases, so amdgpu's
  # autoload sees driver_override already set and skips the slot.
  # (Stage 1 systemd replaced the older boot.initrd.preDeviceCommands hook.)
  boot.initrd.systemd.services.vfio-pci-override = lib.mkIf isolate {
    description = "Pin isolated GPU slots to vfio-pci before udev triggers driver autoload";
    wantedBy = [ "sysinit.target" ];
    before = [ "systemd-udev-trigger.service" ];
    unitConfig.DefaultDependencies = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for slot in ${lib.concatStringsSep " " isolatedSlots}; do
        echo vfio-pci > /sys/bus/pci/devices/$slot/driver_override 2>/dev/null || true
      done
    '';
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      # Userspace bits expected by ROCm / Vulkan / VAAPI test loads.
      # Vulkan is provided by RADV (mesa); amdvlk was removed upstream.
      rocmPackages.clr.icd
      libva
      libvdpau-va-gl
    ];
  };

  services.xserver.videoDrivers =
    if disableAmdgpu then [ "modesetting" ] else [ "amdgpu" ];

  # Expose ROCm libraries via a stable path so rocm-smi, rocminfo, and clinfo
  # find them without needing per-shell env wrangling.
  systemd.tmpfiles.rules = [
    "L+ /opt/rocm/hip - - - - ${pkgs.rocmPackages.clr}"
  ];

  # GPU clocks/voltage tuning via amdgpu sysfs typically needs amdgpu.ppfeaturemask.
  # 0xffffffff unlocks overclocking sysfs entries — useful when testing a card
  # under stress to confirm it doesn't crash at stock vs. underclocked.
  # vfio-pci needs IOMMU on; iommu=pt avoids the perf hit on non-passthrough devices.
  # (Also requires IOMMU / SVM enabled in BIOS — check there if isolation fails.)
  boot.kernelParams =
       lib.optionals (!disableAmdgpu) [ "amdgpu.ppfeaturemask=0xffffffff" ]
    ++ lib.optionals isolate [ "amd_iommu=on" "iommu=pt" ];
}
