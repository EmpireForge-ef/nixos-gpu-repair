{ config, pkgs, ... }:

{
  users.groups.plugdev = { };

  users.users.empireforge = {
    isNormalUser = true;
    # First-boot bootstrap only. Log in with this, run `passwd` to set a
    # real password, then comment this out again and rebuild. Do NOT push
    # a real password to this public repo.
    initialPassword = "changeme";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEDFzKu9vej42BnxKFXsiYLhW/O5SVFQfGG2GtgkVcSn linus.stiehm20@gmail.com"
    ];
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"        # /dev/dri/* access for GPU testing
      "render"       # GPU compute access
      "i2c"          # ddc/ci, GPU I2C bus access
      "dialout"      # USB serial programmers
      "plugdev"      # CH341a / FTDI udev rules above
      "input"        # /dev/uinput fallback for Sunshine if uaccess ACL fails
      "libvirtd"     # virt-manager without sudo
      "kvm"          # /dev/kvm access
    ];
  };

  # Allow /dev/i2c-* access for ddcutil/amdgpu diagnostic tooling
  hardware.i2c.enable = true;
}
