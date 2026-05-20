{ config, pkgs, ... }:

{
  # Sunshine: low-latency game-streaming server. Pair with Moonlight on the
  # client to remote into the Hyprland session over LAN. Uses KMS capture
  # (works with any wlroots compositor) and the GPU's hardware encoder.
  services.sunshine = {
    enable = true;
    autoStart = true;       # launch with the user's graphical session
    capSysAdmin = true;     # required for KMS capture on Wayland
    openFirewall = true;    # opens the Sunshine TCP/UDP port range
  };

  # uinput for keyboard/mouse injection from the Moonlight client.
  # The NixOS sunshine module already loads the uinput kmod, but the sunshine
  # package ships no udev rule for /dev/uinput, so the user-level sunshine
  # service can't open it. uaccess hands the device to the active local seat;
  # input group + 0660 is a fallback if the ACL doesn't land.
  services.udev.extraRules = ''
    KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess", GROUP="input", MODE="0660"
  '';
}
