#!/usr/bin/env bash
set -euo pipefail
case "${1:-}" in
  arm64-desktop|arm64-console|x86_64-pc) package="EwokOS-$1" ;;
  *) echo "用法: $0 {arm64-desktop|arm64-console|x86_64-pc} 镜像包所在目录" >&2; exit 2 ;;
esac
dest=${2:?请指定镜像包所在目录}
manifest=$(cd "$(dirname "$0")/.." && pwd)/SHA256SUMS
archive="$package.zip"
checksum=$(awk -v file="$archive" '$2 == file {print $1}' "$manifest")
[[ "$checksum" =~ ^[[:xdigit:]]{64}$ ]] || { echo "$manifest 缺少 $archive 的 SHA-256" >&2; exit 1; }
mkdir -p -- "$dest"
cd -- "$dest"
if [[ -e "$package" ]]; then
  echo "镜像目录 $PWD/$package 已存在，可以直接启动；重新解压请另选目录。" >&2
  exit 1
fi
temp=$(mktemp -d "$PWD/.ewok-download.XXXXXX")
trap 'rm -r -- "$temp"' EXIT
if [[ -f "$archive" ]]; then
  input="$PWD/$archive"
else
  input="$temp/$archive"
  curl --fail --location --retry 3 --output "$input" \
    "https://github.com/7487/ewokos-vm-images/releases/download/v2026.12.05/$archive"
fi
printf '%s  %s\n' "$checksum" "$input" | sha256sum -c -
LC_ALL=C.UTF-8 unzip -q "$input" -d "$temp"
(cd "$temp/$package" && sha256sum -c SHA256SUMS)
if [[ "$input" == "$temp/$archive" ]]; then mv -- "$input" "$archive"; fi
mv -T -- "$temp/$package" "$package"
