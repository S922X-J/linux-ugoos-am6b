#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
script=$root/scripts/build-baseline.sh
work=$(mktemp -d)
# Retain test evidence; no automatic deletion of local state.
expect_failure() {
    local expected=$1
    shift
    if bash "$script" "$@" > "$work/result" 2>&1; then
        echo "unexpected success: $*" >&2
        exit 1
    fi
    grep -F "$expected" "$work/result"
}
expect_failure 'usage:'
mkdir "$work/existing"
printf 'retain existing output\n' > "$work/existing/sentinel"
expect_failure 'output already exists' "$root/linux" "$work/existing"
test "$(< "$work/existing/sentinel")" = 'retain existing output'
git init -q "$work/source"
git -C "$work/source" -c user.name=Test -c user.email=test@example.invalid commit -q --allow-empty -m fixture
expect_failure 'source pin mismatch' "$work/source" "$work/new-output"
expect_failure 'output must be outside source' "$work/source" "$work/source/build"
test ! -e "$work/source/build"
ln -s "$work/source" "$work/source-link"
expect_failure 'output must be outside source' "$work/source-link" "$work/source/build"
expect_failure 'output must be outside source' "$work/source" "$work/source-link/build"
test ! -e "$work/source/build"
test ! -e "$work/new-output"
# Pin is deliberate: the historical U baseline must not silently remain selected.
grep -Fx 'pin=a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea' "$script"
printf 'PASS: stable pin, usage, output preservation and nested-output guards; evidence %s\n' "$work"
