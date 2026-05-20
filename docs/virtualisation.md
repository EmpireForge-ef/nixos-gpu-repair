# Virtualisation: libvirt, virt-manager, QEMU/KVM

This config enables a full virt-manager stack for running guest VMs — useful
for testing GPU drivers in isolation, validating cards under Windows, or just
running a throwaway VM without rebooting the bench.

---

## What's enabled

In [`configuration.nix`](../configuration.nix):

```nix
virtualisation.libvirtd = {
  enable = true;
  qemu = {
    package = pkgs.qemu_kvm;
    runAsRoot = true;
    swtpm.enable = true;          # emulated TPM — required for Windows 11 guests
  };
};
programs.virt-manager.enable = true;
```

And `boot.kernelModules = [ "kvm-amd" "kvm-intel" ]` — both are loaded
opportunistically. Remove whichever doesn't apply to your CPU if you're
fastidious; kernel will just refuse the wrong one and log a warning.

The user is added to `libvirtd` and `kvm` groups (`modules/users.nix`), so
`virt-manager` and `virsh` work without sudo after first login.

OVMF (UEFI firmware) is bundled with `qemu_kvm` on current nixpkgs — no
extra wiring needed for UEFI guests.

---

## Usage

```bash
virt-manager        # GUI
virsh list --all    # CLI fallback
```

If `virt-manager` says it can't connect to libvirt, check:

```bash
systemctl status libvirtd
groups | grep libvirtd     # your user must be in the group
```

You may need to log out and back in after first install for group
membership to take effect.

---

## Remote management from another machine

`libvirtd` exposes its control socket over SSH out of the box — no extra
ports, no TLS to configure, no daemons to expose to the network.

From a client machine that has `virt-manager` or `virsh` installed:

```bash
# GUI
virt-manager -c 'qemu+ssh://<user>@<bench-host>/system'

# CLI
virsh -c 'qemu+ssh://<user>@<bench-host>/system' list --all
```

Requirements on the bench (all already in this config):

- `services.openssh.enable = true` and port 22 in the firewall
- `virtualisation.libvirtd.enable = true`
- the user in the `libvirtd` group

Requirements on the client:

- `virt-manager` (or just `libvirt-clients` for CLI)
- SSH key access to the bench user (recommended over passwords)

VM consoles tunnel SPICE/VNC over the same SSH connection — nothing else to
open up.

---

## GPU passthrough (VFIO)

This config does **not** pre-configure GPU passthrough because the right
kernel parameters depend on which card you want to pass through — and
binding `vfio-pci` to the wrong device at boot will break your bench's
own display output.

The general recipe:

1. Enable IOMMU at the firmware level (BIOS/UEFI: VT-d / AMD-Vi).
2. Add the IOMMU kernel parameter in `modules/gpu.nix`:
   ```nix
   boot.kernelParams = [
     "amdgpu.ppfeaturemask=0xffffffff"
     "amd_iommu=on"          # or "intel_iommu=on" on Intel CPUs
     "iommu=pt"
   ];
   ```
3. Find the PCI vendor:device IDs of the card you want to pass through:
   ```bash
   lspci -nn | grep -i -E '(VGA|3D|Display|Audio)'
   # Example output:
   #   01:00.0 VGA compatible controller [0300]: AMD/ATI ... [1002:73ff]
   #   01:00.1 Audio device [0403]: AMD/ATI ... [1002:ab28]
   # The IDs are the bracketed pairs at the end: 1002:73ff and 1002:ab28.
   ```
4. Bind `vfio-pci` to those IDs early at boot:
   ```nix
   boot.kernelParams = [
     # …existing…
     "vfio-pci.ids=1002:73ff,1002:ab28"
   ];
   boot.initrd.kernelModules = [ "vfio_pci" "vfio" "vfio_iommu_type1" ];
   ```
5. Make sure `amdgpu` doesn't grab the card first. If you only have one AMD
   card and you bind `vfio-pci` to it, the host loses its display — you'll
   need a second GPU (or an integrated one) for the host.

6. Verify after reboot:
   ```bash
   lspci -nnk | grep -A3 -i vfio
   # The target card should show:  Kernel driver in use: vfio-pci
   ```

7. In virt-manager, "Add Hardware" → PCI Host Device → pick the card. Boot
   the guest. For Windows guests with NVIDIA, you may need to spoof the
   hypervisor vendor in libvirt XML to avoid the driver's anti-VM checks
   (`<features><hyperv><vendor_id state="on" value="randomstr"/></hyperv></features>`
   in the domain XML).

---

## Disabling the virtualisation stack

If you don't need VMs, comment out the entire `virtualisation.libvirtd` block
and the `programs.virt-manager.enable` line in `configuration.nix`, and
remove `libvirtd` / `kvm` from `extraGroups` in `modules/users.nix`.
Saves a few hundred MB of disk.

---

## Useful links

- NixOS virtualisation manual: <https://nixos.org/manual/nixos/stable/index.html#ch-virtualization>
- libvirt + GPU passthrough on Arch wiki (concepts apply to NixOS):
  <https://wiki.archlinux.org/title/PCI_passthrough_via_OVMF>
