#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Verify that patches/linux/series applies cleanly to pinned v7.2.11."""
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
PIN = "a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea"
SERIES_PATH = ROOT / "patches/linux/series"


def patched_files(patch_text: str) -> tuple[set[str], set[str]]:
    modified, created = set(), set()
    lines = patch_text.splitlines()
    for i, line in enumerate(lines):
        if line == "--- /dev/null" and i + 1 < len(lines) and lines[i + 1].startswith("+++ b/"):
            created.add(lines[i + 1][6:].split("\t", 1)[0])
        elif line.startswith("--- a/"):
            modified.add(line[6:].split("\t", 1)[0])
    return modified, created


def main() -> None:
    series = [
        line.strip()
        for line in SERIES_PATH.read_text().splitlines()
        if line.strip() and not line.strip().startswith("#")
    ]
    assert series, "patches/linux/series is empty"

    base_files, created_files = set(), set()
    for name in series:
        p = ROOT / "patches/linux" / name
        assert p.is_file(), f"missing patch: {name}"
        mod, cre = patched_files(p.read_text())
        base_files.update(mod - created_files)
        created_files.update(cre)

    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp) / "src"
        work.mkdir()
        for rel in sorted(base_files):
            data = subprocess.check_output(
                ["git", "-C", str(ROOT / "linux"), "show", f"{PIN}:{rel}"]
            )
            dst = work / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(data)

        env = dict(
            os.environ,
            GIT_CEILING_DIRECTORIES=tmp,
            GIT_CONFIG_NOSYSTEM="1",
            GIT_CONFIG_GLOBAL=os.devnull,
        )

        for name in series:
            patch_path = str(ROOT / "patches/linux" / name)
            subprocess.run(
                ["git", "apply", "--check", "--whitespace=error-all", patch_path],
                cwd=work,
                env=env,
                check=True,
            )
            res = subprocess.run(
                ["patch", "--batch", "--fuzz=0", "-p1", "-d", str(work), "-i", patch_path],
                capture_output=True,
                text=True,
                check=True,
            )
            assert not res.stderr, res.stderr
            assert "offset" not in res.stdout.lower(), res.stdout
            assert "fuzz" not in res.stdout.lower(), res.stdout

        assert (work / "arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dts").is_file()
        assert "gpio = <&gpio_ao GPIOAO_7 GPIO_ACTIVE_HIGH>;" in (
            work / "arch/arm64/boot/dts/amlogic/meson-g12b-w400.dtsi"
        ).read_text()

    print(f"PASS: {len(series)} patches in series apply cleanly to {PIN[:12]} with zero fuzz/offset")


if __name__ == "__main__":
    main()
