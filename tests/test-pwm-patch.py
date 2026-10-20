#!/usr/bin/env python3
"""Check the pinned patch series and frozen PWM fixture; does not execute C.

Usage: python3 -I -B tests/test-pwm-patch.py NEW_OUTPUT
The small reconstructed source subset is retained for inspection, never built.
"""
import argparse
import hashlib
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
PIN = "a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea"
PATCHES = {
    "0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch":
        "5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d",
    "0002-pwm-meson-propagate-clock-errors.patch":
        "3c9f2f7e777c1828a04728e0f287dcde01119bd73a262460e6c3b77cc81431a7",
}
FIXTURE_SHA = "6f3376ace6b59547e6433b7b95faf8a98ebdffdd3adee0ac98a8ef63790e52be"
CANDIDATE_SHA = "0e333c9deec7a87bc959e05c9b47178678e40524f0b42ea8de91c89f003398e2"
THERMAL_SHA = "d52830cdfe8250131a4fdd1a54774aa471c78fb4a8d529716f4f6c340c602b12"
BASE_FILES = (
    "Documentation/devicetree/bindings/arm/amlogic.yaml",
    "arch/arm64/boot/dts/amlogic/Makefile",
    "drivers/pwm/pwm-meson.c",
    "drivers/thermal/amlogic_thermal.c",
)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def check(output):
    series = (ROOT / "patches/linux/series").read_text().splitlines()
    assert series == list(PATCHES), "unexpected series membership/order"
    for name, expected in PATCHES.items():
        assert digest((ROOT / "patches/linux" / name).read_bytes()) == expected, name
    assert digest((ROOT / "tests/kernel/pwm-meson-test.c").read_bytes()) == FIXTURE_SHA
    assert not output.exists(), "output must be new; existing evidence is never overwritten"
    assert output.parent.is_dir(), "output parent must exist"
    # Read immutable Git objects, not the sparse working files. No Git mutation.
    originals = {
        name: subprocess.check_output(["git", "-C", str(ROOT / "linux"),
                                       "show", f"{PIN}:{name}"])
        for name in BASE_FILES
    }
    assert digest(originals["drivers/thermal/amlogic_thermal.c"]) == THERMAL_SHA
    output.mkdir()
    for name, data in originals.items():
        path = output / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    # Stay outside parent Git discovery: these are isolated source subsets.
    # Patch-envelope attributes must not suppress checks on actual additions.
    environment = dict(os.environ, GIT_CEILING_DIRECTORIES=str(output.parent),
                       GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
    for name in series:
        subprocess.run(["git", "apply", "--check", "--whitespace=error-all",
                        str(ROOT / "patches/linux" / name)], cwd=output,
                       env=environment, check=True)
        command = ["patch", "--batch", "--fuzz=0", "-p1", "-d", str(output),
                   "-i", str(ROOT / "patches/linux" / name)]
        for dry in (True, False):
            result = subprocess.run(command + (["--dry-run"] if dry else []),
                                    capture_output=True, text=True, check=True)
            assert not result.stderr, result.stderr
            assert "offset" not in result.stdout.lower(), result.stdout
            assert "fuzz" not in result.stdout.lower(), result.stdout
    assert digest((output / "drivers/pwm/pwm-meson.c").read_bytes()) == CANDIDATE_SHA
    assert (output / "drivers/thermal/amlogic_thermal.c").read_bytes() == originals[
        "drivers/thermal/amlogic_thermal.c"]
    assert (output / "arch/arm64/boot/dts/amlogic/meson-g12b-ugoos-am6b-plus.dts").is_file()
    print("PASS: exact pinned series, zero-fuzz/offset application, PWM bytes, frozen fixture; thermal S unchanged")
    print("Host source checks only; native CCF/PWM execution and production build are separate evidence.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    check(args.output.resolve())
