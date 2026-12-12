#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
    echo "usage: bash scripts/build-am6b.sh LINUX_SOURCE OUTPUT_DIR [JOBS]" >&2
    exit 2
fi

REPO_ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
SRC=$(cd -- "$1" && pwd -P)
OUT=$(cd -- "$(dirname -- "$2")" && pwd -P)/$(basename -- "$2")
JOBS=${3:-$(nproc 2>/dev/null || echo 8)}

case "$OUT/" in
    "$SRC/"*) echo 'output must be outside source' >&2; exit 1 ;;
esac

PIN=a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea
if [ "$(git -C "$SRC" rev-parse HEAD)" != "$PIN" ]; then
    echo "source pin mismatch (expected $PIN)" >&2
    exit 1
fi
test "$(uname -sm)" = 'Linux aarch64'

mkdir -p -- "$OUT"
OUT=$(cd -- "$OUT" && pwd -P)

# Verify case-sensitive build filesystem.
printf lower > "$OUT/case-probe"
printf upper > "$OUT/CASE-PROBE"
test "$(< "$OUT/case-probe")" = lower
test "$(< "$OUT/CASE-PROBE")" = upper
rm -f "$OUT/case-probe" "$OUT/CASE-PROBE"

# Prepare an isolated patched worktree under $OUT/src-worktree so $SRC stays pristine.
WORK="$OUT/src"
BUILD="$OUT/build"
rm -rf "$WORK" "$BUILD"
mkdir -p "$WORK" "$BUILD"

git -C "$SRC" archive "$PIN" | tar -x -C "$WORK"

while IFS= read -r patch_name; do
    [ -n "$patch_name" ] || continue
    case "$patch_name" in
        \#*) continue ;;
    esac
    echo "==> Applying $patch_name"
    patch --batch --fuzz=0 -p1 -d "$WORK" -i "$REPO_ROOT/patches/linux/$patch_name"
done < "$REPO_ROOT/patches/linux/series"

export ARCH=arm64 LC_ALL=C TZ=UTC
export KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=am6b-build KBUILD_BUILD_VERSION=1
export SOURCE_DATE_EPOCH=$(git -C "$SRC" show -s --format=%ct "$PIN")
export KBUILD_BUILD_TIMESTAMP=$(date -u -d "@$SOURCE_DATE_EPOCH" '+%Y-%m-%d %H:%M:%S UTC')
export KCFLAGS="-fdebug-prefix-map=$WORK=/source -fdebug-prefix-map=$BUILD=/build"
export KAFLAGS="-Wa,--debug-prefix-map=$WORK=/source -Wa,--debug-prefix-map=$BUILD=/build"

echo "==> Configuring defconfig + configs/am6b-plus.fragment"
make -C "$WORK" O="$BUILD" defconfig 2>&1 | tee "$OUT/config.log"
"$WORK/scripts/kconfig/merge_config.sh" -m -O "$BUILD" \
    "$BUILD/.config" "$REPO_ROOT/configs/am6b-plus.fragment" 2>&1 | tee -a "$OUT/config.log"
make -C "$WORK" O="$BUILD" olddefconfig 2>&1 | tee -a "$OUT/config.log"

echo "==> Building Image, modules, and AM6B+ DTB (jobs=$JOBS)"
make -C "$WORK" O="$BUILD" -j"$JOBS" \
    Image modules \
    amlogic/meson-g12b-ugoos-am6b-plus.dtb \
    amlogic/meson-g12b-ugoos-am6.dtb \
    2>&1 | tee "$OUT/build.log"

echo "==> Running CHECK_DTBS=y on meson-g12b-ugoos-am6b-plus.dtb"
make -C "$WORK" O="$BUILD" -j"$JOBS" \
    CHECK_DTBS=y amlogic/meson-g12b-ugoos-am6b-plus.dtb \
    2>&1 | tee "$OUT/dtbs-check-full.log"

cd -- "$BUILD"
{
    printf '%s\0' .config arch/arm64/boot/Image \
        arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dtb \
        arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dtb
    find . -type f -name '*.ko' -print0
} | sort -z | xargs -0 sha256sum > "$OUT/artifacts.sha256"

echo "PASS: AM6B+ kernel build complete ($OUT/artifacts.sha256)"
