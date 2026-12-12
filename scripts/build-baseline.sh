#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
if [ "$#" -ne 2 ]; then
    echo "usage: bash scripts/build-baseline.sh SOURCE NEW_OUTPUT" >&2
    exit 2
fi
src=$(cd -- "$1" && pwd -P)
out=$(cd -- "$(dirname -- "$2")" && pwd -P)/$(basename -- "$2")
case "$out/" in
    "$src/"*) echo 'output must be outside source' >&2; exit 1 ;;
esac
if [ -e "$out" ]; then
    echo 'output already exists; use a new directory' >&2
    exit 1
fi
pin=a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea
if [ "$(git -C "$src" rev-parse HEAD)" != "$pin" ]; then
    echo 'source pin mismatch' >&2
    exit 1
fi
test -z "$(git -C "$src" status --porcelain --untracked-files=all)"
test -z "$(git -C "$src" ls-files -t | grep '^S ' || true)"
test "$(uname -sm)" = 'Linux aarch64'
mkdir -- "$out"
out=$(cd -- "$out" && pwd -P)
printf lower > "$out/case-probe"
printf upper > "$out/CASE-PROBE"
test "$(< "$out/case-probe")" = lower
test "$(< "$out/CASE-PROBE")" = upper
export ARCH=arm64 LC_ALL=C TZ=UTC
export KBUILD_BUILD_USER=builder KBUILD_BUILD_HOST=am6b-build KBUILD_BUILD_VERSION=1
export SOURCE_DATE_EPOCH=$(git -C "$src" show -s --format=%ct HEAD)
export KBUILD_BUILD_TIMESTAMP=$(date -u -d "@$SOURCE_DATE_EPOCH" '+%Y-%m-%d %H:%M:%S UTC')
export KCFLAGS="-fdebug-prefix-map=$src=/source -fdebug-prefix-map=$out=/build"
export KAFLAGS="-Wa,--debug-prefix-map=$src=/source -Wa,--debug-prefix-map=$out=/build"
{
    git -C "$src" rev-parse HEAD
    gcc --version
    ld --version
    make --version
    python3 --version
    printf '%s\n' "SOURCE_DATE_EPOCH=$SOURCE_DATE_EPOCH" "KCFLAGS=$KCFLAGS" "KAFLAGS=$KAFLAGS"
} > "$out/environment.txt"
make -C "$src" O="$out" defconfig 2>&1 | tee "$out/config.log"
cp "$out/.config" "$out/defconfig.resolved"
make -C "$src" O="$out" -j8 Image modules amlogic/meson-g12b-ugoos-am6.dtb 2>&1 | tee "$out/build.log"
cmp "$out/defconfig.resolved" "$out/.config"
test -z "$(git -C "$src" status --porcelain --untracked-files=all)"
cd -- "$out"
{
    printf '%s\0' .config arch/arm64/boot/Image arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6.dtb
    find . -type f -name '*.ko' -print0
} | sort -z | xargs -0 sha256sum > artifacts.sha256
printf 'PASS: baseline build; manifest %s/artifacts.sha256\n' "$out"
