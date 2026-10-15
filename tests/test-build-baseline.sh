#!/usr/bin/env bash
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
expect_failure 'output already exists' "$root/linux" "$work/existing"
git init -q "$work/source"
git -C "$work/source" -c user.name=Test -c user.email=test@example.invalid commit -q --allow-empty -m fixture
expect_failure 'source pin mismatch' "$work/source" "$work/new-output"
expect_failure 'output must be outside source' "$work/source" "$work/source/build"
test ! -e "$work/source/build"
ln -s "$work/source" "$work/source-link"
expect_failure 'output must be outside source' "$work/source-link" "$work/source/build"
test ! -e "$work/new-output"
printf 'PASS: usage, overwrite, source-pin and nested-output guards; evidence %s\n' "$work"
