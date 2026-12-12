# WITHDRAWN — `02-linux-mmc` (`meson-gx-mmc` hard-IRQ / `max_blk_count=1024`)

This upstream submission kit has been **withdrawn** and the patch/cover letter
removed so it cannot be accidentally submitted to `linux-mmc@vger.kernel.org`.

## Directly Observed Reason

1. Live A/B cold-boot bisection on Ugoos AM6B+ (Amlogic S922X-J) proved that
   the first kernel image actually compiling Patch `0067` (`Image #5`,
   `36,876 B` `meson-gx-mmc.c`) hung in early cold boot (`< 6.7 s`) with the
   exact same DTB that booted cleanly on `Image #4`.
2. Build-log and binary-string verification revealed that `Image #4` (which
   achieved `163–165 MB/s` eMMC HS200 `dd O_DIRECT` and `156–159 MB/s` `fio`
   `11,900 IOPS` on Armbian Noble) actually ran **vanilla `v7.2.11`
   `meson-gx-mmc.c`** (`35,310 B`), NOT Patch `0067`.

Vanilla mainline `v7.2.11` `meson-gx-mmc.c` already boots cleanly and saturates
eMMC HS200 at `165 MB/s` on AM6B+. Any future `meson-gx-mmc` optimization must
be captured over UART serial console and A/B-benchmarked on identical userspace
before re-proposing upstream.
