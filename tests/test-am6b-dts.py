"""P-ID source checks; optionally check compiled DTB with installed fdtget.

Run from project root: python3 tests/test-am6b-dts.py [DTB [LINUX_SOURCE]]
"""
import hashlib
from pathlib import Path
import subprocess
import sys

source = Path(sys.argv[2] if len(sys.argv) > 2 else "linux")
directory = source / "arch/arm64/boot/dts/amlogic"
name = "meson-g12b-ugoos-am6b-plus"
board = directory / (name + ".dts")
assert board.is_file(), "independent AM6B+ board description missing"
text = board.read_text()
assert '#include "meson-g12b.dtsi"' in text
assert "w400" not in text and "meson-g12b-s922x.dtsi" not in text
assert '"ugoos,am6b-plus", "amlogic,s922x", "amlogic,g12b"' in text
assert f"dtb-$(CONFIG_ARCH_MESON) += {name}.dtb\n" in (directory / "Makefile").read_text()
assert "              - ugoos,am6b-plus\n" in (source / "Documentation/devicetree/bindings/arm/amlogic.yaml").read_text()
for filename, expected in {
    "meson-g12b-ugoos-am6.dts": "7b117ed1a78054871dea3bd3bc27c29d3ffc693ae640edbc66e8d1fc4d586d9a",
    "meson-g12b-w400.dtsi": "b21d38e0ef536ffbf267ccdfd3b1d484e623bc1f65bf4db70eca0fb5964fec02",
}.items():
    assert hashlib.sha256((directory / filename).read_bytes()).hexdigest() == expected, filename
print("PASS: independent identity, binding/Makefile registration, unchanged S AM6/W400 sources")

if len(sys.argv) == 1:
    print("Compiled DTB checks NOT RUN; supply artifact inside kernel shell")
    sys.exit(0)

dtb = Path(sys.argv[1])
assert dtb.is_file(), "compiled candidate DTB missing"


def fdt(*args):
    return subprocess.check_output(["fdtget", *args], text=True).strip()


def string(node, prop):
    return fdt("-t", "s", "-d", "<absent>", str(dtb), node, prop)


assert string("/", "model") == "Ugoos AM6B+"
assert string("/", "compatible") == "ugoos,am6b-plus amlogic,s922x amlogic,g12b"
assert string("/chosen", "stdout-path") == "serial0:115200n8"
console = string("/aliases", "serial0")
assert string(console, "status") == "okay"
blocked = {
    "amlogic,g12a-usb2-phy", "amlogic,g12a-usb3-pcie-phy", "amlogic,g12a-mdio-mux",
    "amlogic,meson-g12a-mali", "amlogic,g12a-vdec", "amlogic,meson-g12a-vpu",
    "amlogic,canvas", "amlogic,g12b-ddr-pmu", "amlogic,meson-gxbb-efuse",
    "amlogic,meson-rng", "amlogic,meson-g12a-clk-measure", "amlogic,meson-vrtc",
    "amlogic,meson-gxbb-wdt",
}
seen, serials, cpus = set(), [], []
pending = [("/", True)]
while pending:
    node, parent_available = pending.pop()
    available = parent_available and string(node, "status") in ("<absent>", "okay", "ok")
    compatibles = set(string(node, "compatible").split())
    seen |= compatibles & blocked
    assert not (available and compatibles & blocked), node
    assert not compatibles & {"regulator-fixed", "pwm-regulator", "mmc-pwrseq-simple", "mmc-pwrseq-emmc"}, node
    assert string(node, "device_type") != "memory", "RAM contract not established"
    if any(c.endswith("-mmc") for c in compatibles):
        assert not available, node
    if "amlogic,meson-gx-uart" in compatibles and available:
        serials.append(node)
    if string(node, "device_type") == "cpu":
        cpus.append(node)
        props = fdt("-p", str(dtb), node).splitlines()
        assert "operating-points" not in props and "operating-points-v2" not in props, node
        assert "cpu-supply" not in props, node
    for child in fdt("-l", str(dtb), node).splitlines():
        pending.append((node.rstrip("/") + "/" + child, available))
assert seen == blocked, blocked - seen
assert serials == [console] and len(cpus) == 6

# P-MEM: freeze the inherited description, not a qualified firmware layout.
for mpidr in (0, 1, 0x100, 0x101, 0x102, 0x103):
    node = f"/cpus/cpu@{mpidr:x}"
    assert node in cpus
    assert string(node, "status") in ("<absent>", "okay", "ok")
    assert fdt("-t", "x", str(dtb), node, "reg") == f"0 {mpidr:x}"
    assert string(node, "compatible") == ("arm,cortex-a53" if mpidr < 2 else "arm,cortex-a73")
    assert string(node, "enable-method") == "psci"
assert string("/psci", "compatible") == "arm,psci-1.0"
assert string("/psci", "method") == "smc"
reserved = "/reserved-memory"
assert set(fdt("-l", str(dtb), reserved).splitlines()) == {
    "secmon@5000000", "secmon@5300000", "linux,cma",
}
for name, base, size in (("secmon@5000000", 0x5000000, 0x300000),
                         ("secmon@5300000", 0x5300000, 0x2000000)):
    node = f"{reserved}/{name}"
    assert string(node, "status") in ("<absent>", "okay", "ok")
    assert fdt("-t", "x", str(dtb), node, "reg") == f"0 {base:x} 0 {size:x}"
    props = fdt("-p", str(dtb), node).splitlines()
    assert "no-map" in props and "reusable" not in props
cma = reserved + "/linux,cma"
assert string(cma, "status") in ("<absent>", "okay", "ok")
assert string(cma, "compatible") == "shared-dma-pool"
assert fdt("-t", "x", str(dtb), cma, "size") == "0 10000000"
assert fdt("-t", "x", str(dtb), cma, "alignment") == "0 400000"
props = set(fdt("-p", str(dtb), cma).splitlines())
assert {"reusable", "linux,cma-default"} <= props
assert not props & {"reg", "no-map"}
print("PASS: six MPIDRs/types/PSCI, exact adjacent no-map BL31/BL32, dynamic reusable 256 MiB CMA")
for zone in ("cpu", "ddr"):
    node = f"/thermal-zones/{zone}-thermal"
    assert "cooling-maps" not in fdt("-l", str(dtb), node).splitlines()
    assert string(node + f"/trips/{zone}-critical", "type") == "critical"
print("PASS: compiled identity/console, isolated peripherals, no fabricated RAM/supplies/CPU OPPs, critical trips retained")
print("NOT BOOT ACCEPTANCE: passive cooling unavailable; core providers/reservations/loader remain unvalidated")
