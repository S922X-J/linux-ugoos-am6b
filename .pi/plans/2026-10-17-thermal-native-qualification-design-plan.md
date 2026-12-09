# G12 thermal native-test and qualification design-plan

**Issue:** `linux-ugoos-am6b-drd.82` — Qualify G12 sensor calibration and fail-safe protection
**Design:** proposed here; user approved offline planning, not implementation/execution
**Date:** 2026-10-17
**Branch:** unchanged; not queried under continuing Git restriction

**Goal:** replace specific host-model assumptions with kernel-native evidence, while keeping physical calibration/readiness/protection qualification explicit.

**Architecture:** use an isolated ARM64 KUnit kernel with real regmap, common-clock, device-resource and thermal-core APIs, backed only by synthetic registers/clocks/devices. Start with actual driver helper functions; add complete probe/OF/unbind fixtures only after their resource-injection boundary is reviewed. No pretend Amlogic hardware emulation, live board access, or production-kernel test mode.

**Acceptance criteria for this plan:** identify exact source, feasible first test boundary, missing fixtures, distinct physical evidence, and next approval scope. This plan does not satisfy .82 acceptance.

**Plan verification:**
```sh
test -f .pi/plans/2026-10-17-thermal-native-qualification-design-plan.md
wc -l .pi/plans/2026-10-17-thermal-native-qualification-design-plan.md
```

## 1. Established inputs and authority

Authoritative current evidence:
- `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/kernel-checks/README.md` — fresh build/schema/AM6 evidence and initial lint failure.
- Same directory `patch-format/README.md` — corrected framing, clean lint and exact built-source equivalence.
- `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/lifecycle-candidate/research/findings.md` — source/document evidence and limitations.
- `docs/work-packages/P-THERM.md` — full acceptance/dependencies; its initial audit is historical, not current build status.

Frozen stack:

| Input | Identity |
| --- | --- |
| S | `a2de78ee6ed8bf8cd99d177c74865a6e8c3cb6ea` |
| P-ID patch SHA256 | `5accc63bd4d9e88d1cd66fa4674f3ce48f374915a3e3ff6f7070d9a564bdbe2d` |
| Framed lifecycle patch SHA256 | `f9ee2fc049b80dc4b7d7fd718b0726db5e278e42a0fc274b627526e0ed789dbd` |
| Framed read-error patch SHA256 | `bc50b15fc09451501f174c8850ad184ea99b2ef357951b762710c73d3d240eb6` |
| Final driver SHA256 | `aac6b2c9617772a4fd413a8c4b8290b42cd57aabf687b385645e275f20ba0605` |
| Built Image SHA256 | `7db3872ded59d96e1f9102041356707d0c5012ac97b8f5556ef8b81d3e17a1a5` |
| Production-test defconfig SHA256 | `c9e63778ea1f8127fe671c20ebafe5de8f1c321ba67987c3cb1b0c23e0b7a340` |

Previous mutable approvals ended. This continuation permits inspection and this plan/Bead record only. No VM/container startup, package installation, compiler/test execution, production source/config/patch edit, deployment, board action, commit or cleanup follows from it. New test kernels/configs are separate artifacts, never silently substituted for the already-built candidate.

## 2. Source-grounded feasibility

21 local reference files were SHA256-checked against the complete pinned S manifest at `kernel-checks/evidence/source-base.json`; no source recovery via Git was needed. See appendix for exact set. No graphify graph or thermal SPEC was present at inspected locations.

Important facts:
- Retained built config has `CONFIG_KUNIT` and `CONFIG_FAULT_INJECTION` disabled. Compilation did not execute kernel-native tests.
- `drivers/thermal/Kconfig`: `AMLOGIC_THERMAL` depends on OF, ARCH_MESON and MESON_SM. `drivers/firmware/meson/Kconfig`: MESON_SM requires ARM64_4K_PAGES. Do not weaken dependencies to force a UML build.
- `tools/testing/kunit/qemu_configs/arm64.py` selects QEMU `virt`, CPU `max`, and `arch/arm64/boot/Image.gz`. This is not an AM6B model.
- Host `qemu-system-aarch64` was not found on PATH. Cached guest QEMU existence, version, closure and rights were **not inspected**; VM remains untouched in this planning phase. Existing flake does not list QEMU.
- `kunit_kernel.py` tries KVM, HVF, then TCG; stock runner does not establish a TCG-only boundary. `--timeout` limits execution, not builds. Final approved launch must freeze actual argv, explicit acceleration, resources and whole-batch timeout.
- `include/kunit/{device,platform_device,clk}.h` and `lib/kunit/platform-test.c` provide real device/clock registration and cleanup helpers.
- `drivers/base/regmap/regmap-kunit.c` demonstrates real regmap over synthetic RAM. A small fixture-owned `regmap_bus` can additionally inject read/write failures while retaining real regmap locking/update logic. Do not replace regmap APIs with macros.
- `include/kunit/test.h` registers suites through `.kunit_test_suites`; conditional same-translation-unit tests can inspect static helpers without exported production symbols. Proposed test inclusion must still be compiled/reviewed.
- `KUNIT_STATIC_STUB_REDIRECT` requires an instrumented function and a current KUnit task. It is not arbitrary interposition and must not be assumed active in thermal polling work, deferred probes or other kthreads.
- `CONFIG_THERMAL_CORE_TESTING` is a debugfs facility that creates synthetic zones. It does not exercise this sensor driver's probe/resource/error paths and is not a substitute for them.

## 3. Options and recommendation

| Option | Benefit | Limitation/disposition |
| --- | --- | --- |
| More host extracts/shims | Cheapest, existing arithmetic regression | Does not close real devres/clock/workqueue gaps; retain as supporting evidence only |
| ARM64 KUnit, synthetic providers | Real kernel API behavior without board effects | Requires isolated runner, test config and carefully bounded fixtures; **recommended** |
| Board probe/PM tests now | Physical behavior | Calibration/protection/recovery not qualified; **not selected** |

Use helper-first KUnit, then separately reviewed full lifecycle fixtures. Do not inflate helper coverage into complete probe, OF discovery, system sleep or hardware qualification.

## 4. Task A — resolve runner, before test implementation

**Independent; next recommended execution boundary.**

First prepare a bounded environment-inspection approval. Reuse expected stopped `am6b-build`/`am6b-baseline` only after matching existing image, two volumes, isolation and resource identity. Inspect cached `qemu-system-aarch64`, its absolute path/hash/version and runtime dependencies; do not run a kernel, install packages or use network. Preserve current Docker context/default VM and stop dedicated environment afterward.

If no cached emulator exists, stop. Propose a separate pinned dependency acquisition with exact provenance, closure, writable paths and size/network bounds. Do not silently add QEMU to `flake.nix`, pull another image, grant `/dev/kvm`, or change host configuration. A build-only result is not runtime evidence.

Proposed later runner: QEMU ARM64 `virt`, TCG explicitly selected, no physical-device passthrough, host filesystem shares, block disks, network or guest agent; serial KTAP only. Review default machine-created devices too. Freeze actual argv, image hash, generated virtual DT and config. Proposed ceiling: 2 guest vCPUs/1 GiB, 300 seconds per boot, at most four boots/two clean test builds and four hours total, subject to approved capacity preview. These are diagnostic resource bounds, not board thermal limits.

**Deliverable:** runner identity/effect manifest or explicit unavailable-fixture blocker. No test results inferred from `--version` or startup.

## 5. Task B — smallest native helper suite

**Depends on A and separate implementation/build/run approval.**

Future private files, not created now:
- New root `.pi/runs/linux-ugoos-am6b-drd.82/P-THERM/native-kunit/` for plan-bound source copies, test patch/config, manifests, logs and results.
- In private S copies: `drivers/thermal/amlogic_thermal_test.c` and a default-off `AMLOGIC_THERMAL_KUNIT_TEST` Kconfig symbol, restricted to built-in KUnit and built-in driver.
- Conditional test include at end of private `amlogic_thermal.c`. No public symbol exports, generic injectable-ops framework, global kernel API redefinitions or production logic changes. Freeze changed file hashes before compilation.
- Separate `config/helpers.kunitconfig`; it is not the production config. Include resolved ARM64/4K/Meson/OF/thermal/regmap/common-clock/PM dependencies. Keep all-tests disabled and select only named suites. Verify resolved config rather than trusting fragment requests.

Fixture:
- Real KUnit-managed device/platform-device objects; no physical resources or actual secure-monitor calls.
- Real CCF provider with synthetic prepare/enable/disable callbacks and counters; two independent consumer handles to the same clock for CPU/DDR sharing cases.
- Real regmap with byte-offset-correct synthetic storage, deterministic read/write errors and explicit register/value trace. Validate fixture stride/size before testing driver behavior.
- Real generic thermal-zone registration for callbacks needing `thermal_zone_device_priv`; use no critical/hot trips and no real shutdown callback.
- Parameterize G12 CPU and DDR data; retain successful conversion and caller-output-on-error assertions. Shared A1/T7 effects remain a review obligation; synthetic helpers do not execute T7 firmware acquisition.

| Native case | Expected evidence | Coverage limit |
| --- | --- | --- |
| Normal enable/get-temp/disable | Real CCF ownership, config bits, units and balanced release | No physical sensor lock/accuracy |
| Clock prepare or enable failure | Correct errno, no later config write, balanced rollback | Synthetic provider, not SoC clock failure |
| Config read/update failure during enable | Errno, acquired reference released, other consumer stays enabled | Write failure does not establish physical atomicity |
| Status read failure | Errno and unchanged output on corrected source | Not MMIO abort recovery or stale-sample detection |
| CPU+DDR sharing one clock | Releasing one does not gate the other; last release gates once | No rate/firmware ownership qualification |
| Suspend/resume helper calls | Valid transitions and reference balance | Direct helpers are not PM-core system sleep |
| Failed resume then managed action | No unmatched clock release on corrected source | No guarantee failed sensor is safe to poll |
| Disable-write failure | Characterize current ignored errno and released ownership | **Unresolved safety behavior**, not green fail-safe acceptance |

Use unchanged baseline for one deterministic safe RED test (configuration-enable errno/unwind), then candidate GREEN. Baseline test must unwind its acquired reference. Do not deliberately execute baseline status-read failure with an uninitialized local value; earlier host sentinel evidence does not make that native execution well-defined. Record candidate-only read-error checks honestly.

Do not require tests to manufacture a "red" result for policy whose expected behavior is not yet justified. Keep implementation invariants separate from unresolved physical safety expectations.

**Future command shape**, after files/config/runner are approved and exist:
```sh
cd "$PRIVATE_SOURCE"
python3 tools/testing/kunit/kunit.py build --arch=arm64 \
  --kunitconfig="$PRIVATE_CONFIG" --build_dir="$PRIVATE_OUTPUT" --jobs=8
```
Source inspection confirms these flags; no command above was executed. Execution uses a separately reviewed TCG-only launch rather than assuming stock runner defaults meet scope. Require complete KTAP with expected named cases, no missing/skipped tests, no unexpected WARN/OOPS/sanitizer findings, and verified shutdown. Exit zero or compilation alone is insufficient.

## 6. Task C — full probe/devres/OF and concurrency fixture design

**Depends on B; additional source boundary review required. Not implementation-ready.**

Need actual candidate `amlogic_thermal_probe`, actual managed zone registration, actual detach/unwind and real thermal workqueue. A test that manually repeats the intended devres registration sequence tests its own copy, not the driver.

Preferred design investigation:
1. Identify one narrow resource-acquisition boundary for synthetic maps/clock/trim while retaining candidate enable/managed-action/zone publication code verbatim. Any extraction/hook is a new test-only source delta requiring explicit review; do not add stubs to generic kernel APIs.
2. Build an isolated OF fixture using existing overlay facilities and uniquely named zones. Prevent automatic production-driver probing before synthetic providers are installed. Prove fixture binding/match-data and node lifetimes; merely naming a fake device is not isolation.
3. Ensure polling callbacks use a real synthetic regmap/context rather than task-local redirects. Do not change `current->kunit_test` in arbitrary workers or infer stub inheritance.
4. Test actual driver-core attach/unwind/detach; account for KUnit resource ownership versus devres ownership to prevent double cleanup. Retain CCF provider until all zones/work are quiescent.
5. Deterministic concurrency: block one synthetic read on a completion, initiate detach in another context, verify disable does not occur before read/zone quiescence, then release and join with deadlines. No sleeps as correctness proof; no fixture holding a lock needed by detach while waiting for detach.

Required later cases: first callback after enable; zone-registration failure; action-registration failure; calibration backend failure/rejection; unbind under active read; repeated bind/unbind; suspend preparation/work draining; resume completion/failed-resume interactions. Global failslab is not an acceptable shortcut for a precisely targeted allocation failure: approve a local deterministic injection or report that case unavailable.

Direct driver PM calls remain distinct from full device-PM ordering and actual suspend/resume. QEMU `virt` does not qualify Meson retention or firmware. Do not execute real `__hw_protection_trigger`, force critical trips, or alter global thermal retry timing to shorten tests. A synthetic zone's injected critical callback may count invocations, but cannot prove real reboot/poweroff reliability.

If the full probe fixture requires broad production restructuring, stop and compare benefit against narrower proven coverage. Do not weaken task acceptance to fit available tests.

## 7. Physical qualification and ownership matrix

No numeric limit selected by this plan. Existing DTS critical values and vendor reboot constants remain unqualified. Public document register capability is not evidence of current firmware configuration.

| Gap | Required evidence/artifact | Owner/coordination | What is insufficient |
| --- | --- | --- | --- |
| G12 trim/version validity, CPU and DDR independently | Attributable encoding/producer contract, silicon applicability, error semantics; reconcile existing predicates and 0x88/89/8b examples | .82; loader evidence where relevant | Choosing stricter predicate from examples alone; exposing real trim words |
| Absolute accuracy and hotspot representativeness | Reference method/uncertainty, sensor-to-hotspot relationship, unit grade, matched thermal/mechanical conditions | .82, qualified physical fixture | Formula agreement, public maximum rating or plausible idle number |
| Startup/first sample/filter lock | Meaning/polarity/timing of STAT0 lock, reset/filter/channel state, valid/stale criteria at actual clock | .82 with .81 | Copying vendor 5ms/500kHz, assuming enable means ready |
| TS clock handover | Initial divider/rate and gate owner; shared CPU/DDR references; resume policy and clock-change permission | .81 with .82 | Linux read-only divider or datasheet R/W bit alone |
| Hardware reset/IRQ protection | Firmware owner/configuration, threshold encoding/uncertainty, retention and safe handover; supported reset effect | .82 with P-PM/loader | Driver omission proving firmware absence; reboot proving cooling |
| Sensor-invalid or hung-software safe stop | Independent detection/action, response bound and recovery authority | .82, thermal runtime .29 | Core eventually disabling a zone; two sensors sharing failure domains; zero-delay backup |
| Cooling/thermal response | Qualified CPU/GPU actuator availability and response limits at approved power state | .83/.84 with .80/.81 | Present cooling cells without maps/OPPs; GPU-disabled baseline implying vendor parity |

Before any physical collection, freeze separate effect scope: exact unit/firmware identity, allowed reads/writes, clock/provider/probe effects, privacy filtering, instruments and attachment risks, ambient/heatsink/enclosure, independent stop and recovery. This plan authorizes none. Missing UART/spare/recovery substitute stays explicit.

Limit selection must account for total measurement/calibration/spatial uncertainty and worst-case rise during sensing/filtering/polling/scheduling/action latency against a justified applicable ceiling. No assumed error margin, rate of rise or poweroff time. Failure paths that destroy those bounds need an independently qualified stop, not more guessed thermal headroom.

Do not make offline .82 completion depend on permission to perform unsafe runtime .29 work; missing facts/fixtures are blockers, not grounds to create a circular boot dependency or waive qualification.

## 8. Completion, conflicts and stop rules

- B and C both affect private driver/tests/Kconfig: serialize; C requires B's exact stable source and a new boundary review.
- Physical/clock evidence research may proceed independently, but do not mutate .81/.83/.84 or claim their acceptance from this plan.
- Any production-logic correction invalidates source-equivalence reliance on the existing Image and needs refreshed focused tests, review, pinned Image/modules/DTB/schema/AM6 verification and combined effect inventory.
- Test-only configurations have distinct manifests. Do not promote them or test hooks to canonical patches without review and normal implementation authority.
- Stop on missing cache/runner, source/target drift, unexpected device probing, unbounded worker, resource breach, new defect or global-state contamination. Preserve logs and stop only approved processes/environment; no automatic cleanup.
- Overall .82 remains partial until its full calibration/readiness/protection contract is met. Native tests alone cannot close it. No commit/closeout/handoff follows from this planning checkpoint.

## Appendix: verified reference set

Each path below is relative to `linux/` and matched `kernel-checks/evidence/source-base.json`:

```text
drivers/thermal/Kconfig
drivers/thermal/amlogic_thermal.c
drivers/thermal/thermal_of.c
drivers/thermal/thermal_core.c
drivers/thermal/testing/zone.c
drivers/base/regmap/regmap-kunit.c
drivers/base/regmap/Kconfig
drivers/clk/clk_kunit_helpers.c
include/kunit/clk.h
include/kunit/device.h
include/kunit/platform_device.h
include/kunit/static_stub.h
include/kunit/visibility.h
include/kunit/test.h
lib/kunit/platform-test.c
lib/kunit/device.c
tools/testing/kunit/kunit.py
tools/testing/kunit/kunit_kernel.py
tools/testing/kunit/qemu_configs/arm64.py
drivers/firmware/meson/Kconfig
arch/arm64/Kconfig.platforms
```

SHA256 of Python `json.dumps(path_to_sha256, sort_keys=True).encode()` for that set:
`41a2ab3870a36edf9d18989dbe47f1cdb946def6a89cf5bedd7048ca4d3efc75`.

## Execution handoff

Plan path: `.pi/plans/2026-10-17-thermal-native-qualification-design-plan.md`.
Next concrete gate: approve bounded cached-runner inspection, then freeze the helper-suite implementation/run packet. Do not start either automatically. Use `test-driven-development` for future changes and `verification-before-completion` for evidence claims.
