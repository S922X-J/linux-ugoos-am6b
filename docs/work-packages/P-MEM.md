# P-MEM — CPU and reservation accounting

**Work:** `linux-ugoos-am6b-drd.16` · **Date:** 2026-10-16
**Status:** partial offline packet; accounting and firmware qualification remain open.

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
installed firmware's requirements and reference MemTotal are not yet explained.

| Layer | Identity / evidence limit |
| --- | --- |
| Stable S | v7.2.11, `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea`; selected by B-STABLE, not refreshed here |
| Candidate | S plus `patches/linux/0001-arm64-dts-amlogic-add-ugoos-am6b-plus.patch`, SHA-256 `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d` |
| Candidate DTB | `221fe6547322157d97123ceb53ea55b935b17a07483b05261c7f80648963b5bc`; retained P-ID build, freshly property-checked here |
| Config | `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340`; ARM64 defconfig, not a frozen boot policy |
| Prior build | P-ID two matching DTB/config manifests and schema checks; B-STABLE Image/modules. No compilation or schema rerun in this packet |
| Reference R22 | CoreELEC 22.0-Piers_rc1 / Linux 5.15.196; retained passive observations, not a fresh collection |
| K22 / D22 | Kernel `968a93c28223f72ff94e706eabb0277292bac878`; common_drivers `4dbe1c27ae176fde4c1cbef7506618fd7f62b976`; recipe inputs, not reproduced running kernel |
| Reference stored / live DT | P-ID matched stored b4g entry `4a3e643d1c911af25299f9cf85ecc3d1a15c946730832b2500b008dbb0f27533`; live FDT `ab0b6116ea385f5f5a866f89e698b71d38f4a522aca371b3e9621563008856bb` |

Initial source hashes are in private `source-manifest.json`; continuation's
45 K22/D22/C22 blobs, immutable URLs and Git blob identities are in
`allocator/manifest.json`. K22's truncated recursive root response was rejected;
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

## RAM layers: newly resolved precedence, unresolved total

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
restrict the extent; retained observations do not resolve those inputs.

P-ID's stored/live comparison narrows observed transformations: `reg` was added,
secmon size/allocation window changed from 3 to 4 MiB, two FDT reserve-map
entries appeared, and chosen bootargs/initrd changed. It does not identify the
binary responsible. The reserve entries are `0x1ffea000 + 0x13000` and
`0x7f0ef000 + 0x710b3a`. Their purpose/lifetime and relation to initrd/FDT storage
are not established by addresses alone; do not count them twice or treat both
as permanent MemTotal deductions.

S's `fs/proc/meminfo.c` obtains `si_meminfo().totalram`, implemented using
`totalram_pages()` in `mm/show_mem.c`. `arch/arm64/mm/init.c` reserves kernel
and early allocations; `drivers/of/fdt.c` processes the reserve map separately
from reserved-memory nodes. `of_reserved_mem.c` treats `no-map` differently
from ordinary reservation. `kernel/dma/contiguous.c` requires `reusable` and
rejects `no-map` for CMA; a `cma=` argument can override the DT default.
`mm/cma.c` activates CMA pageblocks for allocator use. Therefore summing DT
pool sizes and subtracting them from a DT RAM size is **not** MemTotal accounting.
Resolved allocations, boot-time exclusions and later frees are needed.

No retained kernel boot allocation log explains either residual above. The
continuation trace below resolves allocator mechanisms, not their executed
addresses, failures or frees. In particular, 9,504 KiB is arithmetic, not an
identified kernel overhead, and 128 MiB is not an identified secure carveout.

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
| `linux,meson-fb` | Reusable 8 MiB in `[0x3e800000,0x3f000000)`; D22 `osd_fb.c:5755–5805` attaches CMA and requests logo pages; `mem_free_work()` releases them | Requested logo size, binding, actual allocation/release unknown; CMA release is not removal of whole pool |
| `linux,ion-dev` | Reusable 64 MiB; D22 ION scans CMA names, allocates through `ion_cma_ops`; `no-kernel-map` is not generic `no-map` | Runtime registration/buffer use unknown; inspected ION code maps/zeroes allocated pages |
| `linux,ion-fb` | Source size zero, reusable; K22 CMA setup rejects zero before adding area; coherent setup rejects reusable | No heap from unchanged zero-size declaration through this path; other heaps remain usable |
| `heap-gfx` | Reusable 88 MiB after override; D22 `amlogic_heap_cma.c:663–710` discovers CMA by name and registers DMA heap without phandle | Actual setup/registration/allocation unknown; scan ignores heap-add error |
| `heap-fb` | Reusable 272 MiB after override; same name-scan registration and CMA allocation/release path | Capacity is not startup allocation or MemTotal deduction |
| `linux,codec_mm_cma` | Reusable 432 MiB after override; codec_mm attaches CMA; ION also exposes codec allocator through name scan | Manager can allocate from CMA, system pages and subpools; actual paths/base/use unresolved |
| `linux,codec_mm_reserved` | Source size zero; codec_mm installs ops explicitly at probe and copies descriptor; creates carveout gen_pool only for positive size | Zero carveout does not disable separate CMA/system allocation paths |
| `linux,ppmgr` | Zero-size nonreusable shared pool can reach coherent setup, but device attachment rejects zero; vendor `amlogic, idev-mem` callback does not match declaration | PPMGR contains codec_mm fallback, but probe returns attachment error; source does not prove successful fallback/binding |
| `linux,di_cma` | Neither size nor reg: K22 scanner never saves this region. W400 DI `flag_cma=4`; D22 DI paths use codec_mm and can select 40 MiB planning size | Planning size is not dedicated reservation or measured use; actual DI selection/allocations unresolved |
| `linux,vdin1_cma` | Reusable 20 MiB; D22 `vdin_drv.c:6359–6373` attaches reservation; `vdin_canvas.c` supports device-CMA and codec_mm allocation/release paths | Actual capture configuration/allocation unknown; generic source not board capture proof |
| `linux,galcore` | Reusable 16 MiB after override; generic CMA initialization independent of consumer binding | No galcore implementation in complete D22 tree; external consumer/use unresolved, not Mali/Panfrost proof |
| `linux,isp_cma` | Reusable 84 MiB; generic CMA initialization independent of consumer binding | ISP body not located in complete D22 path inventory; external source/use unresolved, not board camera proof |
| `linux,adapt_cma` | Source size 4 MiB, reusable; generic CMA initialization independent of consumer binding | Adapter body not located in complete D22 path inventory; live size was misdecoded; external consumer/use unresolved |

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

Retained platform evidence contains MemTotal, not a boot allocation log or
CmaTotal. P-ID's sanitized DT comparison redacts chosen values and records only
reserve-map addresses/sizes; it cannot settle initrd lifetime or effective
`mem=`/`cma=`. No full raw bootargs/DT are reconstructed. Next evidence must
resolve these inputs before assigning the **140,576 KiB** residual to kernel,
metadata, secure regions or other exclusions.

## Rights, safety and remaining work

S/D22 DTS notices retain `(GPL-2.0+ OR MIT)` and authors; inspected kernel files
retain their own licenses. No vendor implementation or payload is imported.
Kernel/source licenses do not grant firmware redistribution rights. Loader and
secure-firmware identity/rights remain with P-LOADER `drd.77`. Unit identifiers,
raw bootargs, calibration and secure contents stay private.

Before completing this offline package:

1. Use the verified K22/D22 paths above to interpret actual allocation evidence.
   Resolve remaining external galcore/ISP/adapter consumer sources if those
   consumers are present; generic pool setup alone does not establish use.
   Distinguish exact running config/hooks and builder transformations from recipes.
2. Separately approve bounded cached-metadata collection: memory-only boot-log
   records, meminfo/CMA totals, resource-map labels/ranges, selected config and
   memory command-line overrides. Retained artifacts do not contain enough data.
   Explain effective RAM extent, successful reservations/activation, metadata
   exclusions and later frees against MemTotal; no physical-memory reads.
3. Coordinate P-LOADER `drd.77` to establish required secure ranges and handover
   fixups. Then choose a reviewed no-change or smallest board-specific change,
   with focused overlap/accounting checks and applicable build evidence.

No deeper implementation is yet selected and no new child/edge is created in
this partial checkpoint. If qualification establishes a larger gap, create
exact implementation/build children before coding, blocking `drd.17` and the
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
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/check-memory.py
python3 -B .pi/runs/linux-ugoos-am6b-drd.16/P-MEM/check-negative.py
```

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

This verifies 45 fetched source blobs against pinned tree identities and SHA-256,
checks source anchors and arithmetic, and tests the blob-integrity predicate
against a known blob and a changed byte. It is not a compiled allocator test.
Two read-only peer traces supplied leads; parent source inspection additionally
resolved coherent-pool callback precedence, initialization glue and DI fallback.
Private `allocator/README.md` records evidence limits and collection failures.
No kernel or tracked test code changed in this continuation. Private proposed
`allocator/collect-memory.py` has synthetic privacy checks and reviewed fixes
for CMA-failure/free-kind attribution; it has **not run on the board**. Its exact
scope, target hashes, limits and stop conditions are in `allocator/README.md`;
new approval is required before execution.

Skipped effects: no board access, memory test, firmware acquisition/load, VM
startup, new build/schema, kernel edit, deployment or push. Public pinned source
fetches occurred. Exact accounting and firmware qualification—not absence of a
new driver—remain the completion limit.
