#!/usr/bin/env sh
# nixrice bootstrap — install from the NixOS live ISO onto the system NVMe.
#
#   sudo ./bootstrap.sh /dev/nvme0n1
#
# DANGER: this ERASES the target NVMe disk (GPT: ESP 1G + btrfs root).
# Only whole NVMe disks (/dev/nvme0n1, /dev/nvme1n1, ...) are accepted.
# Other disks (HDD /storage, the install USB) are never touched.
#
# What it does:
#   1. safety checks + explicit confirmation
#   2. partitions and formats the NVMe (UEFI or BIOS detected automatically)
#   3. mounts everything under /mnt
#   4. clones the repo to $NIXRICE_DIR (default /tmp/nixrice)
#   5. generates hardware-configuration.nix, enables GRUB, runs install.sh --iso
set -eu

REPO_URL="https://github.com/loki5512344ss/nixrice"
REPO="${NIXRICE_DIR:-/tmp/nixrice}"
DISK="${1:-}"

die() { echo "error: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || exec sudo "$0" "$@"

[ -n "$DISK" ] || die "usage: $0 /dev/nvmeXnY"
case "$DISK" in
    /dev/nvme[0-9]n[0-9]) ;;
    *) die "only a whole NVMe disk is allowed (e.g. /dev/nvme0n1), got: $DISK" ;;
esac
[ -b "$DISK" ] || die "$DISK is not a block device"
[ "$(lsblk -dno TYPE "$DISK")" = disk ] || die "$DISK is not a whole disk"

if [ -n "$(lsblk -nlo MOUNTPOINT "$DISK" | grep -v '^$' || true)" ]; then
    die "$DISK has mounted partitions — unmount them first"
fi
if lsblk -nlo FSTYPE "$DISK" | grep -q iso9660; then
    die "$DISK looks like the live ISO medium"
fi
if findmnt -no SOURCE /storage >/dev/null 2>&1; then
    case "$(findmnt -no SOURCE /storage)" in
        "$DISK"*) die "/storage is on $DISK — refusing to erase your data disk" ;;
    esac
fi

echo "Target disk (will be COMPLETELY ERASED):"
lsblk -o NAME,SIZE,MODEL "$DISK"
printf 'Type the device path to confirm: '
read -r answer
[ "$answer" = "$DISK" ] || die "aborted"

if [ -d /sys/firmware/efi ]; then
    MODE=uefi
    P1="${DISK}p1"
    P2="${DISK}p2"
else
    MODE=bios
    P1="${DISK}p1"
    P2="${DISK}p2"
fi

echo "==> partitioning $DISK ($MODE)"
sgdisk --zap-all "$DISK"
if [ "$MODE" = uefi ]; then
    sgdisk -n 1:0:+1G -t 1:ef00 -c 1:ESP \
           -n 2:0:0   -t 2:8300 -c 2:nixos "$DISK"
else
    sgdisk -n 1:0:+1M -t 1:ef02 -c 1:bios_grub \
           -n 2:0:0   -t 2:8300 -c 2:nixos "$DISK"
fi
partprobe "$DISK" 2>/dev/null || true
udevadm settle

echo "==> formatting"
if [ "$MODE" = uefi ]; then
    mkfs.fat -F 32 -n BOOT "$P1"
fi
mkfs.btrfs -f -L nixos "$P2"

echo "==> mounting under /mnt"
umount -R /mnt 2>/dev/null || true
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
if [ "$MODE" = uefi ]; then
    mount /dev/disk/by-label/BOOT /mnt/boot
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

echo "==> generating hardware-configuration.nix"
nixos-generate-config --root /mnt
cp /mnt/etc/nixos/hardware-configuration.nix "$REPO/hosts/real/hardware-configuration.nix"

echo "==> enabling GRUB ($MODE)"
if [ "$MODE" = uefi ]; then
    cat > "$REPO/hosts/real/boot.nix" <<EOF
{ ... }: {
  boot.loader.grub = {
    enable = true;
    efiSupport = true;
    device = "nodev";
  };
  boot.loader.efi.canTouchEfiVariables = true;
}
EOF
else
    cat > "$REPO/hosts/real/boot.nix" <<EOF
{ ... }: {
  boot.loader.grub = {
    enable = true;
    device = "$DISK";
  };
}
EOF
fi

echo "==> nixos-install (this downloads packages; needs internet)"
NIXRICE_DIR="$REPO" "$REPO/install.sh" --iso

echo "==> done. Remove the USB stick and reboot."
echo "    Login: loki / nixos — change the password immediately with: passwd"
echo
echo "==> disks on this machine (the HDD /storage is NOT mounted by this config):"
lsblk -f || true
echo "    To mount it after first boot, add to hosts/real/hardware-configuration.nix:"
echo '      fileSystems."/storage" = { device = "/dev/disk/by-uuid/<UUID>"; fsType = "<fs>"; };'
