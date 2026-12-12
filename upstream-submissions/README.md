# Upstream Submission Kits — Ugoos AM6B+ (Amlogic S922X-J / G12B)

Standalone, self-contained upstream submission bundles prepared from the
`linux-ugoos-am6b` mainline Linux `v7.2.11` (`a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`)
port.

Each subdirectory targets a single upstream subsystem/repository with verified
`MAINTAINERS` recipients, `Fixes:` tags, `Documentation/process/coding-assistants.rst`
/ `generated-content.rst` disclosures, and a human sign-off checklist.

## Kits Included

| Kit | Target List / Repo | Patches / Files | Hardware Verification State |
|---|---|---|---|
| `01-linux-pm/` | `linux-pm@vger.kernel.org`, `linux-amlogic@lists.infradead.org` | `0001` (`amlogic_thermal` 3-bit `TSENSOR_CFG_REG1` mask fix) | **Live PASS** on AM6B+ Armbian Noble (`32.3°C` CPU / `34.2°C` DDR) |
| `02-linux-mmc/` | **WITHDRAWN** (do not send) | `WITHDRAWN.md` | Patch hung AM6B+ early cold boot; vanilla `v7.2.11` `meson-gx-mmc.c` already hits `165 MB/s` HS200 |
| `03-linux-sound/` | `linux-sound@vger.kernel.org` | `0001` (`es8328` slave-mode MCLK + ES8388 `8..96 kHz` rates) | **Live PASS** on AM6B+ (`8..96 kHz` all 9 rates, `96 kHz` ceiling enforced, 0 dmesg errors) |
| `04-linux-amlogic/` | `linux-amlogic@lists.infradead.org`, `devicetree@vger.kernel.org` (`0001`–`0003`); `linux-pwm@vger.kernel.org` (`0004`) | `0001`–`0003` (W400 USB fix, AM6B+ binding & DTS) + `0004` (`pwm-meson` error propagation) | Core board, EAS, Panfrost `mali-supply` **Live PASS**; `analog_amp` (`GPIOAO_2`), BT `vbat`/`vddio`, `no-mmc`/`no-sd` (`cap-sdio-irq` removed) `CHECK_DTBS=y`/live check pending |
| `05-alsa-ucm-conf/` | `alsa-project/alsa-ucm-conf` PR / `alsa-devel@alsa-project.org` | `ucm2/Amlogic/ugoos-am6b-plus/{ugoos-am6b-plus,HiFi}.conf` + `conf.d` symlink | `alsaucm` live-verified (`HiFi`: `HDMI1`, `HDMI2`, `SPDIF`, `Line`); `HDMI1`/`HDMI2` 8ch update in progress |
| `06-dri-devel-meson/` | `dri-devel@lists.freedesktop.org`, `linux-amlogic@lists.infradead.org` | `0001` (`drm/meson` 10-bit `ABGR2101010`/`XBGR2101010` AFBC-only `OSD1`) | `W=1` + `checkpatch --strict` clean; live 10-bit AFBC scanout pending (Gates M2a/d/e) |
| `07-dri-devel-panfrost/` | `dri-devel@lists.freedesktop.org` | `0001` (`PANFROST_BO_CONTIG`) + `0002` (`DRIVER_SYNCOBJ_TIMELINE` + UAPI `1.7`) | `W=1` + `checkpatch --strict` clean; paired Mesa CI **11/11 PASS**; live Gates M1–M4 pending |
| `08-mesa-panvk/` | `gitlab.freedesktop.org/mesa/mesa` MRs | `0001`–`0008` (`panfrost` 1.7 consumer + Bifrost v7 fixes + `case 7:` enablement) | Native arm64 CI **GREEN** (`11/11` tests) + live zero-env `vulkaninfo` (`1.3.370`) on UAPI `1.6` **PASS**; Gates M1–M4 on `1.7` pending |

## Mandatory Human Review & DCO Sign-Off Gate

Per `Documentation/process/coding-assistants.rst` and `generated-content.rst`:

1. **No AI-forged `Signed-off-by:` tags:** Every patch with AI-assisted edits
   (`01-linux-pm/0001`, `03-linux-sound/0001`, `04-linux-amlogic/0003`,
   `06-dri-devel-meson/0001`, `07-dri-devel-panfrost/0001..0002`, and
   `08-mesa-panvk/0001..0008`) intentionally omits `Signed-off-by:` until the
   human submitter inspects every line and certifies the DCO (`git am -s` /
   `git commit -s`).
2. **Pre-send checks to run before `b4 send` / `git send-email`:**
   - Rebase each single-subsystem kit onto the target maintainer's `-next` branch
     (e.g. `thermal/linux-next`, `mmc/next`, `asoc/for-next`, `amlogic/for-next`,
     `pwm/for-next`).
   - Run `make ARCH=arm64 W=1` (and `CHECK_DTBS=y` / `dt_binding_check` for
     `04-linux-amlogic/`).
   - Run `scripts/checkpatch.pl --strict` (confirming 0 errors once `Signed-off-by:`
     is added by the human submitter).
   - Run `b4 send --dry-run` (or `git send-email --dry-run`) to verify headers,
     recipients, and cover-letter disclosure before sending.
