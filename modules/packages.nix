{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # ----- Core utilities -----
    # neovim itself is managed by home-manager (home/neovim.nix)
    git
    tmux
    wget
    curl
    htop
    btop
    jq
    tree
    file
    pciutils      # lspci — first thing you run on an unknown card
    usbutils      # lsusb
    dmidecode
    smartmontools
    lm_sensors    # `sensors` for board-level temps
    acpi
    
    brave
    claude-code
    # ----- Search and navigation -----
    fzf
    ripgrep
    fd
    zoxide

    # ----- Wayland clipboard / screenshots -----
    wl-clipboard
    cliphist
    slurp
    grim

    # ----- Shell -----
    starship
    bash-completion
    direnv

    # ----- Archives -----
    zip
    unzip

    # ----- General GPU inspection -----
    nvtopPackages.amd    # like top, but for GPUs
    mesa-demos           # glxinfo / glxgears / eglinfo
    vulkan-tools         # vulkaninfo, vkcube
    clinfo               # OpenCL device probe
    libva-utils          # vainfo — VAAPI capability check
    libvdpau             # vdpauinfo

    # ----- AMD-specific GPU tooling -----
    rocmPackages.rocm-smi      # clocks, temps, fans, PCIe link state
    rocmPackages.rocminfo      # ROCm device enumeration
    radeontop                  # live GPU load monitor
    amdgpu_top                 # detailed amdgpu metrics TUI
    ddcutil                    # DDC/CI: read EDID, switch inputs, etc.
    edid-decode                # decode raw EDIDs read from sysfs/i2c
    read-edid                  # get-edid / parse-edid
    i2c-tools                  # i2cdetect / i2cdump — GPU BIOS chip probing

    # ----- VBIOS / firmware tooling -----
    # flashrom can read/write SPI BIOS chips via CH341a or amdvbflash.
    flashrom

    # ----- Stress / benchmark -----
    glmark2              # quick GL benchmark
    stress-ng            # CPU/memory stress

    # ----- System monitoring -----
    bmon
    iotop
    powertop

    # ----- Language servers for neovim LSP -----
    nil                  # Nix
    pyright              # Python
    clang-tools          # C/C++ (clangd)
    nodejs
  ];
}
