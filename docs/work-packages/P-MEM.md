# P-MEM — CPU and reservation accounting

**Work:** `linux-ugoos-am6b-drd.16` · **Date:** 2026-10-16
**Status:** allocator trace, aggregate MemTotal and 12 KiB resource-map
discrepancy reconciled; local 0.5.4n bootloader payload matches all three stored
copies. Packaged DTs corroborate dimensions but differ in reservation policy.
Detailed ownership and secure-handover qualification remain open.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Inputs: [platform evidence](../platform-evidence.md),
[B-FACTS](B-FACTS.md), [B-STABLE](B-STABLE.md), [P-ID](P-ID.md).
Initial recovery used `drd.15`, `drd.16` and referenced artifacts. Continuation
recovered `drd.16` and its referenced artifacts only; no earlier transcript.
Private evidence: `.pi/runs/linux-ugoos-am6b-drd.16/P-MEM/`.

## Decision and exact stack

Reuse upstream CPU/PSCI, reserved-memory and CMA implementations. **No kernel,
DTS, binding, configuration, patch-stack or gitlink change selected.** Extend
`tests/test-am6b-dts.py` to freeze the existing candidate's CPU identities and
reservation descriptions. Its invocation and callers remain unchanged.
This is a source-reuse decision, not completed no-change qualification: the
installed firmware's requirements remain unqualified. Reference aggregate
MemTotal is now reconciled by the separately approved cached evidence below.

| Layer | Identity / evidence limit |
| --- | --- |
| Stable S | v7.2.11, `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; selected by B-STABLE, not refreshed here |
| Candidate | S plus `patches/linux/0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch`, SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d` |
| Candidate DTB | `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc`; retained P-ID build, freshly property-checked here |
| Config | `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`; ARM64 defconfig, not a frozen boot policy |
| Prior build | P-ID two matching DTB/config manifests and schema checks; B-STABLE Image/modules. No compilation or schema rerun in this packet |
| Reference R22 | CoreELEC 22.0-Piers_rc1 / Linux 5.15.196; retained observations plus separately approved cached-metadata collections |
| K22 / D22 | Kernel `968a93c28223f72ff94e706eabb0277292bac878`; common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`; recipe inputs, not reproduced running kernel |
| Reference stored / live DT | P-ID matched stored b4g entry `4a3e643d1c911af25299f9cf85ecc3d1a15c946730832b2500b008dbb0f27533`; live FDT `ab0b6116ea385f5f5a866f89e698b71d38f4a522aca371b3e9621563008856bb` |

Initial source hashes are in private `source-manifest.json`; continuation's
46 K22/D22/C22 blobs, immutable URLs and Git blob identities are in
`allocator/manifest.json`; 24 further attribution sources are in
`attribution/manifest.json`; four config/module-layout sources are in
`config-artifact/manifest.json`. K22's truncated recursive root response was rejected;
complete subtrees were checked against its pinned root. Source inspection
uses the clean S checkout; candidate assertions use P-ID's reconstructed
`closeout/candidate-source/`, not an assumed patched `linux/` checkout.

## Six CPUs and firmware interface

Candidate DTB describes A53 MPIDRs `0`, `1` and A73 MPIDRs `0x100`–`0x103`,
all using `enable-method = "psci"`. `/psci` selects `arm,psci-1.0`, `smc`.
R22 previously reported CPUs `0-5` online and PSCI 0.2 in its DT. DT version
strings are not negotiated firmware versions or proof of successful mainline
secondary bring-up. Reuse `drivers/firmware/psci/psci.c` and
`arch/arm64/kernel/psci.c`; do not replace them or copy scheduler capacity hints
as measured performance. CPU OPPs/supplies are absent from this candidate;
P-POWER owns their restoration, P-PM owns idle/suspend/off semantics.

## RAM layers: effective extent and aggregate total resolved

All intervals below are half-open. Linux `/proc/meminfo` labels KiB as `kB`.

| Retained reference fact | Value |
| --- | --- |
| Live `/memory@00000000/reg` | `[0, 0xed000000)`, 3792 MiB |
| Stored and live `linux,usable-memory` | `[0, 0xf5000000)`, 3920 MiB |
| Observed MemTotal | 3,873,504 KiB = 3782.71875 MiB |
| Difference between DT sizes | 128 MiB |
| `reg` size minus MemTotal | 9,504 KiB |
| `linux,usable-memory` size minus MemTotal | 140,576 KiB = 137.28125 MiB |

**S's `drivers/of/fdt.c:early_init_dt_scan_memory()` chooses
`linux,usable-memory` first and falls back to `reg` only when absent.** It does
not intersect the two properties. Thus copying the reference node into S would
not make the smaller `reg` size its limit. Neither value is a proven physical
DRAM capacity or a safe mainline target. Continuation independently verified
**the same precedence in K22** (`drivers/of/fdt.c:1110–1153`). It establishes
recipe-source behavior, not running-binary identity. ARM64 `mem=`, chosen
`linux,usable-memory-range`, alignment and address limits can subsequently
restrict the extent. New cached evidence reports no chosen usable-memory-range,
retains no accepted `mem=`/`cma=` override, and maps RAM through `0xf5000000`.

P-ID's stored/live comparison narrows observed transformations: `reg` was added,
secmon size/allocation window changed from 3 to 4 MiB, two FDT reserve-map
entries appeared, and chosen bootargs/initrd changed. It does not identify the
binary responsible. The reserve entries are `0x1ffea000 + 0x13000` and
`0x7f0ef000 + 0x710b3a`. New numeric chosen metadata matches the second entry
exactly to initrd start/end; a cached log records 7,232 KiB initrd freed. The
first entry's ownership/lifetime remains unqualified. Do not count either twice
or treat the whole initrd entry as a permanent MemTotal deduction.

S's `fs/proc/meminfo.c` obtains `si_meminfo().totalram`, implemented using
`totalram_pages()` in `mm/show_mem.c`. `arch/arm64/mm/init.c` reserves kernel
and early allocations; `drivers/of/fdt.c` processes the reserve map separately
from reserved-memory nodes. `of_reserved_mem.c` treats `no-map` differently
from ordinary reservation. `kernel/dma/contiguous.c` requires `reusable` and
rejects `no-map` for CMA; a `cma=` argument can override the DT default.
`mm/cma.c` activates CMA pageblocks for allocator use. Therefore summing DT
pool sizes and subtracting them from a DT RAM size is **not** MemTotal accounting.
Resolved allocations, boot-time exclusions and later frees are needed.

The approved cached boot records below now explain the 140,576 KiB residual
as initial non-CMA reservations minus observed later frees. They do not identify
every early allocation's owner. The 9,504 KiB smaller-property residual is not
kernel overhead, and the 128 MiB property difference is not a secure carveout.

## Candidate fixed ranges and CMA

| Description | Exact candidate interval or policy | Disposition |
| --- | --- | --- |
| BL31 label | `[0x05000000, 0x05300000)`, 3 MiB, `no-map` | Inherited S, not identified installed BL31 size |
| BL32 label | `[0x05300000, 0x07300000)`, 32 MiB, `no-map` | Adjacent to BL31; BL32 presence/size unqualified |
| Default CMA | Dynamic 256 MiB, 4 MiB alignment, reusable shared DMA pool | No fixed base; not config's 32 MiB fallback and not secure storage |
| RAM node | Absent | Loader must supply a qualified memory description; no 1 GiB W400 fallback or guessed 4 GiB |

The live secmon window `[0x05000000, 0x05400000)` intersects the candidate's
BL32-labelled interval by **1 MiB**, but lies inside the combined 35 MiB
no-map span. Enlarging BL31 alone to 4 MiB creates overlapping descriptions.
Neither that enlargement nor deleting/shrinking/moving BL32 is justified.
Containment alone cannot establish all firmware-required reservations.

The candidate has exactly these three reserved-memory children and no explicit
DT `memory-region` consumer of them in P-ID's inventory. Generic OF reservation
processing still protects fixed ranges without a consumer phandle; default CMA
is selected by allocator policy. The enabled secure-monitor driver obtains
shared-buffer addresses via SMC rather than these DT phandles. P-ID's
secure-monitor/SoC-info/thermal effect audit remains applicable; disabled efuse
is not proof all secure calls or mappings disappear. No secure contents may be
probed or dumped to settle this contract.

## Reference reservation and consumer ledger

This covers all **18 reservation-node names** in retained platform collection
and the corresponding D22 declarations. It is not proof of every runtime
allocation or consumer. W400 source below means D22
`g12b_a311d_w400_linux.dts`; common means D22 `mesong12b.dtsi`.
Retained `live-selected.txt` misdecoded some zero/printable binary cells;
use source values explicitly labelled below, not those strings as numbers.
`live-detail.txt` supplies the corrected RAM/secmon numeric values.

| Node under `/reserved-memory` | Description / source consumer evidence | Open accounting boundary |
| --- | --- | --- |
| `linux,dmc_monitor` | Fixed `[0,0x80000)`; D22 `dmc_monitor.c:813–851` looks up phandle and programs monitoring bounds | `dmc_clear_reserved_memory()` resets monitor state, not a RAM free; actual binding/firmware necessity unresolved |
| `linux,defendkey` | Fixed `[0x04e00000,0x04f00000)`; D22 `defendkey.c:370–394` looks up descriptor and checks requested size | Generic reservation does not depend on driver binding; secure-service lifetime/requirement unresolved |
| `linux,iotrace` | Fixed `[0x04f00000,0x05000000)`; D22 `aml_iotrace.c:248–287,1183–1225` finds exact DT path, maps trace buffers only after `ramoops_io_en` gate | Disabled tracing does not itself release generic fixed reservation; actual boot setting unknown |
| `linux,secmon` | Live 4 MiB no-map window at `0x05000000`; nonreusable `shared-dma-pool` uses generic coherent setup, not CMA; D22 secmon looks up descriptor and gets shared buffers by SMC | AM6 source/stored entry requests 3 MiB; installed firmware contract unresolved; no secure contents inspected |
| `ramoops@0x07400000` | Fixed `[0x07400000,0x07500000)`; K22 `drivers/of/platform.c:512–542` populates reserved-memory ramoops; `fs/pstore/ram.c` consumes resource | Actual reservation/binding and handover requirement unknown; no persistent-log payload read |
| `linux,meson-fb` | Reusable 8 MiB in `[0x3e800000,0x3f000000)`; D22 `osd_fb.c:5755–5805` attaches CMA and requests logo pages; `mem_free_work()` releases them | Pool initialization observed below; requested logo size, binding, buffer allocation/release unknown; release is not removal of whole pool |
| `linux,ion-dev` | Reusable 64 MiB; D22 ION scans CMA names, allocates through `ion_cma_ops`; `no-kernel-map` is not generic `no-map` | CMA initialization observed below; ION registration/buffer use unknown; inspected ION maps/zeroes allocated pages |
| `linux,ion-fb` | Source size zero, reusable; K22 CMA setup rejects zero before adding area; coherent setup rejects reusable | No heap from unchanged zero-size declaration through this path; other heaps remain usable |
| `heap-gfx` | Reusable 88 MiB after override; D22 `amlogic_heap_cma.c:663–710` discovers CMA by name and registers DMA heap without phandle | CMA initialization now observed below; heap registration/buffer use unproven; scan ignores heap-add error |
| `heap-fb` | Reusable 272 MiB after override; same name-scan registration and CMA allocation/release path | Capacity is not startup allocation or MemTotal deduction |
| `linux,codec_mm_cma` | Reusable 432 MiB after override; codec_mm attaches CMA; ION also exposes codec allocator through name scan | CMA base now observed below; manager can use CMA, system pages and subpools; actual buffer paths/use unresolved |
| `linux,codec_mm_reserved` | Source size zero; codec_mm installs ops explicitly at probe and copies descriptor; creates carveout gen_pool only for positive size | Zero carveout does not disable separate CMA/system allocation paths |
| `linux,ppmgr` | Zero-size nonreusable shared pool can reach coherent setup, but device attachment rejects zero; vendor `amlogic, idev-mem` callback does not match declaration | PPMGR contains codec_mm fallback, but probe returns attachment error; source does not prove successful fallback/binding |
| `linux,di_cma` | Neither size nor reg: K22 scanner never saves this region. W400 DI `flag_cma=4`; D22 DI paths use codec_mm and can select 40 MiB planning size | Planning size is not dedicated reservation or measured use; actual DI selection/allocations unresolved |
| `linux,vdin1_cma` | Reusable 20 MiB; D22 `vdin_drv.c:6359–6373` attaches reservation; `vdin_canvas.c` supports device-CMA and codec_mm allocation/release paths | Actual capture configuration/allocation unknown; generic source not board capture proof |
| `linux,galcore` | Reusable 16 MiB after override; generic CMA initialization independent of consumer binding | No galcore implementation in complete D22 tree; external consumer/use unresolved, not Mali/Panfrost proof |
| `linux,isp_cma` | Reusable 84 MiB; generic CMA initialization independent of consumer binding | ISP body not located in complete D22 path inventory; external source/use unresolved, not board camera proof |
| `linux,adapt_cma` | Source size 4 MiB, reusable; generic CMA initialization independent of consumer binding | Boot record now confirms 4 MiB; adapter body not located in complete D22 path inventory; external consumer/use unresolved |

These names do not authorize importing vendor pools or their private APIs.
M-GPU, M-DECODE, M-DI and M-ENC retain their own buffer/API/capability obligations;
no speculative camera/NPU capability or new driver is inferred from generic DTS.
Fixed addresses and dynamic allocation windows are descriptions, not memory reads.

## Continuation: allocator paths now resolved

All source coordinates below refer to the pinned **recipe inputs**, not a
reproduced R22 executable. C22 `projects/Amlogic-ce/packages/linux/package.mk`
copies D22 into K22; its inspected preparation hooks do not apply D22's
`auto_patch/` directory. Patch-file presence is not evidence of application.
The retained config requests 4 KiB pages, CMA, vendor CMA, 12 CMA slots,
coherent reserved pools, built-in media/ION/vendor DMA heaps and an 8 MiB
fallback default CMA. It is not the recovered running config.

### Reservation, registration and allocation are separate

- K22 `drivers/of/fdt.c:512–550,602–607` saves a dynamic node only when
  `reg` is absent **and `size` exists**. Missing size/reg DI therefore has no
  generic reservation descriptor. A present zero size instead reaches dynamic
  allocation. `mm/memblock.c` can return a nonzero address for a zero-byte
  request without reserving bytes; zero is not uniformly skipped by OF.
- `drivers/of/of_reserved_mem.c:178–206,264–313` tries matching callbacks until
  one succeeds. A failed callback does not necessarily remove the reservation:
  `-ENOENT` preserves it; other final errors clear NOMAP or free the ordinary
  reservation. Overlap checks log rather than reject; a saved descriptor is
  not proof of successful reservation or attachment.
- `kernel/dma/contiguous.c:402–447` requires reusable and rejects no-map;
  `mm/cma.c:198–236` rejects zero size. The other `shared-dma-pool` callback,
  `kernel/dma/coherent.c:364–403`, rejects reusable but accepts nonreusable
  ARM64 regions. Thus secmon's no-map pool is **not CMA**, and the zero-size
  PPMGR declaration must not be analyzed using its nonmatching vendor callback.
  Coherent device attachment subsequently rejects zero size (`:38–47,337–349`).
- D22 `drivers/media/media_main.c:37,70–74` invokes codec_mm, ION and vendor
  heap initializers, with config guards in `media_main.h` and Makefiles.
  `common/dma-buf-heaps/amlogic_heap_cma.c` scans `heap-gfx`/`heap-fb` names;
  `common/ion_dev/dev_ion.c` scans `codec_mm_cma`/`ion-dev`/`ion-fb` names.
  Registration is bookkeeping, not allocation of every page in each pool.
  Buffer callbacks call CMA or codec_mm, with corresponding release paths.
- `common/codec_mm/codec_mm.c:4227–4266,4316–4381,4471–4495` manually installs
  reserved-carveout ops as well as attaching CMA. Its positive-size gen_pool
  guard (`:3242–3272`) leaves zero carveout unused while other allocation
  classes remain. DI mode 4 reaches codec_mm with CMA-first policy, not an
  invented missing-size DI pool (`deinterlace/deinterlace.c:2040–2137,8722–8764`;
  `di_multi/di_sys.c:180–270,431–477`).

### Why CMA cannot explain the residual by subtraction

K22 `mm/cma.c:115–184` activates reserved CMA pageblocks.
`mm/page_alloc.c:2393–2420` clears their reserved state, frees them into buddy
and calls `adjust_managed_page_count()`, which updates `totalram_pages()`
(`:8643–8651`). Activation failure also returns pages through
`free_reserved_page()` (`include/linux/mm.h:2498–2503`). Later buffer allocation
changes free/used pages, not automatically MemTotal.

The nine positive reusable pool requests in the ledger total **988 MiB** before
any separate default pool. This is a source-request sum, **not measured CmaTotal,
not allocated bytes, and not 988 MiB to subtract from RAM**. Global `cma=` can
override the default, not every named pool. Reservation/activation failures and
runtime config can change what exists.

`arch/arm64/mm/init.c` and `mm/memblock.c` establish the managed-page map after
kernel/initrd/early reservations, NOMAP exclusions and later frees.
`mm/page_alloc.c:6282–6292` sets `si_meminfo.totalram` from `totalram_pages()`
then calls Android's `si_meminfo` hook; any active hook must also be accounted
for. No registration for that hook was found in the three inspected D22
`memory_ext/{memory.c,mem_debug.c,aml_cma.c}` files; this is not a whole-stack
absence proof. `fs/proc/meminfo.c` prints the resulting count in KiB.

The original platform/P-ID artifacts lacked boot allocation records and CMA
totals. The approved continuation below supplies these without exporting full
logs, raw bootargs/DT/config, IDs or memory contents.

## Approved cached evidence: reference total reconciled

Approval `linux-ugoos-am6b-lew` allowed one strict SSH attempt; it exited 1 with
only a redacted `ValueError`. No memory evidence was returned. That grant was
consumed. Separate approval `linux-ugoos-am6b-6r5` authorized the revised collector
with safe fixed failure reasons and plain `dmesg`; its one attempt exited 0 in
0.424 s, returning 5,587 bytes. The first failure's exact cause is not established
by the successful revision. Both used hash-bound target/collector checks, existing
known-host verification, identity/read-only-mount preflight and bounded reads.
No reboot or new allocation test occurred.

Private `allocator/collection-next.json` SHA-256:
`6fa20e6aeb1e24ec212b9a439b0da09d40a4323af3d86b143f432db637f193ef`.
`collection-next-execution.json` records the collector and approval identity;
`reconciliation.json` records reproducible arithmetic. These are cached reference
observations, not mainline boot acceptance or source-to-binary reproduction.

| Accounting layer | KiB |
| --- | ---: |
| Boot memory summary total (3920 MiB) | 4,014,080 |
| Boot available | 2,844,448 |
| Boot non-CMA reserved | 149,728 |
| Boot CMA reserved; current CmaTotal (996 MiB) | 1,019,904 |
| Later logged initrd free | 7,232 |
| Later logged unused-kernel-memory free | 1,920 |
| Current MemTotal, matching original observation | 3,873,504 |

These identities hold exactly:

```text
4,014,080 = 2,844,448 + 149,728 + 1,019,904
3,873,504 = 2,844,448 + 1,019,904 + 7,232 + 1,920
  140,576 =   149,728 - 7,232 - 1,920
```

This explains why subtracting the vendor CMA capacities from RAM was wrong.
The log's boot summary also reports code 21,248, rwdata 5,278, rodata 9,488,
init 1,920 and bss 1,848 KiB. Those are components/descriptions, **not additional
terms to subtract from the already aggregated reserved count**. Current Slab,
PageTables, CmaFree and MemFree are usage, not new MemTotal deductions.

### Observed pool initialization

The cached initialization records match all nine positive reusable requests;
the separate default reservation makes 996 MiB. Half-open intervals:

| CMA pool | Base → end | MiB |
| --- | --- | ---: |
| `linux,meson-fb` | `0x3e800000 → 0x3f000000` | 8 |
| Default (`cma: Reserved` record) | `0xb2c00000 → 0xb3400000` | 8 |
| `linux,vdin1_cma` | `0xb7c00000 → 0xb9000000` | 20 |
| `linux,codec_mm_cma` | `0xb9000000 → 0xd4000000` | 432 |
| `heap-fb` | `0xd4000000 → 0xe5000000` | 272 |
| `heap-gfx` | `0xe5000000 → 0xea800000` | 88 |
| `linux,ion-dev` | `0xea800000 → 0xee800000` | 64 |
| `linux,isp_cma` | `0xee800000 → 0xf3c00000` | 84 |
| `linux,adapt_cma` | `0xf3c00000 → 0xf4000000` | 4 |
| `linux,galcore` | `0xf4000000 → 0xf5000000` | 16 |

No captured activation-failure record names these pools; source-size sums and
reported CmaTotal agree. This does not prove heap/device binding, current buffer
ownership or camera/NPU capability. Zero-size PPMGR and codec carveout records
appear at `0xd4000000` and `0xb9000000` respectively: zero-length descriptors,
not extra occupied intervals. No dedicated DI or ion-fb initialization record
was captured. DMC, defendkey, iotrace and secmon records match their ledger
ranges; resource map includes the ramoops address window without proving binding.

### Extent, initrd and resource-map limits

`/proc/iomem` describes System RAM `[0,0x05000000)` and
`[0x05400000,0xf5000000)`, with the intervening 4 MiB labelled reserved.
Thus actual reference resource extent reaches the larger usable-memory endpoint,
not the smaller `reg` endpoint. That is not permission to give mainline the
same range without qualifying installed firmware and loader fixups.

Chosen initrd is `[0x7f0ef000,0x7f7ffb3a)`, exactly the second FDT reserve entry.
Its whole-page interior is 7,232 KiB, matching the logged free; the outward-rounded
resource window is 7,236 KiB. K22 `free_reserved_area()` rounds inward, whereas
`arch/arm64/kernel/setup.c:277–306` rounds reserved resources outward. Resource
labels also retain CMA/reservation history: they are not a fresh buddy-page map.

The collector omits 41 nonallowlisted resource lines and loses indentation;
interval-union checks therefore deduplicate rather than sum nested labels.
The non-System-RAM labelled interval union is 1,169,644 KiB, **12 KiB more** than
boot reserved plus CMA. The separately approved attribution below now identifies
those exact pages; it does not assign every early reservation an owner.
`/proc/config.gz` was absent. Recipe `CONFIG_IKCONFIG=m` means absence of this
file does not establish absent config support; no module was loaded.

### Exact 12 KiB attribution and early-allocation limits

Approval `linux-ugoos-am6b-1vo` authorized one further cached-metadata attempt:
exit 0, 0.836 s, 5,871 bytes. It retained only offsets of 13 named kernel symbols,
numeric lists from already-mounted memblock debugfs, selected counters/resources
and typed allocator log records. No memory contents or full symbol/log output.
Exact script, bounds, review and evidence are in private `attribution/README.md`.
That grant was consumed; later config-artifact attempts are recorded below.

Runtime offsets anchored to the observed Kernel code start identify
`init_pg_dir..init_pg_end` as **`[0x04707000,0x0470a000)`**. These exact three
pages are absent from memblock reservations but included in the Kernel data
resource. K22 `arch/arm64/mm/mmu.c:838–853` frees this precise symbol interval
before memory accounting; `setup.c` retains broad linker-section resource
labels. Thus the 12 KiB attribution is an interval match, not a size guess.

| Observed/reconstructed layer | KiB |
| --- | ---: |
| Outward-page-rounded current memblock reserved union | 1,162,396 |
| Plus former initrd reservation envelope | 7,236 |
| Reconstructed boot reserved + CMA | 1,169,632 |
| Stale kernel resource coverage of freed initial page tables | 12 |
| Non-System-RAM resource-label union | 1,169,644 |

The only resource-minus-rounded-memblock intervals are the identified page-table
hole and initrd envelope; reverse difference is empty. Initrd's 7,236 KiB
reservation versus 7,232 KiB free leaves a **4 KiB accounting tail**, despite
its whole descriptor disappearing from memblock. The 1,920 KiB init-memory
release likewise does not remove all historical resource/reservation labels.
Neither map is current buddy ownership. Kernel envelope minus initial tables
is 39,924 KiB, including that later-freed init memory.

New boot records identify dentry hash 4,096 KiB, inode hash 2,048 KiB, page trace
7,840 KiB and per-CPU payload 120 KiB per unit. They omit owner addresses and
per-CPU unit mapping. A 720 KiB reservation matches six such units; matching
size is not independent mapping proof. Fixed DMC/defendkey/iotrace/secmon/ramoops
windows total 7,680 KiB; their reservation does not establish firmware necessity.
The raw `[0x1ffea000,0x1fffd080)` reservation is 77,952 bytes, matching retained
live FDT size and containing its 76 KiB reserve-map entry. It rounds to 80 KiB;
K22 explicitly reserves its FDT blob. This association does not identify the
loader that created the entry or prove its required lifetime.

After kernel/fixed/FDT-associated/initrd terms, 94,808 KiB remains in early
reservations. The named allocator sizes plus six per-CPU units would account
for 14,704 KiB, leaving 80,104 KiB. Recipe-based hypotheses further predict
8,192 KiB stack-depot table and 63,488 KiB sparse memmap backing, leaving
**8,424 KiB conditionally unassigned**. Do not label that remainder page tables,
firmware or a new carveout. These estimates still do not establish physical allocation addresses or reproduce
the running binary. Recipe PAGE_OWNER selects STACKDEPOT despite its input marking
STACKDEPOT unset; the installed-artifact evidence below now resolves that config
contradiction. Runtime `stack_depot_init` symbol and absent disable override support
the path, not its exact owner interval. Only interval accounting, not complete
owner attribution, closes.

### Installed config artifact, without module loading

Approval `linux-ugoos-am6b-1qd` permitted one fixed module-file read. It stopped
with redacted `OSError`, returning no config facts. Pinned C22
`kernel-overlays-setup` then established that normal module files are symlinks;
the original error's exact cause remains unproved. Separate approval
`linux-ugoos-am6b-djf` allowed only the exact system-base symlink target. One
attempt succeeded: 0.390 s, 1,560 bytes; both grants consumed, no retries.

The observed link points to the installed base `configs.ko`. The collector read
54,080 bytes as regular-file data, checked its basic ELF/vermagic/embedded-config
format, and extracted only 30 allowlisted flags from 218,163 decompressed bytes.
No module was loaded or executed; full module/config bytes stayed on target.
Private `config-artifact/README.md`, `collection-next.json` and execution records
bind exact paths, scripts, hashes and limits.

Installed config confirms STACKDEPOT=y, STACK_HASH_ORDER=20, MEMCG=y, NUMA=n,
64-bit ARM64 with 4 KiB pages, aligned struct page and sparse vmemmap, plus
non-inline built-in page trace. CPU possible is `0-5`. These observations support
the source-derived 8,192 KiB stack-depot, 63,488 KiB sparse-memmap and six-unit
720 KiB per-CPU estimates above. They improve on recipe-only evidence but are
**installed-artifact correspondence, not running-binary attestation or direct
allocation-owner addresses**. The conditional 8,424 KiB remainder stays
unassigned; firmware requirements are not inferred from it.

## Installed copies and packaged DT evidence

Separate approval `3t7` captured the two read-only eMMC hardware boot areas,
4 MiB each, once. Both copies are identical; only eight bytes in their first
512-byte sector differ from the earlier user-area capture. Every byte after
that sector matches. This identifies stored-copy relationships, not the executed
copy or internal stages. All acquisition grants are consumed.

The user supplied local `AM6_0.5.4n2.7z`, `AM6_0.4.2.7z` and
`AM6_dce_0.4.2.7z`; continuation also located `AM6_0.5.4n.7z` in the same Downloads
directory. Bounded offline inspection verified each Amlogic v2 container CRC
and the named bootloader/DTB item SHA1 records. The **entire 1,471,856-byte
0.5.4n bootloader payload matches all three stored captures at offset 512**;
all bytes after that payload in each 4 MiB capture are zero. Offset-zero and
changed-byte controls reject. The three other reference payloads do not match.
The 0.5.4n image was processed in bounded RAM, retaining only verified named
items rather than another full image; the existing 5 GiB retained-data cap holds.

This closes the reference-to-stored-payload match, not publisher authentication,
whole installed Android release, executed copy or internal stage identity.
Integrity checks are not publisher signatures; equal regions are not stage labels.

Reusing P-ID's bounded gzip/AML wrapper parser selects exactly
`g12b_AM6b_b4g` in each package. All four selected DTs have the following
memory/reservation descriptions; numeric phandles were resolved to node paths
rather than compared across files:

| Packaged description | Observed declaration | Limit |
| --- | --- | --- |
| RAM | `linux,usable-memory = [0, 0xf5000000)`, 3920 MiB; `reg` absent | Root uses one address/size cell; not a safe mainline target |
| `linux,secmon` | 4 MiB allocation window `[0x05000000, 0x05400000)`, 4 MiB alignment, reusable `shared-dma-pool`, **no `no-map`** | Same dimensions as retained boot allocation, different policy from CoreELEC live `no-map` |
| `linux,secos` | `[0x05300000, 0x07300000)`, `no-map`, literal status `"disable"` | Inactive declaration is not proof installed BL32 is absent or removable |
| Secmon consumer | `reserve_mem_size = 3 MiB`, `clear_range = [0x05100000, 0x05300000)`; references `linux,secmon` | Consumer fields are not firmware-reported ownership or observed allocation |
| PSCI | `arm,psci-0.2`, `smc` | Description, not a negotiated firmware version |

The checker explicitly validates the reference trees' one-cell layout and
compares dimensions with retained **numeric boot-log records**. It does not
infer live root cell widths from the older four-cell property snapshots, which
did not record those widths. CoreELEC's stored 3 MiB/no-map → live 4 MiB/no-map
transformation remains separate evidence; the package DTs do not identify its
writer. The inspected D22 secmon source leaves `USE_CMA` commented out locally,
with allocation/MMU-clear paths conditional on it; D22 is not established as
the Android packages' kernel implementation.

Thus 3920 MiB and the 4 MiB monitor window now have cross-package corroboration,
but copying Android `reusable` flags, shrinking/removing BL32, or enlarging BL31
alone remains unjustified. A bounded public-source fixup search returned no
attributable match; it does not establish absence of source elsewhere.
Private evidence: `boot-areas/README.md`, `reference-package/LOCAL-RESULTS.md`,
`reference-package/packaged-dt/summary-resolved.json` and the read-only
`reference-package/check-references.py` provenance check.

## Rights, safety and remaining work

S/D22 DTS notices retain `(GPL-2.0+ OR MIT)` and authors; inspected kernel files
retain their own licenses. No vendor implementation is copied into the kernel;
firmware artifacts remain private.
Kernel/source licenses do not grant firmware redistribution rights. Loader and
secure-firmware identity/rights remain with P-LOADER `drd.77`. Unit identifiers,
raw bootargs, calibration and secure contents stay private.

A bounded primary-vendor metadata search verified the [AM6-family 0.5.4 release
page](https://ugoos.com/stable-firmware-version-0-5-4-for-x2-x3-am6-families-available)
and [product download index](https://ugoos.com/downloads). Neither inspected page
binds the retained bootloader bytes to a loader/stage version or secure-memory
contract. Whole installed stock release remains unknown; public availability
is not installed provenance. The browser acquisition attempt retained no archive;
later local inputs supplied the exact stored-payload match above, not a
whole-system installed-version match. This limited search is not proof that no
authoritative contract exists elsewhere.

Before completing this offline package:

1. Use the verified K22/D22 paths above to interpret actual allocation evidence.
   Resolve remaining external galcore/ISP/adapter consumer sources if those
   consumers are present; generic pool setup alone does not establish use.
   Distinguish exact running config/hooks and builder transformations from recipes.
2. Preserve aggregate and exact interval reconciliation above. Resolve detailed
   early-allocation ownership without promoting recipe estimates to runtime
   facts. Installed config metadata now supports the estimates, but allocation-owner
   addresses and source-to-running-binary equivalence remain missing. Repeated
   arithmetic cannot supply them. No speculative new board read or module load
   is selected; all cached/config and hardware-boot-area capture grants are consumed.
3. Coordinate P-LOADER `drd.77` to establish required secure ranges and handover
   fixups. Then choose a reviewed no-change or smallest board-specific change,
   with focused overlap/accounting checks and applicable build evidence.

No deeper implementation is selected; no implementation/build child or runtime
edge is added by this investigation. If qualification establishes a larger gap,
create exact implementation/build children before coding, blocking `drd.17` and the
baseline boot where relevant. Every added terminal validation leaf must directly
block `drd.7`. This packet remains open rather than closing on missing facts.
Existing `ocs.5` owns selected-image/DT serial boot evidence, and `drd.17` owns
P-MEM runtime acceptance after existing boot/RTC gates. No reverse runtime
prerequisite is added to offline work.

Runtime acceptance still needs six online CPUs and an explained serial RAM map.
A separately approved integrity test must use only an owned userspace allocation,
not physical-address access or a guessed free region. Freeze allocation/duration,
method, workload interference, thermal limits and stop conditions first with
P-POWER/P-THERM. No numeric stress budget is selected from incomplete evidence.

## Checks and reproducibility

From project root, using retained candidate and reconstructed source:

```sh
P=.pi/runs/linux-ugoos-am6b-drd.15/P-ID
PATH=/nix/store/52xxmh7wpswd3dwzvzpy6xng4rcacqg3-dtc-1.7.2/bin:$PATH \
  python3 -B tests/test-am6b-dts.py \
  "$P/build-evidence/meson-g12b-ugoos-am6b-plus.dtb" \
  "$P/closeout/candidate-source"
```

Historical `check-memory.py` and `check-negative.py` invoke Git; do not rerun
them under the current no-Git workflow. The former also rewrites historical
accounting output; current continuation checks below supersede its status.

Initial checkpoint results: candidate assertions pass; 14 S source files and
seven D22 blobs verify; RAM arithmetic and secure-range intersection checks pass. Ten synthetic
DTBs independently alter MPIDR, PSCI method, BL31 size, BL32 no-map, CMA no-map,
add an unexpected pool, or disable BL31, BL32, CMA or a CPU. The prior test accepts
each defect; the extended test rejects each. Original DTB remains hash-identical.
Independent review caught missing reservation-status assertions; a failing
regression reproduced that omission before repair. Private logs/manifests record
commands, expectations and outcomes. New test bytes are not retroactively part
of P-ID's historical build inputs.

Continuation check:

```sh
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/allocator/check-allocator.py
```

This verifies 46 fetched source blobs against pinned tree identities and SHA-256,
checks source anchors and arithmetic, and tests the blob-integrity predicate
against a known blob and a changed byte. It is not a compiled allocator test.
Two read-only peer traces supplied leads; parent source inspection additionally
resolved coherent-pool callback precedence, initialization glue and DI fallback.
Private `allocator/README.md` records evidence limits and collection failures.
No kernel or tracked test code changed in this continuation. Private collector
checks cover typed records, privacy, fixed safe error reasons and identity
fail-closed behavior. Independent review found dropped activation failures and
free-kind labels; reproduced regressions pass after repair. A failed first
collection exposed over-redacted failure diagnostics; a new grant authorized
the revised collector, not a retry under consumed authority.

```sh
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/allocator/test-collect-memory.py
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/allocator/check-collection.py
```

The latter checks exact accounting, interval non-overlap, nine pools plus default,
RAM extent, initrd correspondence and source/approval binding. Interval-union
self-checks cover nesting/duplicates/adjacency; altered MemTotal/CmaTotal fixtures
are rejected. Source/candidate assertions and offline Nix checks passed before
the source-trace commit; final continuation checks are retained separately.
Independent read-only arithmetic/source review returned no findings.

Attribution checks:

```sh
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/attribution/test-collect.py
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/attribution/test-attribution.py
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/attribution/check-attribution.py
```

These pass 24 additional source identities, exact symbol/map/boot correspondence,
four altered-evidence negatives and synthetic privacy/identity/output-cap checks.
Collector review found a missing huge-vmalloc log format and newline cap defect;
both reproduced before repair. Independent source/interval assessment confirmed
the 12 KiB result and rejected unconditional stack-depot/memmap owner claims.
Earlier allocator reconciliation retains its historical unresolved wording;
`attribution/reconciliation.json` supersedes that status, not its input evidence.

Config-artifact checks:

```sh
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/config-artifact/test-config.py
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/config-artifact/check-config.py
```

Synthetic checks cover bounded decompression, basic ELF/vermagic/marker validation,
privacy, fixed-base/custom-target behavior and unchanged identity preflight.
Two review findings were repaired: incomplete ELF header gate and an oversize
fixture rejected before exercising decompression. Overlay revision review found
no findings. Source/installed-config estimate checks reject altered stack-depot
and sparse-vmemmap flags; they do not execute those allocators.

Reference-image/DT checks (offline, no extraction overwrite):

```sh
R=.pi/runs/linux-ugoos-am6b-drd.16/P-MEM/reference-package
python3 -I -B "$R/test-image.py"
python3 -I -B "$R/test-dt.py"
python3 -I -B "$R/test-local-n.py"
python3 -I -B "$R/check-references.py"
```

These verify all four local archive/image identities, container CRC/ranges,
named boot-item SHA1s, complete source-image → selected DT → saved-summary
provenance and boot-record comparisons. Synthetic tests reject stale metadata,
wrong board IDs, malformed wrappers, unexpected partitions and oversized DTBs.
Review exposed missing persisted-summary verification and an untested cross-cell
comparison claim; the provenance check and explicit boot-scalar comparison now
address those gaps. No live-width inference was added. The macOS-local RAM reader
requires 8 GiB free, caps the image at 2 GiB and extraction at 600 seconds;
synthetic short/long/invalid archive and memory-admission failures reject.

Skipped effects: no memory stress, firmware load/execution, module load, VM startup,
new build/schema, kernel edit, deployment or push. Five cached/config SSH attempts
and one separately approved 8 MiB hardware-boot-area capture occurred; references
were subsequently provided locally. No new target access in the packaged-DT phase.
Changes remain uncommitted under current no-Git workflow. Detailed allocation
ownership and secure-firmware qualification remain the completion limit.
