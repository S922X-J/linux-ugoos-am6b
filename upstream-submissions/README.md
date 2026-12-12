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
| `02-linux-mmc/` | `linux-mmc@vger.kernel.org`, `linux-amlogic@lists.infradead.org` | `0001` (`meson-gx-mmc` hard-IRQ chain + `max_blk_count=1024`) | **Live PASS** eMMC HS200 `163 MB/s` (+129% / 2.28x); SDIO TX/CMD52 hard-IRQ Wi-Fi stress pending |
| `03-linux-sound/` | `linux-sound@vger.kernel.org` | `0001` (`es8328` slave-mode MCLK + ES8388 `8..96 kHz` rates) | Offline audit + `checkpatch` PASS; `W=1` & live 3.5 mm playback pending |
| `04-linux-amlogic/` | `linux-amlogic@lists.infradead.org`, `devicetree@vger.kernel.org` (`0001`–`0003`); `linux-pwm@vger.kernel.org` (`0004`) | `0001`–`0003` (W400 USB fix, AM6B+ binding & DTS) + `0004` (`pwm-meson` error propagation) | Core board, EAS, Panfrost `mali-supply` **Live PASS**; `analog_amp` (`GPIOAO_2`) & `cap-sdio-irq` `CHECK_DTBS=y`/live check pending |
| `05-alsa-ucm-conf/` | `alsa-project/alsa-ucm-conf` PR / `alsa-devel@alsa-project.org` | `ucm2/Amlogic/ugoos-am6b-plus/{ugoos-am6b-plus,HiFi}.conf` + `conf.d` symlink | Controls verified against live `amixer -c 0`; `alsaucm`/PipeWire live test pending |

## Mandatory Human Review & DCO Sign-Off Gate

Per `Documentation/process/coding-assistants.rst` and `generated-content.rst`:

1. **No AI-forged `Signed-off-by:` tags:** Every patch with AI-assisted edits
   (`01-linux-pm/0001`, `02-linux-mmc/0001`, `03-linux-sound/0001`,
   `04-linux-amlogic/0003`) intentionally omits `Signed-off-by:` until the human
   submitter inspects every line and certifies the DCO (`git am -s` / `git commit -s`).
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
