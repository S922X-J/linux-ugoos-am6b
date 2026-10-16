# P-MEM — CPU and reservation accounting

**Work:** `linux-ugoos-am6b-drd.16` · **Date:** 2026-10-16
**Status:** partial offline packet; accounting and firmware qualification remain open.

Contract: [packet rules](../non-dolby-work-packages.md),
[acceptance](../non-dolby-acceptance.md). Inputs: [platform evidence](../platform-evidence.md),
[B-FACTS](B-FACTS.md), [B-STABLE](B-STABLE.md), [P-ID](P-ID.md).
Only `bd show drd.15`, `bd show drd.16` and their referenced artifacts were
recovered; no earlier transcript or other Bead details were read.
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

Exact source hashes are in private `source-manifest.json`. Source inspection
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
DRAM capacity or a safe mainline target. This source result must not be silently
attributed to the unreviewed K22 scanner or the running binary.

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

No retained kernel boot allocation log or complete allocator/consumer trace
explains either residual above. In particular, 9,504 KiB is arithmetic, not an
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
| `linux,dmc_monitor` | Fixed `[0,0x80000)`; common `dmc_monitor` references `dmc_reserved` | Driver initialization, release and firmware necessity |
| `linux,defendkey` | Fixed `[0x04e00000,0x04f00000)`; common `defendkey` references it | Secure-service lifetime/requirement; never inspect contents |
| `linux,iotrace` | Fixed `[0x04f00000,0x05000000)`; own `amlogic, iotrace` compatible and trace-size properties | Reservation callback/consumer lifetime not traced |
| `linux,secmon` | Live 4 MiB no-map window at `0x05000000`; common `secmon` references it | AM6 source/stored entry requests 3 MiB; installed firmware contract unresolved |
| `ramoops@0x07400000` | Fixed `[0x07400000,0x07500000)`; self-described ramoops consumer | Whether actually reserved/bound and needed across handover |
| `linux,meson-fb` | Reusable 8 MiB in `[0x3e800000,0x3f000000)`; common `meson_fb` references `logo_reserved` | Consumer enablement, actual allocation and release |
| `linux,ion-dev` | Reusable 64 MiB; common `ion_dev` references it; source also says `no-kernel-map` | Vendor flag semantics and actual allocator use; not synonymous with `no-map` |
| `linux,ion-fb` | Source size zero, reusable; second `ion_dev` reference | Zero request is not evidence that consumer allocates nothing elsewhere |
| `heap-gfx` | Reusable 88 MiB after `coreelec_common.dtsi` override | No explicit phandle consumer established in recovered DTS; heap registration trace missing |
| `heap-fb` | Reusable 272 MiB after same override | Heap registration/actual allocation trace missing |
| `linux,codec_mm_cma` | Reusable 432 MiB after same override; W400 `codec_mm` references it | Shared media allocation policy/actual range and lifetime |
| `linux,codec_mm_reserved` | Source size zero; second `codec_mm` reference | Vendor callback and fallback allocation policy |
| `linux,ppmgr` | Source size zero; W400 `ppmgr` references it, no reusable flag | Actual allocation/fallback unknown |
| `linux,di_cma` | No size/reg in retained declaration; reusable; W400 `deinterlace` and `multi-di` references | Missing size is not zero; vendor DI allocation policy unresolved |
| `linux,vdin1_cma` | Reusable 20 MiB; W400 `&vdin1` references it | Actual capture consumer and allocation |
| `linux,galcore` | Reusable 16 MiB after `coreelec_g12b_common.dtsi` override; W400 `galcore` reference | NPU/galcore is not Mali/Panfrost proof; runtime allocation unknown |
| `linux,isp_cma` | Reusable 84 MiB; W400 `&isp` reference | Generic camera declaration is not board camera capability proof |
| `linux,adapt_cma` | Source size 4 MiB, reusable; W400 `&adapter` reference | Live size was misdecoded; actual allocation and board applicability unresolved |

These names do not authorize importing vendor pools or their private APIs.
M-GPU, M-DECODE, M-DI and M-ENC retain their own buffer/API/capability obligations;
no speculative camera/NPU capability or new driver is inferred from generic DTS.
Fixed addresses and dynamic allocation windows are descriptions, not memory reads.

## Rights, safety and remaining work

S/D22 DTS notices retain `(GPL-2.0+ OR MIT)` and authors; inspected kernel files
retain their own licenses. No vendor implementation or payload is imported.
Kernel/source licenses do not grant firmware redistribution rights. Loader and
secure-firmware identity/rights remain with P-LOADER `drd.77`. Unit identifiers,
raw bootargs, calibration and secure contents stay private.

Before completing this offline package:

1. Trace exact K22 memory scanner, ARM64 reservations, CMA/heap callbacks and
   D22 consumers, including zero/missing-size and non-phandle registrations.
   Verify immutable source bytes and distinguish recipe inputs from execution.
2. Obtain existing sanitized boot allocation evidence or separately approve
   bounded collection of cached metadata. Explain effective RAM extent,
   resolved fixed/dynamic reservations, CMA totals, kernel/metadata exclusions
   and frees against MemTotal. Do not infer physical capacity from product name.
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

Fresh results: candidate assertions pass; 14 S source files and seven D22 blobs
verify; RAM arithmetic and secure-range intersection checks pass. Ten synthetic
DTBs independently alter MPIDR, PSCI method, BL31 size, BL32 no-map, CMA no-map,
add an unexpected pool, or disable BL31, BL32, CMA or a CPU. The prior test accepts
each defect; the extended test rejects each. Original DTB remains hash-identical.
Independent review caught missing reservation-status assertions; a failing
regression reproduced that omission before repair. Private logs/manifests record
commands, expectations and outcomes. New test bytes are not retroactively part
of P-ID's historical build inputs.

Skipped effects: no board access, memory test, firmware acquisition/load, VM
startup, new build/schema, kernel edit, deployment or push. Exact accounting and
firmware qualification—not absence of a new driver—remain the completion limit.
