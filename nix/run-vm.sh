#!/usr/bin/env bash
# Build and start the NixOS test VM (docs/nixos.md), on Ubuntu with Nix.
#
# Runs the VM with Ubuntu's QEMU instead of the one Nix builds: the VM's
# 3D graphics (which niri needs) go through the host's OpenGL driver, and a
# Nix-built QEMU can't load Ubuntu's NVIDIA libraries. Needs the apt
# packages qemu-system-x86, qemu-system-gui and qemu-system-modules-opengl
# (qemu-system-x86 pulls in the other two as recommended packages).
set -euo pipefail
cd "$(dirname "$0")/.."

host_qemu=/usr/bin/qemu-system-x86_64
[[ -x $host_qemu ]] || { echo "run-vm: $host_qemu not found (apt install qemu-system-x86 qemu-system-gui qemu-system-modules-opengl)" >&2; exit 1; }

nix build .#nixosConfigurations.desktop.config.system.build.vm -o result

# A throwaway disk, deleted when the VM exits, so each run starts fresh and
# no image builds up. (It's in ~/.cache, not /tmp, which may be in RAM.)
tmp=$(mktemp -d "${XDG_CACHE_HOME:-$HOME/.cache}/dm-run-vm.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
export NIX_DISK_IMAGE=$tmp/disk.qcow2
script=$tmp/run-vm
sed -E "s|/nix/store/[^ ]+/bin/qemu-system-x86_64|$host_qemu|" result/bin/run-*-vm > "$script"
grep -q "$host_qemu" "$script" || { echo "run-vm: couldn't find the QEMU command in the VM script" >&2; exit 1; }
bash "$script" "$@"
