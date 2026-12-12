#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Verify AM6B+ DTS source and (optionally) compiled DTB properties.

Usage: python3 tests/test-am6b-dts.py [DTB [PATCHED_LINUX_SOURCE]]
"""
from pathlib import Path
import subprocess
import sys


def check_source(source: Path) -> None:
    amlogic = source / "arch/arm64/boot/dts/amlogic"
    dts = amlogic / "meson-g12b-ugoos-am6b-plus.dts"
    assert dts.is_file(), f"missing {dts}"
    text = dts.read_text()

    for expected in (
        '#include "meson-g12b-a311d.dtsi"',
        '"ugoos,am6b-plus", "amlogic,s922x", "amlogic,g12b"',
        'model = "Ugoos AM6B+"',
        "reg = <0x0 0x0 0x0 0xf5000000>;",
        "pwms = <&pwm_ab 0 1500 0>;",
        "pwms = <&pwm_AO_cd 1 1500 0>;",
        "gpio = <&gpio_ao GPIOAO_7 GPIO_ACTIVE_HIGH>;",
        "reset-gpios = <&gpio_ao GPIOAO_10 GPIO_ACTIVE_LOW>;",
        'compatible = "brcm,bcm43752-fmac", "brcm,bcm4329-fmac";',
        'compatible = "everest,es8388", "everest,es8328";',
        'compatible = "haoyu,hym8563";',
        "pinctrl-0 = <&spdif_out_a11_pins>;",
        "sound-dai = <&tohdmitx TOHDMITX_SPDIF_OUT>;",
        "sound-dai = <&hdmi_tx 0>;",
        "sound-dai = <&hdmi_tx 1>;",
        "mmc-hs200-1_8v;",
    ):
        assert expected in text, f"missing expected DTS snippet: {expected}"

    assert "dtb-$(CONFIG_ARCH_MESON) += meson-g12b-ugoos-am6b-plus.dtb\n" in (
        amlogic / "Makefile"
    ).read_text()
    assert "              - ugoos,am6b-plus\n" in (
        source / "Documentation/devicetree/bindings/arm/amlogic.yaml"
    ).read_text()
    print("PASS: AM6B+ DTS source, Makefile, and amlogic.yaml checks")


def check_dtb(dtb: Path) -> None:
    assert dtb.is_file(), f"missing compiled DTB: {dtb}"

    def fdt(*args: str) -> str:
        return subprocess.check_output(["fdtget", *args], text=True).strip()

    def sprop(node: str, prop: str) -> str:
        return fdt("-t", "s", "-d", "<absent>", str(dtb), node, prop)

    assert sprop("/", "model") == "Ugoos AM6B+"
    assert sprop("/", "compatible") == "ugoos,am6b-plus amlogic,s922x amlogic,g12b"
    assert sprop("/chosen", "stdout-path") == "serial0:115200n8"
    assert fdt("-t", "x", str(dtb), "/memory@0", "reg") == "0 0 0 f5000000"

    # Check 6 CPUs + A311D/S922X-J OPP tables (2208 MHz on A73 cluster, 1800 MHz on A53).
    assert fdt("-t", "x", str(dtb), "/opp-table-1/opp-2208000000", "opp-hz") == f"0 {2208000000:x}"
    assert fdt("-t", "x", str(dtb), "/opp-table-0/opp-1800000000", "opp-hz") == f"0 {1800000000:x}"

    # Check key board peripherals are enabled.
    for path in (
        sprop("/aliases", "serial0"),
        sprop("/aliases", "ethernet0"),
        sprop("/aliases", "rtc0"),
    ):
        assert path != "<absent>"
        assert sprop(path, "status") in ("<absent>", "okay", "ok"), path

    # Verify passive cooling maps exist on cpu-thermal.
    assert "cooling-maps" in fdt("-l", str(dtb), "/thermal-zones/cpu-thermal").splitlines()
    print(f"PASS: compiled DTB checks passed for {dtb}")


def main() -> None:
    if len(sys.argv) >= 3:
        check_source(Path(sys.argv[2]))
    elif len(sys.argv) == 1:
        check_source(Path("linux"))

    if len(sys.argv) >= 2:
        check_dtb(Path(sys.argv[1]))


if __name__ == "__main__":
    main()
