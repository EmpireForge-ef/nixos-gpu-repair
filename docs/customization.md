# Customizing this config

This config is opinionated — Hyprland, neovim, kitty, bash, AMD focus. None of
that is essential, and the modules are deliberately split so you can swap any
of it. This page walks through the most common changes new users make.

After every change, apply it with:

```bash
sudo nixos-rebuild switch --flake .#<your-hostname>
```

---

## Change the username

The username appears in four places. Use a global find-and-replace on the
string `empireforge`:

| File | Field |
|---|---|
| `modules/users.nix` | `users.users.empireforge` (the attribute key) |
| `home/default.nix` | `home.username` and `home.homeDirectory` |
| `desktop/hyprland.nix` | `services.greetd.settings.initial_session.user` (autologin) |
| `flake.nix` | `home-manager.users.empireforge = import ./home` |

```bash
# Quick way from a shell that already has rg/sd, or just a normal editor:
grep -rln empireforge .
```

After the rename, on first boot the old user's `/home/empireforge` won't be
recreated for the new user — log in once, then if you migrated from an
existing install, copy `/home/empireforge` to `/home/<newname>` and `chown` it.

---

## Change the hostname

The hostname appears in two places. Find-and-replace `gpu-repair`:

| File | Field |
|---|---|
| `configuration.nix` | `networking.hostName = "gpu-repair";` |
| `flake.nix` | `nixosConfigurations.gpu-repair = ...` (the flake target name) |

After this, your rebuild command becomes:

```bash
sudo nixos-rebuild switch --flake .#<your-new-hostname>
```

The flake target name and the system hostname don't strictly have to match,
but keeping them the same avoids confusion.

---

## Replace the SSH key

`modules/users.nix` ships with one SSH public key in `openssh.authorizedKeys.keys`.
That key belongs to the original author — **remove it** or you're trusting
someone else's SSH access to your machine.

```nix
openssh.authorizedKeys.keys = [
  "ssh-ed25519 AAAA... your@email"
];
```

If you don't yet have an SSH key, generate one on the machine you'll be
SSHing **from** (your laptop, not the bench):

```bash
ssh-keygen -t ed25519 -C "you@example.com"
cat ~/.ssh/id_ed25519.pub      # copy this line into modules/users.nix
```

If you don't want SSH at all, remove the `services.openssh` block from
`configuration.nix` and the firewall rule for port 22.

---

## Set or remove the initial password

`modules/users.nix` has `initialPassword = "changeme";`. That's a first-boot
bootstrap — it lets you log in once and set a real password.

After first boot:

```bash
passwd                                          # set your real password
```

Then either:

- Remove the `initialPassword` line entirely (cleanest), or
- Replace it with `hashedPasswordFile = "/etc/nixos-password-hash";` if you
  want the password declared but not committed to git.

Never commit a real password (plain or hashed) to a public repo.

---

## Swap the editor (neovim → vscode, or anything else)

The bundled neovim setup lives in `home/neovim.nix` and is imported from
`home/default.nix`. To remove it:

1. Delete the line `./neovim.nix` from the `imports = [...]` block in `home/default.nix`.
2. Optionally also remove the language servers from `modules/packages.nix`
   (`nil`, `pyright`, `clang-tools`) if you don't need them system-wide.
3. Remove the line that symlinks the cheatsheet (`home.file.".config/nvim/CHEATSHEET.md"`) in `home/default.nix`.

To use VS Code instead:

```nix
# modules/packages.nix — add to environment.systemPackages:
vscode               # the proprietary Microsoft build
# or
vscodium             # MIT-licensed community build, no telemetry
```

VS Code on Wayland may need `--enable-features=UseOzonePlatform --ozone-platform=wayland`
on the command line (or a desktop file override). Search the NixOS wiki for
"vscode wayland" for the up-to-date recommendation.

Want JetBrains, Helix, emacs, Zed, anything else? Add it to
`environment.systemPackages` and you're done. None of the rest of the config
depends on the editor.

---

## Swap or remove the desktop

The desktop is opt-in through two files:

- `desktop/hyprland.nix` — system-level Hyprland enable, greetd login manager
- `home/hyprland.nix`, `home/waybar.nix`, `home/kitty.nix` — user-level configs

To run **headless** (no GUI at all, e.g. server bench you only SSH into):

1. In `configuration.nix`, remove `./desktop/hyprland.nix` from `imports`.
2. In `home/default.nix`, remove `./hyprland.nix`, `./waybar.nix`, `./kitty.nix` from `imports`.
3. Optionally strip Wayland tools (`wl-clipboard`, `cliphist`, `slurp`, `grim`)
   from `modules/packages.nix`.

Sunshine will refuse to stream anything useful without a graphical session,
so if you go headless you can also drop `modules/sunshine.nix` from `imports`.

To use **GNOME** instead of Hyprland:

```nix
# desktop/hyprland.nix → replace contents with:
services.xserver.enable = true;
services.xserver.displayManager.gdm.enable = true;
services.xserver.desktopManager.gnome.enable = true;
```

…and drop the home-manager Hyprland imports as above. Similarly for KDE
(`services.desktopManager.plasma6.enable`), Sway, XFCE, etc.

---

## Remove modules you don't need

Each module is included via `imports = [ ... ]` in `configuration.nix`. Comment
out anything you don't want:

| Module | Drop if you don't need |
|---|---|
| `./modules/gpu.nix` | AMD-specific GPU stack (NVIDIA users — replace, don't just remove) |
| `./modules/sunshine.nix` | Remote desktop / game streaming |
| `./desktop/hyprland.nix` | The Wayland desktop |
| The `virtualisation.libvirtd` block in `configuration.nix` | VMs and GPU passthrough |

For NVIDIA GPUs, replace `modules/gpu.nix` contents with `services.xserver.videoDrivers = [ "nvidia" ];`
plus `hardware.nvidia.*` options — see the NixOS wiki.

---

## Change the shell

`home/shell.nix` configures bash with starship/fzf/zoxide. To use zsh or fish:

```nix
# Replace home/shell.nix contents:
programs.zsh.enable = true;
# or
programs.fish.enable = true;
```

…and in `modules/users.nix`, set `users.users.<name>.shell = pkgs.zsh;` (or
`fish`). You'll also need `programs.zsh.enable = true;` (or fish) at the
system level in `configuration.nix`.

---

## Pin to a stable nixpkgs channel

`flake.nix` tracks `nixos-unstable` by default — that's how we get current
ROCm and amdgpu firmware. For a more stable experience:

```nix
# flake.nix
nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";   # or whatever the current stable is
```

Unstable updates faster and occasionally breaks. Stable lags but rarely breaks.
You can mix the two with a second input — see the NixOS flake docs.

---

## Add your own packages

Edit `modules/packages.nix`. The list is `environment.systemPackages` — drop
the package's nixpkgs attribute name in, save, rebuild.

Don't know the attribute name? Search at <https://search.nixos.org/packages>.

For user-level (single-user) packages, add them to `home/default.nix`'s
`home.packages` (you may need to add that field — it's not currently in this
config since system-level is preferred for a single-user bench).

---

## Keep your fork in sync with upstream

If you forked this repo and want to pull in upstream changes:

```bash
git remote add upstream https://github.com/<original>/nixos-gpu-repair
git fetch upstream
git merge upstream/main
```

Resolve any conflicts (most likely in `modules/users.nix` since you renamed
the user), rebuild, done.
