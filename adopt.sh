#!/usr/bin/env sh
# nixrice adopt — turn a freshly installed NixOS (Calamares / graphical ISO)
# into this configuration.
#
# Run on the INSTALLED system (after the GUI installer rebooted into it):
#   sudo ./adopt.sh
#
# It reuses the installer's hardware-configuration.nix and bootloader choice,
# clones this repo and runs `nixos-rebuild switch --flake ...#real`.
set -eu

REPO_URL="https://github.com/loki5512344ss/nixrice"
REPO="${NIXRICE_DIR:-/root/nixrice}"

die() { echo "error: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || exec sudo "$0" "$@"

# Must be a real installation, not the live ISO.
case "$(findmnt -no FSTYPE /)" in
    squashfs|iso9660|overlay)
        die "this looks like the live ISO — install NixOS first and boot into it" ;;
esac
[ -f /etc/nixos/hardware-configuration.nix ] \
    || die "no /etc/nixos/hardware-configuration.nix — install NixOS first"
[ -f /etc/nixos/configuration.nix ] \
    || die "no /etc/nixos/configuration.nix — install NixOS first"

if command -v ping >/dev/null 2>&1 && ! ping -c1 -W3 nixos.org >/dev/null 2>&1; then
    die "no internet connection"
fi

echo "==> fetching repo into $REPO"
if [ -d "$REPO/.git" ]; then
    git -C "$REPO" pull --ff-only || true
elif command -v git >/dev/null 2>&1; then
    git clone "$REPO_URL" "$REPO"
else
    curl -L "$REPO_URL/archive/refs/heads/main.tar.gz" | tar xz -C /tmp
    rm -rf "$REPO"
    mv /tmp/nixrice-main "$REPO"
fi

echo "==> adopting hardware-configuration.nix from the installer"
cp /etc/nixos/hardware-configuration.nix "$REPO/hosts/real/hardware-configuration.nix"

echo "==> keeping the installer's bootloader"
# The installer already configured a working bootloader; reuse its choice
# instead of guessing. Our boot.nix replaces the placeholder in the repo.
if grep -qE 'boot\.loader\.systemd-boot\.enable *= *true' /etc/nixos/configuration.nix; then
    cat > "$REPO/hosts/real/boot.nix" <<EOF
{ ... }: {
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
}
EOF
elif grep -qE 'boot\.loader\.grub' /etc/nixos/configuration.nix; then
    dev=$(sed -n 's/.*boot\.loader\.grub\.device *= *"\([^"]*\)".*/\1/p' /etc/nixos/configuration.nix | head -1)
    [ -n "$dev" ] || dev="/dev/nvme0n1"
    cat > "$REPO/hosts/real/boot.nix" <<EOF
{ ... }: {
  boot.loader.grub = {
    enable = true;
    device = "$dev";
  };
  boot.loader.efi.canTouchEfiVariables = true;
}
EOF
else
    die "could not detect the installed bootloader in /etc/nixos/configuration.nix"
fi

echo "==> switching to nixrice (real host)"
NIX_CONFIG="experimental-features = nix-command flakes" \
    nixos-rebuild switch --flake "$REPO#real"

echo "==> done. Reboot to load the NVIDIA driver: reboot"
echo
echo "Disks on this machine (the HDD /storage is NOT mounted by this config):"
lsblk -f || true
echo "To mount it, add to $REPO/hosts/real/hardware-configuration.nix:"
echo '  fileSystems."/storage" = { device = "/dev/disk/by-uuid/<UUID>"; fsType = "<fs>"; };'
echo "then: sudo nixos-rebuild switch --flake $REPO#real"
