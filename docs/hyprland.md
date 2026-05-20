# Hyprland desktop

[Hyprland](https://hyprland.org/) is a dynamic tiling Wayland compositor. This
config sets up a single-monitor, vim-flavoured layout with a status bar
(waybar), launcher (wofi), terminal (kitty), and a one-key "GPU dashboard"
scratchpad.

If you'd rather use GNOME, KDE, Sway, or no GUI at all, see
[`customization.md`](customization.md#swap-or-remove-the-desktop).

---

## Default keybindings

Configured in [`home/hyprland.nix`](../home/hyprland.nix). `$mainMod` is **SUPER** (the Windows / Cmd key).

| Key | Action |
|---|---|
| `SUPER + Return` | Open terminal (kitty) |
| `SUPER + R` | App launcher (wofi) |
| `SUPER + Q` | Close window |
| `SUPER + F` | Toggle floating |
| `SUPER + F11` | Fullscreen |
| `SUPER + H/J/K/L` | Move focus (vim-style) |
| `SUPER + arrows` | Move focus (arrow keys) |
| `SUPER + SHIFT + H/J/K/L` | Move window |
| `SUPER + 1-9/0` | Switch workspace |
| `SUPER + SHIFT + 1-9/0` | Move window to workspace |
| `SUPER + Tab` | Next workspace |
| `SUPER + SHIFT + Tab` | Previous workspace |
| `SUPER + V` | Clipboard history (cliphist) |
| `SUPER + X` | Lock screen (swaylock) |
| `SUPER + G` | Toggle GPU dashboard scratchpad |
| `SUPER + SHIFT + G` | Run `gpu-info` in a kitty window |
| `SHIFT + Print` | Region screenshot → clipboard |
| `SUPER + Print` | Full screenshot → `~/Pictures` |
| `SUPER + M` | Exit Hyprland |

Media keys (volume, brightness, play/pause/next/prev) work out of the box.

---

## The GPU dashboard

`SUPER + G` toggles a "special" workspace that auto-starts at login with four
tiled windows:

- `btop` — CPU/mem/process top
- `nvtop` — live GPU load
- `amdgpu_top` — detailed AMD metrics
- `watch -n1 sensors` — board temps

So when a card is under test, a single keypress brings up a full vital-signs
view. Edit the `exec-once` list in `home/hyprland.nix` to change what's in it.

---

## Monitor configuration

The config uses `monitor = [ ",preferred,auto,1" ]` — Hyprland auto-detects
whatever's plugged in and uses its preferred mode. For multi-monitor,
override in `home/hyprland.nix`:

```nix
monitor = [
  "DP-1, 2560x1440@144, 0x0, 1"
  "HDMI-A-1, 1920x1080@60, 2560x0, 1"
];
```

`hyprctl monitors` while a session is running prints the names and current modes.

---

## Status bar (waybar)

[`home/waybar.nix`](../home/waybar.nix) configures the top bar. One thing to
watch on first boot:

> The temperature module hard-codes `/sys/class/hwmon/hwmon1/temp1_input`.
> The amdgpu hwmon index isn't stable across boots/hardware — if waybar
> shows no temp or the wrong number, check `ls /sys/class/hwmon/*/name`
> to find which `hwmonN` is `amdgpu` and update the path.

---

## Terminal (kitty)

[`home/kitty.nix`](../home/kitty.nix) — gruvbox-ish theme, JetBrains Mono.
Configure further with the full kitty options if you want; the module exposes
them directly through home-manager's `programs.kitty.settings`.

---

## Login manager (greetd)

[`desktop/hyprland.nix`](../desktop/hyprland.nix) uses `greetd` with `tuigreet`
(a small text-mode greeter). It also has an `initial_session` block that
autologs the configured user into Hyprland on boot — required for headless
remote-desktop use via Sunshine. See [`sunshine.md`](sunshine.md#the-headless-autologin-gotcha).

To disable autologin (e.g. shared bench where you want a password prompt),
remove the `initial_session` block.

---

## Wallpaper / theme

No wallpaper daemon is set up; Hyprland falls back to its own gradient. To
add one, install `swaybg` or `hyprpaper`:

```nix
# modules/packages.nix
environment.systemPackages = with pkgs; [
  # …existing…
  swaybg
];
```

…and add an `exec-once` line to `home/hyprland.nix`:

```nix
exec-once = [
  # …existing…
  "swaybg -i ~/Pictures/wallpaper.png -m fill"
];
```

For a more complete theming kit (cursor theme, GTK theme, dark mode), see
home-manager's `gtk.*` and `home.pointerCursor.*` options.
