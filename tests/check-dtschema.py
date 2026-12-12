# SPDX-License-Identifier: GPL-2.0-only
"""Run inside the Linux kernel shell; catch missing dtc distribution metadata."""
from importlib.metadata import version

import libfdt

assert version("pylibfdt") == "1.8.1"
assert callable(libfdt.fdt_check_header)
print("PASS: pylibfdt metadata and native module")
