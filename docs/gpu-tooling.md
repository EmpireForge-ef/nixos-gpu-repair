# GPU diagnostics tooling

This config is built for **AMD** GPU work. The same tooling layout works for
Intel and partially for NVIDIA, but the driver stack in [`modules/gpu.nix`](../modules/gpu.nix)
is AMD-specific — see the "Adapting for other vendors" section at the end.

---

## Driver stack

[`modules/gpu.nix`](../modules/gpu.nix) sets up:

- `amdgpu` kernel module in initrd (so the splash comes up on the card under test)
- `hardware.graphics` with ROCm OpenCL ICD and VAAPI
- Mesa RADV for Vulkan (amdvlk was removed from nixpkgs)
- `amdgpu.ppfeaturemask=0xffffffff` — unlocks overclock/underclock sysfs
  entries (`/sys/class/drm/card*/device/pp_*`)
- Stable `/opt/rocm/hip` symlink so ROCm tools find their libraries

---

## Tooling reference

System packages (from [`modules/packages.nix`](../modules/packages.nix)):

| Tool | Purpose |
|---|---|
| `lspci` | First thing — identify the card by PCI ID |
| `lsusb` | USB-attached programmers / dock probes |
| `dmidecode` | Board info (chipset, BIOS rev) |
| `lm_sensors` | Board-level temps (`sensors`) |
| `nvtop` | Top-like live GPU load monitor (works for AMD/Intel/NVIDIA) |
| `radeontop` | Lightweight AMD load monitor |
| `amdgpu_top` | Detailed amdgpu metrics TUI |
| `rocm-smi` | AMD clocks/temps/fans/power/VBIOS info |
| `rocminfo` | ROCm device enumeration |
| `mesa-demos` | `glxinfo` / `glxgears` / `eglinfo` |
| `vulkan-tools` | `vulkaninfo`, `vkcube` |
| `clinfo` | OpenCL device probe |
| `libva-utils` | `vainfo` — VAAPI capability check |
| `libvdpau` | `vdpauinfo` |
| `ddcutil` | DDC/CI: read EDID, switch inputs |
| `edid-decode` | Decode raw EDID dumps |
| `read-edid` | `get-edid` / `parse-edid` |
| `i2c-tools` | `i2cdetect` / `i2cdump` — VBIOS chip probing over I2C |
| `flashrom` | SPI BIOS read/write (e.g. via CH341a programmer) |
| `glmark2` | Quick GL benchmark |
| `stress-ng` | CPU/memory stress |
| `smartmontools` | SSD/HDD health (bench storage) |

---

## Bench scripts

Two small wrappers in [`scripts/`](../scripts/) are symlinked to
`~/.local/bin/` via home-manager:

### `gpu-info`

One-shot triage dump. Runs in order:

- `lspci -vnnk` on VGA/3D/Display class devices
- `cat /sys/class/drm/card*/device/{vendor,device,subsystem_*,driver}` summary
- `rocm-smi` if a ROCm-capable card is present
- `vulkaninfo --summary`
- `dmesg | grep -i -E '(amdgpu|drm|gpu)'` (last 50 lines)

Useful when a card just got plugged in and you want one screen of "what is this and is it alive".

### `gpu-stress`

Runs `glmark2` as a GL workload while logging `rocm-smi` every 2 seconds to
`/tmp/gpu-stress-<timestamp>.log`. Override duration:

```bash
DURATION=120 gpu-stress   # run for 120s instead of the default
```

Read the log afterwards to spot clock drops, thermal throttling, or sudden
power spikes that indicate an unstable card.

---

## Shell aliases

From [`home/shell.nix`](../home/shell.nix):

| Alias | Command |
|---|---|
| `gpus` | `rocm-smi` |
| `gputemp` | `rocm-smi --showtemp --showfan --showpower` |
| `gpuclk` | `rocm-smi --showclocks` |
| `gpumem` | `rocm-smi --showmeminfo vram` |
| `gpuvbios` | `rocm-smi --showvbios` |
| `gpupci` | `lspci -nnk \| grep -EA3 'VGA\|3D\|Display'` |

These are AMD-centric. Edit `home/shell.nix` and add your own for Intel
(`intel_gpu_top`) or NVIDIA (`nvidia-smi`).

---

## Typical bench workflows

### "Is this card alive?"

```bash
gpupci                  # PCI ID, driver bound?
gpus                    # rocm-smi — temp, fan, power
glxinfo | head -20      # rendering working?
vulkaninfo --summary
```

### "Is the card stable under load?"

```bash
gpu-stress              # glmark2 + rocm-smi logger
# Then watch /tmp/gpu-stress-*.log for clock drops or thermal throttling.
```

### "What VBIOS is on this card?"

```bash
rocm-smi --showvbios
# To dump the actual ROM with a CH341a + flashrom, see
# https://www.flashrom.org/Hardware/CH341A
```

### "Can the card decode H.264 / HEVC / AV1?"

```bash
vainfo
```

---

## Adapting for other vendors

### Intel

Mostly works out of the box — Intel uses the upstream `i915` driver and
RADV's equivalent is `anv` (also part of mesa). Drop `amdgpu.ppfeaturemask`
from `boot.kernelParams` and replace AMD-specific tools (rocm-smi,
radeontop, amdgpu_top) with `intel-gpu-tools` (provides `intel_gpu_top`).

### NVIDIA

Don't just delete `modules/gpu.nix` — you need the proprietary or open-source
NVIDIA stack instead:

```nix
services.xserver.videoDrivers = [ "nvidia" ];
hardware.nvidia = {
  modesetting.enable = true;
  open = true;                          # use the open kernel modules (560+ drivers)
  nvidiaSettings = true;
  package = config.boot.kernelPackages.nvidiaPackages.stable;
};
```

Replace ROCm-specific bits with `cudaPackages.cudatoolkit` if you need CUDA.
`nvtop` works fine; `nvidia-smi` replaces `rocm-smi`.

The bench scripts in `scripts/` are AMD-only as written — adapt to
`nvidia-smi` output if you switch.
