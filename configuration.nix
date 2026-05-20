{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./modules/users.nix
    ./modules/packages.nix
    ./modules/gpu.nix
    ./modules/sunshine.nix
    ./desktop/hyprland.nix
  ];

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  # Keep only the last 3 generations on the EFI partition. systemd-boot copies
  # the kernel + initrd of each kept generation into /boot, which is small —
  # higher values fill it up fast.
  boot.loader.systemd-boot.configurationLimit = 3;
  boot.loader.efi.canTouchEfiVariables = true;

  # The repair bench may host either AMD or Intel CPUs; load both KVM modules
  # opportunistically. Remove whichever doesn't apply.
  boot.kernelModules = [ "kvm-amd" "kvm-intel" ];

  # Virtualisation — used to pass a GPU under test through to a guest VM
  # for isolated driver testing without rebooting the bench.
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
    };
  };
  programs.virt-manager.enable = true;

  networking.hostName = "gpu-repair";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Amsterdam";

  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
  };

  # Audio via PipeWire
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
  };

  security.sudo.wheelNeedsPassword = true;

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  # SSH for remote bench access
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # udev rules for accessing GPU-related USB programmers (CH341a, etc.)
  # used for BIOS reflashing — without these, the device only works as root.
  services.udev.extraRules = ''
    # CH341a SPI/I2C programmer
    SUBSYSTEM=="usb", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="5512", MODE="0666", GROUP="plugdev"
    # FTDI-based programmers
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0403", MODE="0666", GROUP="plugdev"
  '';

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 22 ];
  };

  system.stateVersion = "25.11";
}
