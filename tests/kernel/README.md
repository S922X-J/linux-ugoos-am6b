# Kernel-native PWM clock-error fixture

`pwm-meson-test.c` is the unchanged fixture used by `drd.80` against Linux S
`a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`. It is test material, not part of the
production patch series and not a standalone translation unit.

SHA-256: `6f3376ace6b59547e6433b7b95faf8a98ebdffdd3adee0ac98a8ef63790e52be`.

## Contract and observed results

The ten-case `meson_pwm_clock_error` suite uses real registered CCF clocks,
notifiers, public PWM acquisition/apply/state APIs, synthetic clock callbacks and
RAM-backed registers. Both channels cover clock veto during normal enable and
legacy inverted-disable; controls cover accepted programming, ordinary disable,
hardware-polarity disable, retry, notifier behavior and provider-error semantics.

Before correction, four cases produced 16 intended failed assertions: erroneous
success, two subsequent writes, changed registers and changed public cached state.
The **same fixture** passed all ten PWM cases after correction. Forty retained
thermal cases also passed in that private native batch; they are not included in
this public PWM fixture. Native evidence used KASAN and selected UBSAN compiler and
linked-runtime checks, not a claim of exhaustive sanitizer coverage.

Pinned CCF ignores provider `set_rate()` callback errors. The error regression
therefore uses a real `PRE_RATE_CHANGE` notifier veto yielding `-EBUSY`, not a fake
provider `-EIO` result. A separate case characterizes that ignored provider error.
The driver must return the clock error before subsequent PWM register writes;
public PWM state stays unchanged. Driver-local calculation scratch is not rolled
back. No real waveform, probe/devlink, voltage, topology or OPP safety is proved.

## Test-only source integration

Use a separately authorized, case-sensitive **disposable test copy**, never the
sparse host checkout or production source. Baseline and candidate differ only by
`0002-pwm-meson-propagate-clock-errors.patch`; keep fixture/config/expectations
identical. Copy this fixture into `drivers/pwm/pwm-meson-test.c`.

Insert this observer immediately before the unique `#define REG_PWM_A` in
`drivers/pwm/pwm-meson.c`:

```c
/* Test-only write observer; CCF and PWM core remain unmodified. */
static unsigned int meson_pwm_test_writes;
static void meson_pwm_test_writel(u32 value, void __iomem *address)
{
	meson_pwm_test_writes++;
	writel(value, address);
}
#undef writel
#define writel meson_pwm_test_writel
```

Append these lines to the same driver translation unit:

```c
#undef writel
#include "pwm-meson-test.c"
```

The observer detects even same-value writes; register snapshots alone cannot.
Production driver/patch contains neither observer nor fixture include. Do not
modify CCF or PWM core to force the result.

For ARM64 native tests select `CONFIG_KUNIT=y`, `CONFIG_PWM=y` and
`CONFIG_PWM_MESON=y`, with the required CCF and virtual-platform dependencies.
The historical resolved native configuration SHA-256 is
`447db759e0af274d6248edc2747484e07bfc20bd7abc6fd7c4c40e090b6e896b`.
Its complete config, compiler options, test-only source transform, KUnit parser,
QEMU command/DT, source inventories and original logs are retained privately at
`.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/pwm-clock-error/`.
That exact 50-case run also needs its retained private thermal fixtures. A new
PWM-only configuration is a new test run, not the historical 50-case result.
Do not run retained producers: their execution grant is consumed. New builds and
isolated boots need their own bounded environment authority.

## Host integration check

From the parent root, supply a new output directory whose parent exists:

```sh
python3 -I -B tests/test-pwm-patch.py /absolute/path/to/new-source-subset
```

This reads pinned Git objects, checks both patch hashes/order and fixture hash,
runs strict `git apply --check --whitespace=error-all` outside parent Git discovery,
and applies the series with zero fuzz/offset to a small retained source subset.
It also checks that thermal source remains pure S. It does **not** build or execute
C, start a VM, delete its output, or validate hardware.

[Production evidence and remaining gates](../../docs/work-packages/P-POWER.md#pwm-clock-error-software-checkpoint)
separate native tests from the incremental production build. Production defconfig
selects `CONFIG_PWM_MESON=m`, unlike the built-in native test configuration.
