#!/bin/bash
# tests/cvoracle/arm64.sh <folder> [paddle]: what runs programs for arm64 on this PC, unpacked without root rights:
#   root/  libraries and headers of Debian 11 for arm64 (MOC_ARM_ROOT)      qemu-aarch64-static  the emulator (MOC_QEMU_ARM)
#   paddle/cxx  with the word paddle: Paddle Lite v2.14-rc for tests/paddle (MOC_PADDLE_PREFIX)
# The packages come from deb.debian.org; each is checked against the SHA-256 in the archive's own list. <folder>/VERSIONS.txt says what was taken.
set -euo pipefail
D=${1:?folder}; mkdir -p "$D/dl"; D=$(cd "$D" && pwd); M=https://deb.debian.org/debian; V=$D/VERSIONS.txt
list() { [ -f "$D/dl/$1-$2" ] || { curl -fsSL "$M/dists/$1/main/binary-$2/Packages.xz" | xz -d > "$D/dl/$1-$2.part"; mv "$D/dl/$1-$2.part" "$D/dl/$1-$2"; }; }
deb() {  # suite, architecture, package, folder to unpack into
  local f h v; list "$1" "$2"
  read -r f h v < <(awk -v p="$3" '/^Package: /{ in_p=($2==p) } in_p && /^Version: /{ v=$2 } in_p && /^Filename: /{ f=$2 } in_p && /^SHA256: /{ print f, $2, v; exit }' "$D/dl/$1-$2") || { echo "no package $3"; exit 1; }
  [ -f "$D/dl/${f##*/}" ] || { curl -fsSL -o "$D/dl/part" "$M/$f"; mv "$D/dl/part" "$D/dl/${f##*/}"; }
  echo "$h  $D/dl/${f##*/}" | sha256sum -c --quiet; mkdir -p "$4"; dpkg-deb -x "$D/dl/${f##*/}" "$4"; echo "$3 $v $2 sha256 $h" >> "$V"
}
mkdir -p "$D/root"; touch "$V"; fresh=
for p in libc6 libc6-dev libstdc++6 libstdc++-10-dev libgcc-s1 libgcc-10-dev linux-libc-dev libgomp1 zlib1g zlib1g-dev; do grep -q "^$p " "$V" || { deb bullseye arm64 $p "$D/root"; fresh=1; }; done
# links to absolute places must stay inside the folder
[ -z "$fresh" ] || find "$D/root" -type l -lname '/*' | while read -r l; do t=$(readlink "$l"); ln -sfn "$(realpath -m --relative-to="$(dirname "$l")" "$D/root$t")" "$l"; done
if [ ! -x "$D/qemu-aarch64-static" ]; then deb bookworm amd64 qemu-user-static "$D/q"; cp "$D/q/usr/bin/qemu-aarch64-static" "$D/"; rm -rf "$D/q"; fi
if [ "${2:-}" = paddle ] && [ ! -d "$D/paddle/cxx" ]; then
  f=inference_lite_lib.armlinux.armv8.gcc.with_extra.tar.gz; h=841e8b8b3809c6e7bba94f5b0c9dd42dbd9a94f31fb6dd1e7803824bfc524ecc
  [ -f "$D/dl/$f" ] || { curl -fsSL -o "$D/dl/part" "https://github.com/PaddlePaddle/Paddle-Lite/releases/download/v2.14-rc/$f"; mv "$D/dl/part" "$D/dl/$f"; }
  echo "$h  $D/dl/$f" | sha256sum -c --quiet
  mkdir -p "$D/x"; tar -xf "$D/dl/$f" -C "$D/x"; mkdir -p "$D/paddle"; i=$(find "$D/x" -path '*/cxx/include/paddle_api.h' | head -1); mv "${i%/include/paddle_api.h}" "$D/paddle/cxx"; rm -rf "$D/x"; echo "Paddle Lite v2.14-rc $f sha256 $h" >> "$V"
fi
"$D/qemu-aarch64-static" --version | head -1; ls -d "$D"/root "$D"/paddle/cxx 2>/dev/null
