# nixrice

Personal NixOS configuration and rice: **niri** compositor, **ashell** bar, fish shell,
wallpaper-driven theming (matugen). Two hosts: a test VM and one real desktop.

> These dotfiles are made for **my** machine. I publish them as a reference, not as a
> ready-to-use distribution. If you want to install them, read the compatibility notes
> below and expect to edit `hardware-configuration.nix`, the hostname and the users.

## Hardware / assumptions

- NVIDIA RTX 2060 SUPER (Turing) with the **proprietary** driver `590.48.01`
  (`hardware.nvidia.open = false`) plus a VRAM fix for niri
- 1920x1080 display, qwerty us/ru layouts
- fish as login shell, no flatpak, native packages only

If your GPU, disk layout or init differs, adjust `hosts/real/` first.

## Layout

```
flake.nix            # nixosConfigurations.vm / real
hosts/vm/            # test VM (virtio, no GPU passthrough)
hosts/real/          # real machine (NVIDIA)
modules/
  desktop/           # niri, ashell, fuzzel, sddm, lock, portals
  themes/            # matugen: palette -> ashell/foot/fuzzel/gtk/fastfetch, mpvpaper
  programs/          # software stack by category
  home/              # home-manager: fish, git, scripts, dotfiles
packages/            # packages missing from nixpkgs (spotifast, Readex Pro)
wallpapers/          # shipped wallpapers + logo
install.sh           # apply config, or install from the ISO
```

## Usage

```sh
# on an existing NixOS with flakes enabled
sudo ./install.sh                 # host detected by hostname (vm|real)
sudo ./install.sh real            # or force a host

# from the installation ISO — fully automated on the system NVMe
sudo ./bootstrap.sh /dev/nvme0n1  # ERASES that NVMe, then installs

# OR: click through the official Graphical ISO (Calamares), boot into the
# installed system, then adopt this config with one command:
sudo ./adopt.sh
```

`bootstrap.sh` accepts **only whole NVMe disks**, partitions them (UEFI or BIOS
detected automatically), clones this repo, generates `hardware-configuration.nix`,
enables GRUB and runs the installer. Other disks are never touched.

`adopt.sh` is for a system installed with the graphical installer: it reuses the
generated hardware config and bootloader, then switches to this flake.

Fish helpers after install:

- `update` — `nix flake update` + `nixos-rebuild switch`
- `update-flake` — update `flake.lock` only

Keybinds: `Mod+Return` terminal, `Mod+D` launcher, `Mod+W` firefox,
`Mod+T` wallpaper picker (repaints the whole system palette), `Mod+Slash` hotkey overlay.

## Notes

- Wallpaper theming regenerates ashell/foot/fuzzel/GTK/fastfetch colors with matugen.
- The VM host is for testing only: SSH and password login are enabled there.
- Everything is declarative; no manual dotfile copying.

No support, no warranty — use at your own risk.
