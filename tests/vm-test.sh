#!/usr/bin/env bash
# Test the full desktop install in a QEMU/KVM VM: Ubuntu 26.04 + GNOME + this
# repo's working tree (uncommitted changes included).
#   ./tests/vm-test.sh          boot the VM (creates + installs it the first time)
#   ./tests/vm-test.sh --fresh  throw the VM away and start over
#   ./tests/vm-test.sh ssh [cmd]   shell into the running VM
#   ./tests/vm-test.sh sync     copy the working tree in again and re-run install.sh
#   ./tests/vm-test.sh shot [file.png]   screenshot of the VM's screen
#   ./tests/vm-test.sh key <keys>...     press keys in the VM, e.g. meta_l-page_down
# The VM window opens on this desktop; user "dev", password "dev" (auto-login).
# State lives in ~/.cache/dev-machines/vm (the Ubuntu image is downloaded once).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dir="${DM_VM_DIR:-$HOME/.cache/dev-machines/vm}"
release=resolute  # 26.04
img_url="https://cloud-images.ubuntu.com/$release/current/$release-server-cloudimg-amd64.img"
port="${DM_VM_SSH_PORT:-2222}"
base="$dir/$release.img" disk="$dir/disk.qcow2" key="$dir/id_ed25519"
mkdir -p "$dir"

vm_ssh() {
  ssh -i "$key" -p "$port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o LogLevel=ERROR -o ConnectTimeout=5 dev@localhost "$@"
}
monitor() { python3 -c '
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1])
for cmd in sys.argv[2:]:
    s.sendall((cmd + "\n").encode()); time.sleep(0.3)
' "$dir/monitor.sock" "$@"; }
running() { [[ -f $dir/qemu.pid ]] && kill -0 "$(cat "$dir/qemu.pid")" 2>/dev/null; }

wait_ssh() {
  echo "Waiting for the VM's SSH..."
  for _ in $(seq 120); do vm_ssh true 2>/dev/null && return 0; sleep 5; done
  echo "VM did not come up (see the VM window)" >&2; exit 1
}

copy_repo() {  # working tree, not just commits
  tar -C "$root" --exclude=.git -czf - . |
    vm_ssh 'rm -rf ~/dev-machines && mkdir ~/dev-machines && tar -C ~/dev-machines -xzf -'
}

boot() {
  running && { echo "VM already running (pid $(cat "$dir/qemu.pid"))"; return; }
  qemu-system-x86_64 -name dev-machines-test -enable-kvm -machine q35 -cpu host \
    -smp 4 -m 8G \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
    -drive if=pflash,format=raw,file="$dir/vars.fd" \
    -drive if=virtio,file="$disk" \
    -drive if=virtio,format=raw,file="$dir/seed.iso" \
    -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:"$port"-:22 \
    -device virtio-vga -display gtk,zoom-to-fit=on \
    -device qemu-xhci -device usb-tablet \
    -monitor unix:"$dir/monitor.sock",server,nowait \
    -daemonize -pidfile "$dir/qemu.pid"
}

create() {
  if [[ ! -f $base ]]; then
    echo "Downloading Ubuntu $release cloud image..."
    curl -fL --progress-bar -o "$base.part" "$img_url"
    sum=$(curl -fsSL "${img_url%/*}/SHA256SUMS" | awk -v f="*${img_url##*/}" '$2 == f {print $1}')
    echo "$sum  $base.part" | sha256sum -c --quiet
    mv "$base.part" "$base"
  fi
  [[ -f $key ]] || ssh-keygen -q -t ed25519 -N '' -C dev-machines-vm -f "$key"
  qemu-img create -q -f qcow2 -b "$base" -F qcow2 "$disk" 60G
  cp /usr/share/OVMF/OVMF_VARS_4M.fd "$dir/vars.fd"
  cat >"$dir/user-data" <<EOF
#cloud-config
hostname: dm-test
users:
  - name: dev
    plain_text_passwd: dev
    lock_passwd: false
    shell: /bin/bash
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys: [$(cat "$key.pub")]
EOF
  echo "instance-id: dm-test-$(date +%s)" >"$dir/meta-data"
  xorriso -as genisoimage -quiet -output "$dir/seed.iso" -volid cidata -joliet -rock \
    "$dir/user-data" "$dir/meta-data"
}

provision() {  # GNOME desktop with auto-login, then dev-machines
  wait_ssh
  vm_ssh 'set -e; cloud-init status --wait >/dev/null || true
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y ubuntu-desktop-minimal
    sudo mkdir -p /etc/gdm3
    printf "[daemon]\nAutomaticLoginEnable=true\nAutomaticLogin=dev\n" | sudo tee /etc/gdm3/custom.conf >/dev/null
    sudo systemctl set-default graphical.target
    mkdir -p ~/.config && touch ~/.config/gnome-initial-setup-done'
  install_repo
  touch "$dir/provisioned"
  echo "Rebooting into the desktop..."
  vm_ssh 'sudo reboot' || true
}

install_repo() {
  copy_repo
  vm_ssh 'cd ~/dev-machines && ./install.sh --desktop'
}

case "${1:-}" in
  ssh) shift; vm_ssh "$@" ;;
  key) shift; for k in "$@"; do monitor "sendkey $k"; done ;;
  shot)
    out="${2:-$dir/screen.png}"
    monitor "screendump $dir/screen.ppm"; sleep 1
    python3 -c 'import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2])' \
      "$dir/screen.ppm" "$out" 2>/dev/null || out="$dir/screen.ppm"
    echo "$out" ;;
  sync) running || boot; wait_ssh; install_repo ;;
  --fresh | "")
    if [[ ${1:-} == --fresh ]]; then
      running && kill "$(cat "$dir/qemu.pid")" && sleep 2
      rm -f "$disk" "$dir/provisioned"
    fi
    [[ -f $disk ]] || create
    boot
    [[ -f $dir/provisioned ]] || provision
    echo "VM is up. Shell: $0 ssh" ;;
  *) sed -n '2,11p' "$0"; exit 1 ;;
esac
