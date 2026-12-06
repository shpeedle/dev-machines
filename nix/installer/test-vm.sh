#!/usr/bin/env bash
# Try the installer in a VM on this machine (needs Nix and KVM).
#
#   nix/installer/test-vm.sh iso     boot the test installer image
#   nix/installer/test-vm.sh disk    boot what got installed
#   nix/installer/test-vm.sh shot F  save a screenshot of the running VM to F (.png);
#                                    DM_TEST_HEAD=1: of the second screen
#   nix/installer/test-vm.sh serve   serve this working tree to the VM, so it
#                                    installs uncommitted changes (see below)
#   nix/installer/test-vm.sh reset   delete the VM's disk to start over
#
# The test image (installer-test) has SSH: ssh -p 2223 nixos@localhost,
# password "test". Run the wizard there with `sudo dm-install`, or with an
# answers file (nix/installer/answers-example.json). The VM runs without a
# window unless DM_TEST_WINDOW=1; DM_TEST_SCREENS=2 gives it two screens.
# Its files are in .installer-test/.
#
# By default installs follow the published flake (GitHub). To install this
# working tree instead, run `test-vm.sh serve` in another terminal (files
# must be git-added) and in the VM:
#   sudo DM_FLAKE=http://10.0.2.2:8123/dev-machines.tar.gz dm-install --answers FILE
# (10.0.2.2 is this machine as the VM sees it; the server listens on
# localhost only.)
set -euo pipefail
cd "$(dirname "$0")/../.."

dir=$PWD/.installer-test
mode=${1:-iso}

case $mode in
  shot)
    out=$(realpath -m "${2:?usage: test-vm.sh shot FILE.png}")
    rm -f "$out"
    python3 -I - "$dir/monitor" "$out" "${DM_TEST_HEAD:-0}" <<'EOF'
import os, socket, sys, time
s = socket.socket(socket.AF_UNIX)
s.connect(sys.argv[1])
head = f" video{sys.argv[3]}" if sys.argv[3] != "0" else ""
s.sendall(f"screendump {sys.argv[2]} -f png{head}\n".encode())
for _ in range(100):  # the monitor echoes slowly; wait for the file
    time.sleep(0.2)
    if os.path.exists(sys.argv[2]) and os.path.getsize(sys.argv[2]) > 0:
        time.sleep(0.3)
        break
else:
    sys.exit("test-vm: no screenshot (is the VM running?)")
EOF
    echo "$out"
    exit
    ;;
  reset) rm -rf "$dir"; exit ;;
  serve)
    mkdir -p "$dir/www"
    git ls-files -z | tar -czf "$dir/www/dev-machines.tar.gz" --null -T - --transform 's|^|dev-machines/|'
    echo "Serving $(git ls-files | wc -l) files at http://10.0.2.2:8123/dev-machines.tar.gz (VM side)"
    exec python3 -I -m http.server 8123 --bind 127.0.0.1 --directory "$dir/www"
    ;;
  iso | disk) ;;
  *) sed -n '2,23p' "$0"; exit 2 ;;
esac

mkdir -p "$dir"
qemu=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#qemu_kvm)
ovmf=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#OVMF.fd)
[[ -e $dir/disk.qcow2 ]] || "$qemu/bin/qemu-img" create -q -f qcow2 "$dir/disk.qcow2" 60G
[[ -e $dir/vars.fd ]] || install -m644 "$ovmf/FV/OVMF_VARS.fd" "$dir/vars.fd"

args=(
  -enable-kvm -machine q35 -cpu host -smp 6 -m 8192
  -drive "if=pflash,format=raw,readonly=on,file=$ovmf/FV/OVMF_CODE.fd"
  -drive "if=pflash,format=raw,file=$dir/vars.fd"
  -drive "file=$dir/disk.qcow2,if=none,id=hd,format=qcow2"
  -device virtio-blk-pci,drive=hd,bootindex=1
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:2223-:22
  -vga none -device virtio-vga,id=video0
  -device qemu-xhci -device usb-tablet # absolute mouse, so clicks land where screenshots show
  -monitor "unix:$dir/monitor,server,nowait"
)
if [[ ${DM_TEST_WINDOW-} == 1 ]]; then args+=(-display gtk,zoom-to-fit=on); else args+=(-display none); fi
# More screens: one more graphics card each (a card's first screen is
# always plugged in; QEMU leaves a card's further ones unplugged headless)
for ((h = 1; h < ${DM_TEST_SCREENS:-1}; h++)); do
  args+=(-device "virtio-gpu-pci,id=video$h")
done

if [[ $mode == iso ]]; then
  iso=$(nix build --no-link --print-out-paths .#iso-test)
  args+=(-drive "file=$(echo "$iso"/iso/*.iso),media=cdrom,if=none,id=cd,readonly=on"
    -device ide-cd,drive=cd,bootindex=0)
fi

exec "$qemu/bin/qemu-system-x86_64" "${args[@]}"
