#!/usr/bin/env bash
set -eu
target=${1:-}
case "$target" in
  arm64-desktop|arm64-console|x86_64-pc) ;;
  *) echo "用法: $0 {arm64-desktop|arm64-console|x86_64-pc} [镜像包所在目录]" >&2; exit 2 ;;
esac
cd "${2:-.}/EwokOS-$target"
args=(-serial mon:stdio)
if [[ -n "${EWOK_SMOKE_QMP:-}" ]]; then
  args+=(-snapshot -qmp "unix:$EWOK_SMOKE_QMP,server=on,wait=off")
fi
if [[ "$target" == x86_64-pc ]]; then
  exec qemu-system-x86_64 -machine pc,accel=tcg -m 512 -smp 4 -boot order=c \
    -drive file=ewokos-x86_64.vdi,format=vdi,if=ide,index=0,media=disk \
    -display none -nic none "${args[@]}"
fi
if [[ "$target" == arm64-desktop ]]; then
  disk=ewokos-arm64.qcow2
  args+=(-vnc 127.0.0.1:1 -device ramfb -device virtio-tablet-device -device virtio-keyboard-device
    -netdev "user,id=net0,restrict=on" -device "virtio-net-device,netdev=net0")
else
  disk=ewokos-arm64-basic.qcow2
  args+=(-display none -nic none)
fi
exec qemu-system-aarch64 -machine virt,highmem=on,gic-version=3,accel=tcg \
  -cpu max -m 2048 -smp 4 -kernel kernel8.img \
  -drive "file=$disk,format=qcow2,if=none,id=disk0" -device virtio-blk-device,drive=disk0 \
  "${args[@]}"
