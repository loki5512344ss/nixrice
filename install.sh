#!/usr/bin/env sh
# nixrice installer: apply this flake to a machine.
#
#   Existing NixOS:   ./install.sh              # host auto: vm | real (by hostname)
#                     ./install.sh real         # force host
#   From install ISO: ./install.sh --iso        # hardware-configuration.nix must
#                                               # already match the target disk
#
# Repo location: NIXRICE_DIR (default: /storage/nixrice).
set -eu

DIR="${NIXRICE_DIR:-/storage/nixrice}"

host() {
    case "${1:-$(hostname)}" in
        *vm*) echo vm ;;
        *) echo real ;;
    esac
}

HOST="$(host "${2:-}")"

case "${1:-}" in
    --iso)
        [ -d /mnt/etc ] || { echo "error: /mnt is not mounted (partition and mount first)" >&2; exit 1; }
        if grep -q "REPLACE-WITH" "$DIR/hosts/real/hardware-configuration.nix" 2>/dev/null; then
            echo "error: hardware-configuration.nix still has placeholders" >&2
            echo "hint: run ./bootstrap.sh /dev/nvmeXnY, or:" >&2
            echo "      nixos-generate-config --root /mnt && cp /mnt/etc/nixos/hardware-configuration.nix $DIR/hosts/real/" >&2
            exit 1
        fi
        echo "==> nixos-install --flake $DIR#$HOST"
        sudo nixos-install --flake "$DIR#$HOST" --no-root-passwd
        echo "==> done, reboot"
        ;;
    "")
        echo "==> nixos-rebuild switch --flake $DIR#$HOST"
        sudo nixos-rebuild switch --flake "$DIR#$HOST"
        ;;
    *)
        HOST="$(host "$1")"
        echo "==> nixos-rebuild switch --flake $DIR#$HOST"
        sudo nixos-rebuild switch --flake "$DIR#$HOST"
        ;;
esac
