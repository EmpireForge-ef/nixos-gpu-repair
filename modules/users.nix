{ config, pkgs, ... }:

{
  users.groups.plugdev = { };

  users.users.empireforge = {
    isNormalUser = true;
    # First-boot bootstrap only. Log in with this, run `passwd` to set a
    # real password, then comment this out again and rebuild. Do NOT push
    # a real password to this public repo.
    initialPassword = "changeme";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"        # /dev/dri/* access for GPU testing
      "render"       # GPU compute access
      "i2c"          # ddc/ci, GPU I2C bus access
      "dialout"      # USB serial programmers
      "plugdev"      # CH341a / FTDI udev rules above
      "libvirtd"     # virt-manager without sudo
      "kvm"          # /dev/kvm access
    ];
  };

  # Allow /dev/i2c-* access for ddcutil/amdgpu diagnostic tooling
  hardware.i2c.enable = true;
}
