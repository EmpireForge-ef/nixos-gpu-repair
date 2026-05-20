# Remote desktop with Sunshine + Moonlight

[Sunshine](https://github.com/LizardByte/Sunshine) is a self-hosted,
low-latency game-stream **server**. [Moonlight](https://moonlight-stream.org/)
is the matching **client** (Windows, macOS, Linux, Android, iOS, even some
TVs). Together they're an excellent alternative to RDP/VNC for remoting into
a Linux desktop over LAN: hardware video encode, mouse and keyboard pass-
through, audio, and a Wayland-friendly capture path.

This config configures Sunshine to stream the Hyprland session and includes
the small extra bits NixOS needs that aren't handled by the upstream module.

---

## What's configured

Module: [`modules/sunshine.nix`](../modules/sunshine.nix)

```nix
services.sunshine = {
  enable = true;
  autoStart = true;       # launches with the user's graphical session
  capSysAdmin = true;     # required for KMS capture on Wayland
  openFirewall = true;    # opens the Sunshine TCP/UDP port range
};

# Extra: udev rule so the user-level sunshine.service can open /dev/uinput
# for keyboard/mouse injection. NixOS's sunshine module loads the uinput
# kernel module but does NOT ship a udev rule for the device node.
services.udev.extraRules = ''
  KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess", GROUP="input", MODE="0660"
'';
```

Plus in [`modules/users.nix`](../modules/users.nix), the user is added to the
`input` group as a fallback in case the `uaccess` ACL doesn't land (e.g. no
active local seat).

And in [`desktop/hyprland.nix`](../desktop/hyprland.nix), greetd is configured
with an `initial_session` autologin so a graphical Hyprland session is
already running when Sunshine starts at boot — without this, Sunshine has
nothing to capture and you'd need someone at the physical keyboard to log in.

---

## The /dev/uinput gotcha

If you're configuring Sunshine on NixOS from scratch yourself: **video will
work but keyboard and mouse won't** unless `/dev/uinput` is accessible to
the user running Sunshine. The upstream Sunshine package ships no udev rule,
and `services.udev.packages = [ pkgs.sunshine ]` (which the NixOS module
sets) is effectively a no-op for input device access.

Symptom: Moonlight client connects, video streams fine, but mouse and
keyboard input has no effect on the remote desktop.

Fix: the `services.udev.extraRules` block above. With it, `/dev/uinput`
becomes:

```
crw-rw---- 1 root input … /dev/uinput
```

…and gets a `uaccess` ACL handing it to the active local seat. Either path
(input group membership or seat ACL) lets the user-level Sunshine service
open it.

---

## The headless-autologin gotcha

If the machine is headless (only ever reached via Moonlight or SSH), nobody
will ever sit at the bench keyboard to log into greetd, so Hyprland will
never start, so Sunshine has nothing to capture. The config solves this with
greetd's `initial_session` directive:

```nix
# desktop/hyprland.nix
services.greetd.settings = {
  default_session = { … };
  initial_session = {
    command = "start-hyprland";
    user = "empireforge";    # change this to your username
  };
};
```

On every boot, greetd autologs the bench user once, no password required, and
Hyprland comes up.

**Security note:** this means anyone with physical access to the bench gets
your desktop without a password. Acceptable for a private lab bench, not
acceptable for a shared office. If you don't want this, remove `initial_session`
and accept that you need someone at the bench (or a wake-on-LAN + physical
keypress) to log in before Sunshine becomes useful.

---

## Setting up Moonlight on the client

1. Install Moonlight on the client device (laptop, phone, TV):
   <https://moonlight-stream.org/>

2. On the **bench**, open the Sunshine web UI on first boot:
   `https://localhost:47990` (or `https://<bench-ip>:47990` from the same LAN).
   You'll get a TLS warning (self-signed cert) — accept it.

3. Set the Sunshine admin username and password in the web UI. This is the
   credential the client uses to pair.

4. In Moonlight on the client, the bench should auto-appear on the LAN. Click
   it — Moonlight shows a 4-digit pairing PIN.

5. Back in Sunshine's web UI, go to **PIN** and enter that PIN. The client
   is now paired.

6. In Moonlight, click "Desktop" (Sunshine ships with a "Desktop" app
   definition by default). The Hyprland session streams.

---

## Firewall and ports

`services.sunshine.openFirewall = true` opens what Sunshine needs:

- TCP 47984, 47989, 47990, 48010
- UDP 47998–48000, 48010

If your firewall is managed elsewhere (e.g. an upstream router blocking LAN
ports), you'll need to allow these manually. If you want to expose Sunshine
to the internet, **don't** — put it behind a VPN (Tailscale, WireGuard).
Sunshine isn't designed to be internet-facing.

---

## Troubleshooting

### Video works but no keyboard/mouse

This is the `/dev/uinput` permission issue described above.

```bash
ls -l /dev/uinput
# Expected: crw-rw---- 1 root input ...
# If you see crw------- 1 root root, the udev rule didn't load — rebuild
# and reboot, or run `sudo udevadm control --reload && sudo udevadm trigger`.

id | grep input
# Expected: input is in the groups list.

ps -o pid,user,group,supgrp -p $(pgrep -u $USER sunshine)
# The sunshine process must have `input` in its supplementary groups.
# If not, log out + log back in (or reboot) — the systemd user manager
# inherits groups at start time, so user@<uid>.service needs to restart.
```

### Sunshine is running but the client says "Computer not found"

Check Avahi/mDNS — Moonlight discovers servers via mDNS. NixOS doesn't enable
Avahi by default; Sunshine starts an Avahi service itself only if it's
running. Easiest fix: connect by IP manually from the Moonlight "Add PC"
dialog.

### Black screen on the client after pairing

This usually means Sunshine can't capture KMS. Confirm `capSysAdmin = true`
(it is in this config). Check Sunshine's logs:

```bash
journalctl --user -u sunshine -e
```

Look for errors about `vaapi`, `kms_grab`, or "failed to capture".

### High latency / stuttering

- Use Ethernet on both ends if possible.
- In the Moonlight client settings, lower the bitrate (default is often too high).
- Make sure the encoder is hardware (Sunshine logs will say `h264_vaapi` or `hevc_vaapi`
  on AMD; if it falls back to `libx264`, the GPU encoder didn't initialize).

---

## Disabling Sunshine

Remove `./modules/sunshine.nix` from the `imports` list in `configuration.nix`,
remove `input` from `extraGroups` in `modules/users.nix` if you don't need
it for anything else, and rebuild.

---

## Useful links

- Sunshine docs: <https://docs.lizardbyte.dev/projects/sunshine/>
- Moonlight clients: <https://moonlight-stream.org/>
- NixOS module source: search nixpkgs for `services.sunshine`
