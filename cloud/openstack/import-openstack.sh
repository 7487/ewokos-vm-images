#!/usr/bin/env bash
set -euo pipefail
usage() {
    cat <<'EOF'
用法
  import-openstack.sh prepare RELEASE_DIR OUTPUT.qcow2
  import-openstack.sh upload RELEASE_DIR
RELEASE_DIR 包含 v2026.12.05 的 SHA256SUMS 和 EwokOS-x86_64-pc.zip。
prepare 仅在本地转换。upload 使用当前 OpenStack 项目，创建并回读一份私有镜像。
EOF
}
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    prepare) [[ $# == 3 ]] || { usage >&2; exit 2; } ;;
    upload) [[ $# == 2 ]] || { usage >&2; exit 2; } ;;
    *) usage >&2; exit 2 ;;
esac
mode=$1
release_dir=$2
image_name=EwokOS-x86_64-console-v2026.12.05
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
python3 - "$release_dir" "$scratch/source.vdi" <<'PY'
import hashlib
import pathlib
import shutil
import sys
import zipfile

directory = pathlib.Path(sys.argv[1])
name = "EwokOS-x86_64-pc.zip"
entry = "EwokOS-x86_64-pc/ewokos-x86_64.vdi"

def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            checksum.update(block)
    return checksum.hexdigest()

expected = []
for line in (directory / "SHA256SUMS").read_text().splitlines():
    columns = line.split(maxsplit=1)
    if len(columns) == 2 and columns[1].lstrip("*") == name:
        expected.append(columns[0])
if expected != [digest(directory / name)]:
    sys.exit(f"{name} 与 release SHA256SUMS 不匹配")
vdi = pathlib.Path(sys.argv[2])
with zipfile.ZipFile(directory / name) as archive:
    if archive.namelist().count(entry) != 1:
        sys.exit("压缩包内缺少唯一的 x86-64 虚拟磁盘")
    with archive.open(entry) as source, vdi.open("wb") as destination:
        shutil.copyfileobj(source, destination)
if digest(vdi) != "325fb3e394576f7e300ef416a8ee5c0158ed7c09c3cfcfd4a1ea95b4f47edb6a":
    sys.exit("VDI 与 v2026.12.05 发行的来宾磁盘不匹配")
PY
converted="$scratch/ewokos.qcow2"
qemu-img convert -f vdi -O qcow2 "$scratch/source.vdi" "$converted"
qemu-img check -f qcow2 "$converted" >&2
qemu-img compare -f vdi -F qcow2 "$scratch/source.vdi" "$converted" >&2
if [[ $mode == prepare ]]; then
    # 在目标文件系统内原子落盘，保留已有的同名文件。
    python3 - "$converted" "$3" <<'PY'
import os
import pathlib
import shutil
import sys
import tempfile

output = pathlib.Path(sys.argv[2])
with tempfile.NamedTemporaryFile(dir=output.parent) as temporary:
    with open(sys.argv[1], "rb") as source:
        shutil.copyfileobj(source, temporary)
    temporary.flush()
    os.link(temporary.name, output)
PY
    printf '%s\n' "$3"
    exit 0
fi

project=$(openstack token issue -f value -c project_id)
# 用项目和版本生成固定 UUID，保护并发导入。
image_id=$(python3 - "$project" "$image_name" <<'PY'
import sys
import uuid
project = uuid.UUID(sys.argv[1])
print(uuid.uuid5(project, sys.argv[2]))
PY
)
existing=$(openstack image list --private --name "$image_name" -f value -c ID)
if [[ -z $existing ]]; then
    printf '正在创建 Glance 私有镜像 %s\n' "$image_id" >&2
    openstack image create "$image_name" --id "$image_id" --private \
        --disk-format qcow2 --container-format bare --min-disk 1 --min-ram 512 \
        --property architecture=x86_64 --property hw_machine_type=pc \
        --property hw_firmware_type=bios --property hw_disk_bus=ide \
        --property hw_serial_port_count=1 --file "$converted" -f value -c id >/dev/null
elif [[ $existing != "$image_id" ]]; then
    printf '同名私有镜像的 ID 与本次发布不一致，请检查 %s\n' "$existing" >&2
    exit 1
fi
openstack image show "$image_id" -f json > "$scratch/glance.json"
python3 - "$scratch/glance.json" "$image_id" <<'PY'
import json
import sys
with open(sys.argv[1]) as metadata:
    image = json.load(metadata)
expected = dict(id=sys.argv[2], status="active", visibility="private",
                disk_format="qcow2", container_format="bare")
expected.update(architecture="x86_64", hw_machine_type="pc", hw_disk_bus="ide",
                hw_firmware_type="bios", hw_serial_port_count="1")
properties = image.get("properties") or {}
if isinstance(properties, dict):
    image = {**properties, **image}
for field, value in expected.items():
    if str(image.get(field)) != value:
        sys.exit(f"Glance 镜像 {sys.argv[2]} 的 {field} 应为 {value}，实际为 {image.get(field)}")
PY
openstack image save --file "$scratch/readback.qcow2" "$image_id"
if ! cmp -s "$converted" "$scratch/readback.qcow2"; then
    printf 'Glance 镜像 %s 回读字节与本机构建不同，请核对上传使用的 qemu-img 版本和存储配置。\n' "$image_id" >&2
    exit 1
fi
printf '%s\n' "$image_id"
