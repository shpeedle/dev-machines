#!/usr/bin/env bash
# QEMU/KVM for running VMs: the emulator for this machine's architecture,
# qemu-img, and UEFI firmware. From Ubuntu "main" (Canonical security support).
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

case $(deb_arch) in
  amd64) pkgs=(qemu-system-x86 qemu-utils ovmf) ;;
  arm64) pkgs=(qemu-system-arm qemu-utils qemu-efi-aarch64) ;;
  *) die "Unsupported architecture for qemu module: $(deb_arch)" ;;
esac
log "Installing QEMU: ${pkgs[*]}"
apt_install "${pkgs[@]}"

# KVM acceleration needs /dev/kvm access; the kvm group grants it everywhere
# (the desktop only grants it to whoever is logged in at the screen).
if getent group kvm >/dev/null && ! id -nG "$USER" | grep -qw kvm; then
  log "Adding $USER to the kvm group (takes effect at next login)"
  sudo usermod -aG kvm "$USER"
fi
[[ -e /dev/kvm ]] || warn "/dev/kvm not found: VMs will run without KVM acceleration (enable virtualization in BIOS, or nested virtualization on a VM)."
