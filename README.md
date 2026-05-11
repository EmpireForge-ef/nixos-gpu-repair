# nixos-gpu-repair

NixOS configuration for the GPU repair bench. Fully declarative, single-monitor,
Hyprland + bash + neovim, with AMD GPU inspection tooling and a libvirt/QEMU
stack for isolated driver testing.

## What you get

- **Hyprland** (Wayland tiling WM) — single-monitor auto-detect, no 4×DP setup
- **bash** with starship prompt, fzf history, zoxide, GPU-aware aliases
- **neovim** with gruvbox, treesitter, telescope, LSP (nix/python/clangd),
  gitsigns, fugitive, which-key, autopairs, kitty-scrollback
- **AMD GPU stack** — amdgpu kernel driver, ROCm userspace, AMDVLK, VAAPI,
  `ppfeaturemask=0xffffffff` to unlock OC sysfs entries
- **GPU diagnostics tooling** — rocm-smi, rocminfo, radeontop, amdgpu_top,
  nvtop, vulkaninfo, clinfo, vainfo, ddcutil, edid-decode, i2c-tools, flashrom
- **virt-manager / libvirtd / QEMU+KVM** — GUI VM management with OVMF (UEFI)
  and swtpm, ready for GPU passthrough testing
- **Bench scripts** — `gpu-info` (one-shot triage) and `gpu-stress`
  (glmark2 + rocm-smi logger)

## Layout

```
nixos-gpu-repair/
├── flake.nix                  # Inputs (nixpkgs unstable + home-manager)
├── configuration.nix          # System config — boot, network, virt, sshd
├── hardware-configuration.nix # Placeholder — regenerate on the target host
├── modules/
│   ├── users.nix              # User + groups (video, render, i2c, libvirtd, …)
│   ├── gpu.nix                # amdgpu driver, ROCm userspace, ppfeaturemask
│   └── packages.nix           # System packages + GPU inspection tooling
├── desktop/
│   └── hyprland.nix           # System-level Hyprland enable + greetd
├── home/
│   ├── default.nix            # Home-manager entry point
│   ├── shell.nix              # bash + starship + fzf + zoxide + GPU aliases
│   ├── neovim.nix             # nvim + plugins + LSP
│   ├── hyprland.nix           # User keybindings; monitor=auto
│   ├── waybar.nix             # Status bar (with GPU temp readout)
│   └── kitty.nix              # Terminal
├── scripts/
│   ├── gpu-info               # One-shot AMD GPU triage dump
│   └── gpu-stress             # Quick GL stress + clocks/temps log
└── dotfiles/
    └── neovim-cheatsheet.md   # Symlinked to ~/.config/nvim/CHEATSHEET.md
```

## First-time install on the bench machine

1. Boot the NixOS installer, partition the disk however you want.
2. Mount the target to `/mnt`, then run:
   ```bash
   sudo nixos-generate-config --root /mnt
   ```
3. Copy this repo onto the target, e.g. to `/mnt/etc/nixos-gpu-repair`.
4. **Replace** `hardware-configuration.nix` in this repo with the one
   `nixos-generate-config` produced at `/mnt/etc/nixos/hardware-configuration.nix`.
5. Install:
   ```bash
   sudo nixos-install --flake /mnt/etc/nixos-gpu-repair#gpu-repair
   ```
6. Set the user password after first boot:
   ```bash
   sudo passwd empireforge
   ```

## Rebuilding after edits

```bash
sudo nixos-rebuild switch --flake .#gpu-repair
```

Dry-run / build-only / rollback:
```bash
sudo nixos-rebuild dry-build --flake .#gpu-repair
sudo nixos-rebuild build     --flake .#gpu-repair
sudo nixos-rebuild switch    --rollback
```

## GPU tooling reference

System packages (`modules/packages.nix`):

| Tool             | Purpose                                          |
|------------------|--------------------------------------------------|
| `lspci`          | First thing — identify the card by PCI ID        |
| `lsusb`          | USB-attached programmers / dock probes           |
| `dmidecode`      | Board info (chipset, BIOS rev)                   |
| `lm_sensors`     | Board-level temps (`sensors`)                    |
| `nvtop`          | Top-like live GPU load monitor                   |
| `radeontop`      | Lightweight AMD load monitor                     |
| `amdgpu_top`     | Detailed amdgpu metrics TUI                     |
| `rocm-smi`       | AMD clocks/temps/fans/power/VBIOS               |
| `rocminfo`       | ROCm device enumeration                          |
| `mesa-demos`     | `glxinfo` / `glxgears` / `eglinfo`              |
| `vulkaninfo`     | Vulkan device probe                              |
| `clinfo`         | OpenCL device probe                              |
| `vainfo`         | VAAPI capability check                           |
| `vdpauinfo`      | VDPAU capability check                           |
| `ddcutil`        | DDC/CI: read EDID, switch inputs                 |
| `edid-decode`    | Decode raw EDID dumps                            |
| `read-edid`      | get-edid / parse-edid                            |
| `i2c-tools`      | `i2cdetect`, `i2cdump` — VBIOS chip probing      |
| `flashrom`       | SPI BIOS read/write (CH341a etc.)                |
| `glmark2`        | Quick GL benchmark                               |
| `stress-ng`      | CPU/memory stress                                |
| `smartmontools`  | SSD/HDD health (bench storage)                   |

Driver side (`modules/gpu.nix`):
- `amdgpu` loaded in initrd
- `hardware.graphics` with ROCm ICD and VAAPI (Vulkan via mesa RADV)
- `amdgpu.ppfeaturemask=0xffffffff` unlocks overclock sysfs entries —
  useful for testing whether a card is stable at stock vs. underclocked

Bench scripts (`scripts/`):
- `gpu-info` — single-command triage (lspci, sysfs, rocm-smi, vulkaninfo, dmesg)
- `gpu-stress` — runs `glmark2` while logging `rocm-smi` every 2s to
  `/tmp/gpu-stress-*.log`. Override duration with `DURATION=120 gpu-stress`.

## Virtualisation (virt-manager)

`virtualisation.libvirtd` is enabled in `configuration.nix` with:
- `qemu_kvm` as the QEMU package
- `swtpm` for emulated TPM (Windows 11 guests)
- OVMF (UEFI firmware) — bundled with QEMU on current nixpkgs, no extra wiring

The user is in the `libvirtd` and `kvm` groups, so:
```bash
virt-manager        # launch GUI
virsh list --all    # CLI fallback
```

works without sudo after first login.

### Remote management from another machine

`libvirtd` exposes its socket over SSH out of the box — no extra ports, no
TLS to configure, no daemons to expose to the network. From a client
machine that has `virt-manager` installed (or just `virsh`), connect with:

```bash
# GUI
virt-manager -c 'qemu+ssh://<user>@<bench-host>/system'

# CLI
virsh -c 'qemu+ssh://<user>@<bench-host>/system' list --all
```

Requirements on the bench (all already in this config):
- `services.openssh.enable = true` and port 22 in the firewall
- `virtualisation.libvirtd.enable = true`
- the client user is in the `libvirtd` group

Requirements on the client:
- `virt-manager` (or just `libvirt-clients` for CLI)
- SSH key access to the bench user (recommended over passwords)
- `netcat` on the bench (already pulled in by the standard NixOS profile)

For console / framebuffer of guest VMs, virt-manager will tunnel SPICE/VNC
over the same SSH connection — nothing else to open up.

**GPU passthrough (VFIO) note:** to actually pass a GPU through to a guest
you'll typically need to add the card's PCI IDs to a `vfio-pci.ids` kernel
parameter, isolate it from `amdgpu` at boot, and configure an IOMMU group.
That's not pre-configured here because it depends on which card you want
to pass through — add the kernel params in `modules/gpu.nix` when you know
the IDs.

## Hyprland keybindings

| Key                       | Action                            |
|---------------------------|-----------------------------------|
| `SUPER + Return`          | Open terminal (kitty)             |
| `SUPER + R`               | App launcher (wofi)               |
| `SUPER + Q`               | Close window                      |
| `SUPER + F`               | Toggle floating                   |
| `SUPER + F11`             | Fullscreen                        |
| `SUPER + H/J/K/L`         | Move focus (vim-style)            |
| `SUPER + arrows`          | Move focus (arrow keys)           |
| `SUPER + SHIFT + H/J/K/L` | Move window                       |
| `SUPER + 1-9/0`           | Switch workspace                  |
| `SUPER + SHIFT + 1-9/0`   | Move window to workspace          |
| `SUPER + Tab`             | Next workspace                    |
| `SUPER + SHIFT + Tab`     | Previous workspace                |
| `SUPER + V`               | Clipboard history (cliphist)      |
| `SUPER + X`               | Lock screen (swaylock)            |
| `SUPER + G`               | Toggle GPU dashboard workspace    |
| `SUPER + SHIFT + G`       | Run `gpu-info` in a kitty window  |
| `SHIFT + Print`           | Region screenshot → clipboard     |
| `SUPER + Print`           | Full screenshot → `~/Pictures`    |
| `SUPER + M`               | Exit Hyprland                     |

The GPU dashboard workspace (`SUPER+G`) auto-starts at login with `btop`,
`nvtop`, `amdgpu_top`, and `watch -n1 sensors` so they're a single keypress away.

## Bash aliases

| Alias       | Command                                       |
|-------------|-----------------------------------------------|
| `gpus`      | `rocm-smi`                                    |
| `gputemp`   | `rocm-smi --showtemp --showfan --showpower`   |
| `gpuclk`    | `rocm-smi --showclocks`                       |
| `gpumem`    | `rocm-smi --showmeminfo vram`                 |
| `gpuvbios`  | `rocm-smi --showvbios`                        |
| `gpupci`    | `lspci -nnk \| grep -EA3 'VGA\|3D\|Display'`  |

Plus `ll`, `..`, fzf-on-Ctrl-R, fzf-on-Ctrl-T, fd-on-Alt-C.

## Neovim

Full cheatsheet lives at `~/.config/nvim/CHEATSHEET.md` (also at
`dotfiles/neovim-cheatsheet.md` in this repo). Leader is `<Space>`. Hit
`<Space>` and wait for which-key.

Highlights: `<leader>ff` find files, `<leader>fg` live grep, `<leader>e`
file tree, `gd`/`K` LSP go-to-def / hover, `<leader>gg` git status,
`]h`/`[h` next/prev git hunk.

## Notes / gotchas

- Flake tracks `nixos-unstable` so ROCm + amdgpu firmware stay current.
- `hardware-configuration.nix` in this repo is a placeholder — **replace it
  before installing**, otherwise the system won't boot.
- The waybar `temperature` module hard-codes `/sys/class/hwmon/hwmon1/temp1_input`.
  Check `ls /sys/class/hwmon/*/name` after first boot and adjust if the amdgpu
  hwmon ended up under a different index.
- udev rules in `configuration.nix` open CH341a and FTDI USB programmers to
  the `plugdev` group so `flashrom` works without sudo.
- For GPU passthrough, add `intel_iommu=on` or `amd_iommu=on` plus
  `vfio-pci.ids=<vendor>:<device>` to `boot.kernelParams` in `modules/gpu.nix`.
