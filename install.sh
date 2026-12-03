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
        echo "==> nixos-install --flake $DIR#$HOST"
        sudo nixos-install --flake "$DIR#$HOST"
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
