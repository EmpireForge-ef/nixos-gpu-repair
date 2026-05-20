# Installing NixOS and applying this config

This is a from-scratch walkthrough for someone who has never installed NixOS
before. It takes you from a blank machine to a working desktop running this
flake. If you already know NixOS, skim the "short version" in the top-level
[`README.md`](../README.md) instead.

If anything in this guide diverges from the official [NixOS manual](https://nixos.org/manual/nixos/stable/),
trust the manual — NixOS install conventions occasionally change.

---

## 1. Make a bootable installer

Download the **NixOS minimal ISO** (graphical ISO works too, but minimal is
smaller and is all we need):

- <https://nixos.org/download/>

Flash it to a USB stick. On Linux/macOS:

```bash
# Find your stick's device path first with `lsblk` (Linux) or `diskutil list` (macOS).
# THIS WIPES THE TARGET DEVICE — double-check before pressing enter.
sudo dd if=nixos-minimal-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

On Windows, use [Rufus](https://rufus.ie/) in "DD mode".

---

## 2. Boot into the installer

Plug the USB in, change boot order in your BIOS/UEFI to boot from it. On the
NixOS minimal ISO you'll land at a root shell as the `nixos` user with sudo.

**UEFI vs Legacy BIOS:** modern hardware uses UEFI. This guide assumes UEFI.
If you're on legacy BIOS, the partition layout differs slightly (no ESP, GRUB
instead of systemd-boot) — the NixOS manual covers both.

---

## 3. Connect to the network

Wired Ethernet usually just works. For Wi-Fi, the minimal installer has
`wpa_supplicant`. Easier: use NetworkManager:

```bash
sudo systemctl start NetworkManager
nmtui      # text UI — pick your SSID and enter the password
```

Verify with `ping -c1 nixos.org`.

---

## 4. Partition the disk

The example below creates a standard **GPT + EFI + ext4 root + swap** layout
on `/dev/sda`. Replace `sda` with your disk (check with `lsblk`).

**This wipes the drive.** If you're dual-booting, look up the manual route.

```bash
sudo parted /dev/sda -- mklabel gpt
sudo parted /dev/sda -- mkpart ESP fat32 1MiB 512MiB
sudo parted /dev/sda -- set 1 esp on
sudo parted /dev/sda -- mkpart primary linux-swap 512MiB 8.5GiB
sudo parted /dev/sda -- mkpart primary ext4 8.5GiB 100%
```

Resulting partitions:

| Partition | Mount | Size | Purpose |
|---|---|---|---|
| `/dev/sda1` | `/boot` | 512 MiB | EFI system partition (ESP) |
| `/dev/sda2` | (swap) | 8 GiB | Swap — adjust to taste |
| `/dev/sda3` | `/` | rest | Root filesystem |

Format them:

```bash
sudo mkfs.fat -F 32 -n boot /dev/sda1
sudo mkswap -L swap /dev/sda2
sudo mkfs.ext4 -L nixos /dev/sda3
```

Mount the target into `/mnt` (this is where NixOS will install to):

```bash
sudo mount /dev/disk/by-label/nixos /mnt
sudo mkdir -p /mnt/boot
sudo mount -o umask=077 /dev/disk/by-label/boot /mnt/boot
sudo swapon /dev/sda2
```

> NVMe drives are named `/dev/nvme0n1p1` etc. Adjust accordingly.

---

## 5. Generate a hardware config

NixOS auto-detects your hardware (CPU, kernel modules, filesystems, swap UUIDs)
and writes a `hardware-configuration.nix` describing it:

```bash
sudo nixos-generate-config --root /mnt
```

This creates `/mnt/etc/nixos/configuration.nix` (default) and
`/mnt/etc/nixos/hardware-configuration.nix` (auto-detected — **keep this!**).

You'll throw away the default `configuration.nix` and replace it with the one
from this repo, but `hardware-configuration.nix` must match **your** machine.

---

## 6. Clone this repo into the target

```bash
sudo nix-shell -p git --run \
  'git clone https://github.com/<your-username-or-this-repo>/nixos-gpu-repair /mnt/etc/nixos-gpu-repair'
```

If you've forked this repo, point at your fork's URL. If you just want to try
the upstream, use whatever URL you copied the repo from.

---

## 7. Replace the placeholder hardware-configuration.nix

The `hardware-configuration.nix` in this repo is a placeholder — it will
**not boot on your machine**. Replace it with the one you generated:

```bash
sudo cp /mnt/etc/nixos/hardware-configuration.nix \
        /mnt/etc/nixos-gpu-repair/hardware-configuration.nix
```

---

## 8. Customize the config for your machine

You **must** change at least the following before installing, otherwise you'll
end up with someone else's username and hostname on your machine:

| File | What to change |
|---|---|
| `modules/users.nix` | Username (replace `empireforge`), SSH public key, `initialPassword` |
| `configuration.nix` | `networking.hostName` (replace `gpu-repair`) |
| `flake.nix` | `nixosConfigurations.<name>` (replace `gpu-repair`) — this is the flake target you'll `nixos-install --flake .#<name>` against |
| `home/default.nix` | `home.username` and `home.homeDirectory` (replace `empireforge`) |

See [`customization.md`](customization.md) for a deeper walkthrough — including
swapping the editor (vscode instead of neovim), removing modules you don't
want (e.g. virt-manager), and changing the SSH key handling.

To edit on the installer, use `nano`, `vim` or `vi` (whichever is on the ISO):

```bash
sudo nano /mnt/etc/nixos-gpu-repair/modules/users.nix
```

---

## 9. Install

```bash
sudo nixos-install --flake /mnt/etc/nixos-gpu-repair#<your-hostname>
```

This pulls all packages, builds your system, and installs the bootloader.
The first install takes a while (downloading several GB of nixpkgs).

If it fails, the error will point at the file/line that's wrong. Common
first-time issues:

- `hardware-configuration.nix` not replaced → boot fails or partitions wrong
- Flake target name (after `#`) doesn't match `nixosConfigurations.<name>` in `flake.nix`
- Missing internet — `ping nixos.org` from the installer to check

When install completes, you'll be prompted to set the root password. After
that, reboot:

```bash
sudo reboot
```

Pull the USB before it boots up again.

---

## 10. First boot

You'll be dropped into greetd (or to a TTY login if you removed the desktop).
Log in as your user. The `initialPassword` field in `modules/users.nix`
sets a temporary password (default `changeme`). **Change it immediately:**

```bash
passwd
```

Then edit `modules/users.nix` to remove the `initialPassword` line (or set it
to something nonsensical), and `nixos-rebuild switch` so it doesn't reappear
in any future `nixos-install`-style reset.

> If you're using SSH keys only and won't ever log in via password, you can
> leave `initialPassword` set — but you should still set a real password
> for `sudo` to work.

---

## 11. Configure git (optional, recommended)

If you plan to edit and push the config from this machine:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

If you want to push to your own fork, also set up SSH or HTTPS auth (e.g.
generate an SSH key with `ssh-keygen -t ed25519`, add the public key to your
GitHub account at <https://github.com/settings/keys>).

---

## 12. Rebuild after edits

From now on, any change to a `.nix` file in this repo applies with:

```bash
sudo nixos-rebuild switch --flake /etc/nixos-gpu-repair#<your-hostname>
```

You can move the repo anywhere (`/etc/nixos-gpu-repair` is just a convention
— `~/nixos-config` is equally valid). The `--flake` argument is just a path.

---

## Where to go next

- [`customization.md`](customization.md) — make it yours (editor, hostname, dropping modules)
- [`sunshine.md`](sunshine.md) — set up remote desktop with Moonlight
- [`gpu-tooling.md`](gpu-tooling.md) — what's installed for AMD GPU work
- [`hyprland.md`](hyprland.md) — keybindings and desktop tweaks
