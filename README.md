# nixos-gpu-repair

A reproducible NixOS configuration for a GPU repair / diagnostics bench. Fully
declarative — describe the machine in Nix, rebuild, get the same system every
time. Designed to be a working starting point for anyone who wants a Linux
workstation with strong AMD GPU tooling, remote-desktop access, and a virtualisation
stack ready for GPU-passthrough experiments.

This repository is **opinionated but not personal**. The defaults reflect one
particular bench (Hyprland, neovim, kitty, AMD focus), but every choice is
called out in the docs with notes on how to swap it. New users should read
[`docs/customization.md`](docs/customization.md) before rebuilding.

---

## What this config provides

- **Wayland desktop** — Hyprland tiling WM with a status bar (waybar), launcher
  (wofi), terminal (kitty) and a one-key GPU diagnostics scratchpad
- **AMD GPU stack** — amdgpu driver, ROCm userspace, RADV (Vulkan), VAAPI,
  unlocked OC sysfs via `amdgpu.ppfeaturemask`
- **GPU diagnostics tooling** — rocm-smi, rocminfo, radeontop, amdgpu_top,
  nvtop, vulkaninfo, clinfo, vainfo, ddcutil, edid-decode, i2c-tools, flashrom
- **Remote desktop** — Sunshine host + autologin, designed to be paired with
  Moonlight clients over LAN (no GUI needed at the bench)
- **Virtualisation** — virt-manager, libvirtd, QEMU/KVM, swtpm, OVMF —
  ready for GPU passthrough configuration
- **Shell + editor opinionated defaults** — bash + starship + fzf + zoxide,
  neovim with LSP. Both are easy to swap; see customization guide.

If you only want some of these (e.g. the GPU tooling but not Hyprland), the
modules are split so you can comment out what you don't want.

---

## Documentation

Start here if you're new:

| Guide | What it covers |
|---|---|
| [`docs/installation.md`](docs/installation.md) | Installing NixOS from the minimal ISO: partitioning, network, user account, then applying this flake |
| [`docs/customization.md`](docs/customization.md) | Making the config yours: changing the username and hostname, swapping the editor or desktop, removing modules you don't need |
| [`docs/sunshine.md`](docs/sunshine.md) | Remote desktop with Sunshine + Moonlight, including the uinput gotcha and headless autologin |
| [`docs/gpu-tooling.md`](docs/gpu-tooling.md) | Reference for the AMD GPU diagnostics tools and bench scripts |
| [`docs/virtualisation.md`](docs/virtualisation.md) | virt-manager, libvirtd, GPU passthrough notes |
| [`docs/hyprland.md`](docs/hyprland.md) | Default keybindings and how to tweak the desktop |
| [`dotfiles/neovim-cheatsheet.md`](dotfiles/neovim-cheatsheet.md) | Neovim cheatsheet (only relevant if you keep the bundled nvim setup) |

---

## Prerequisites

You need a running NixOS system before you can use this repo. If you don't
have one yet, follow [`docs/installation.md`](docs/installation.md) — it
walks through installing the NixOS minimal ISO from scratch (partitioning,
mounting, generating `hardware-configuration.nix`, creating your user,
configuring `git`) and then layering this flake on top.

The short version, for people who already know NixOS:

```bash
# 1. Boot the NixOS minimal ISO, partition + mount /mnt as usual.
# 2. Generate hardware-configuration.nix:
sudo nixos-generate-config --root /mnt

# 3. Clone this repo into the target:
sudo nix-shell -p git --run 'git clone https://github.com/<you>/nixos-gpu-repair /mnt/etc/nixos-gpu-repair'

# 4. Copy the generated hardware-configuration.nix into the repo
#    (the placeholder in this repo will NOT match your hardware):
sudo cp /mnt/etc/nixos/hardware-configuration.nix /mnt/etc/nixos-gpu-repair/hardware-configuration.nix

# 5. Edit the config to use YOUR username / hostname / SSH key
#    (see docs/customization.md). At minimum, set:
#      modules/users.nix       — username and SSH key
#      configuration.nix       — networking.hostName
#      flake.nix               — nixosConfigurations.<name>
#      home/default.nix        — home.username / homeDirectory

# 6. Install:
sudo nixos-install --flake /mnt/etc/nixos-gpu-repair#<your-hostname>

# 7. Reboot, log in, set a real password.
```

---

## Layout

```
nixos-gpu-repair/
├── flake.nix                  # Inputs (nixpkgs unstable + home-manager)
├── configuration.nix          # System config — boot, network, virt, sshd
├── hardware-configuration.nix # Placeholder — replace with your own
├── modules/
│   ├── users.nix              # User account, groups, SSH key
│   ├── gpu.nix                # amdgpu driver, ROCm, ppfeaturemask
│   ├── packages.nix           # System packages
│   └── sunshine.nix           # Sunshine remote-desktop host
├── desktop/
│   └── hyprland.nix           # System-level Hyprland + greetd login mgr
├── home/
│   ├── default.nix            # home-manager entry point
│   ├── shell.nix              # bash + starship + fzf + zoxide
│   ├── neovim.nix             # nvim + LSP (optional — swap for vscode etc.)
│   ├── hyprland.nix           # Hyprland user config (keybinds, autostart)
│   ├── waybar.nix             # Status bar
│   └── kitty.nix              # Terminal
├── scripts/
│   ├── gpu-info               # One-shot AMD GPU triage dump
│   └── gpu-stress             # GL stress + clocks/temps logger
├── dotfiles/
│   └── neovim-cheatsheet.md   # Symlinked to ~/.config/nvim/CHEATSHEET.md
└── docs/                      # Full documentation (see table above)
```

---

## Rebuilding after edits

Once installed, edits to any `.nix` file in this repo apply with:

```bash
sudo nixos-rebuild switch --flake .#<your-hostname>
```

Other useful variants:

```bash
sudo nixos-rebuild dry-build --flake .#<your-hostname>   # validate only
sudo nixos-rebuild build     --flake .#<your-hostname>   # build, don't switch
sudo nixos-rebuild switch    --rollback                  # back to prev gen
```

NixOS keeps every generation in the systemd-boot menu, so a bad rebuild is
always one reboot away from being fixed. `boot.loader.systemd-boot.configurationLimit`
is set to 5 in this config; bump it if you want more history.

---

## License

MIT — see [`LICENSE`](LICENSE).
