# P-POWER Autonomous Preparation Implementation Plan

**Issue:** linux-ugoos-am6b-drd.80 — Rail PWM and CPU-DVFS qualification and candidate build
**Design:** private baseline03 BACKEND-CONTRACT.md and backend-source/config-generation-trace.json
**Date:** 2026-10-23
**Branch:** main; preserve HEAD and fourteen pre-existing untracked plans

**Goal:** Finish a coherent, reviewed host-preparation campaign without asking for each read, test, small safety fix or review iteration; request native authority only for a ready, exact packet.

**Architecture:** Retain baseline03's existing controller, bounded streams, state CAS, launch fence and noncircular approval seals. Add only backend identity/shared-resource checks needed by the traced Colima/Lima behavior. Use standard-library Python and synthetic subprocess seams, not a new orchestration framework. Separate host preparation, one native baseline, subsequent kernel implementation, and physical qualification by effect boundary.

## Current evidence and restrictions

Let `E=.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/native-integration-baseline-03`.

Read `$E/backend-source/config-generation-trace.json`, `network-config-findings.json` and `$E/BACKEND-CONTRACT.md` first. Source manifests bind Colima00f6c297e92a82c04a4ab507db0a61435650d7e8 and Lima27bc4c4b101e27994e01e36566a0f2091bbca507. They prove inspected source, not installed binary reproducibility.

- Prior 0yn result remains9PASS/1unexpectedFAIL/two assertions; other groups/postboot checks NOT_RUN. 0yn/xej ended; xxz not reusable; i17 host-only. Closed approval records with approved metadata do not revive consumed grants.
- No real baseline03 approval/content/final seal/start reservation exists. Its scope is a draft with an old absolute expiry, not current native authority.
- Preserve .80/.80.2/.80.3/.82 open and .80.1 parked; do not claim rail/native/production qualification from host checks. dovi.ko is another agent's work.
- Human accepted future target-exclusive interval from prestart through verified shutdown. This is not whole-Lima-home authority or permission to remove shared data.
- Resume generates Lima YAML from profile + saved instance config + store. Missing/corrupt store can select format=true. It overwrites networks.yaml and can RemoveAll the whole _networks directory when no Colima-prefixed instance is Running. Non-Colima instances are excluded from that test. Generated state writes occur even with --save-config=false.
- Normal CLI success means startup settled, not detached helpers exited. Named usernet stop may return without verified helper termination. Abnormal/unknown launch and cleanup history must remain terminal.

## Approval A — one host-preparation campaign

Request approval against this exact plan's hash. Authority lasts until host packet is ready for native approval, explicit stop/revocation, or seven days after approval, whichever first. Expiry blocks further implementation; retain progress and revalidate for renewal. No automatic renewal. Same approval may survive checkpoint/resumption on this Bead; it never assigns another Bead.

### Allowed without another routine prompt

1. Read-only local metadata/source/config inspection limited to target backend dependencies: named Colima profile/state/store, selected Lima home and its instance/network/disk metadata, executable identity/environment, relevant process metadata. No secret contents or broad unrelated home scanning. Read-only `colima list`, `docker context show`, `limactl list` and `limactl disk list` are allowed with explicit resolved home and bounded captures; no guest shell or Docker daemon operations needed in host phase. Source retrieval from primary upstream URLs and source/hash checks allowed; no binary/tool installation.
2. Modify only unfrozen baseline03 host files listed below; add focused tests and private evidence. Iterate RED/GREEN, fix review-confirmed defects inside this boundary, and rerun affected tests autonomously. No per-file/per-test approval.
3. Read-only repository-access subscription-backed peer review using routed subagents. Parent verifies findings; reviewers cannot mutate or expand authority. No metered-provider spend granted.
4. Revise draft scope/backend contract/continuation and prepare content seals only after review. No `approval.json`, `authority-binding.json` or final execution envelope purporting to authorize native effects before fresh approval B. Synthetic test copies may contain fake envelopes in temporary directories.
5. Record phase-boundary Beads comments, evidence and handoffs. Preserve failed tests and review history; do not rewrite prior results.

### Exact edit boundary

Under `$E`:
- Existing `control.py`, `bounded_output.py`, `batch.py`, `preflight.py` only where needed for identity checks, effect admission, immutable cleanup identity, backend settlement verification, deadline/uncertainty propagation and seal completeness.
- New `backend_identity.py`, `test-backend-identity.py`, `test-backend-lifecycle.py`, `backend-identity.json` if required. Prefer one narrow helper over repeated logic; no general policy engine. Identity manifest is fail-closed input, never auto-refresh at execution.
- Existing `test-authorization.py`, `test-runner.py`, `test-state.py`, `test-export.py`, `test-install.py`, `test-launch.py`, `test-launch-boundary.py`, `test-launch-failures.py`, `test-launch-deadlines.py` for corresponding contract changes. Existing assertions must retain their meaning.
- `scope.md`, `BACKEND-CONTRACT.md`, continuation/review documents, `backend-source/`, `reviews/`, new uniquely named host-test logs and preapproval `content-inputs.json`.
- This new plan and Beads progress only outside `$E`.

Do NOT alter `classify.py`, expectations, source previews, inputs/project/fixtures, old frozen packets, kernel sources, public patches, host configuration, services, VM disks or network assets. Do NOT run `prepare-host.py` over repaired files. A defect requiring these changes stops affected work and gets a separate proposal.

No Git mutation under A: prior private-packet no-Git restriction remains. This new plan stays untracked deliberately; do not stage fourteen unrelated plans. Any eventual task closeout must resolve task-owned commit requirements explicitly, not silently close an unfinished ticket.

### Resource and stop bounds

Keep original combined six-packet256MiB budget,16MiB/log and40MiB headroom for future cleanup. Check sizes before snapshot/evidence growth. Snapshot only files changed, not whole private trees. Host test subprocesses are synthetic/temp-only; bound each test command to120s and preflight to180s, retain timeout as failure. No compiler, preprocessor, VM/container start/stop/restart, helper signals, deletion of real runtime data, daemon changes, installs, deployment, device/rail/MMIO/SMC/firmware effects. Test-owned temporary directories may be cleaned by existing test fixtures.

Stop on canonical restriction drift, evidence/ownership mismatch, external unexpected effects, inability to prove test isolation, resource breach or need for excluded changes. Repeated unexpected environment/tool failures trigger read-only agnt doctor, not configuration repair. Continue independent safe host investigation when one effect path is blocked, but do not conceal blocker.

## Batch 1 — bind identity and fail before startup

**Files:** control.py, new backend_identity.py/test-backend-identity.py/backend-identity.json, corresponding authorization/runner tests.

1. Preserve before-edit byte/hash snapshots of changed host files and current gate absence. Run existing host matrix once after confirming subprocess seams; do not call controller start/watch/stop or batch stages on real packet.
2. Inventory exact executable resolution/hashes, HOME and relevant Colima/Lima/XDG/cache/driver/profile overrides. Bind executables' symlink targets and byte identity; identity checks must not silently follow new targets. Do not treat PATH-selected limactl as implicitly pinned.
3. Bind readable nonempty profile, saved instance config, store (`disk_formatted=true`, runtime=docker), existing Lima config and default/override absence. Pin reviewed bytes rather than adding an ad-hoc YAML parser; any YAML drift requires review/refreeze, not automatic acceptance. Bind existing disk metadata/identity without reading disk contents or changing it.
4. Inspect selected Lima-home instance set and whole _networks ownership/type/inventory. Stop for unknown files, symlinks, backups, unexpected consumers or orphan/ambiguous helper ownership; don't infer permission to delete them. Manifest records paths and absent inputs explicitly.
5. Add RED tests for missing/corrupt/store drift, home/env/profile/executable redirection, symlink/instance/network/default/override drift, disk mismatch, unsealed manifest and no-effect rejection. Verify bad identity causes neither start reservation nor native subprocess. Also test launch-time drift after preflight.
6. Implement smallest checks before reservation and immediately before actual VM-start admission under existing launch fence. Preserve short locks and absolute deadlines. Identity matching is necessary, not permission or global exclusivity.

**Focused command:** `python3 -I -B "$E/test-backend-identity.py"`

## Batch 2 — owned backend lifecycle and shutdown evidence

**Depends on:** Batch1 identity envelope.
**Files:** control.py, backend_identity.py, test-backend-lifecycle.py, existing launch/state/deadline tests; bounded_output.py only for a demonstrated seam defect.

1. Distinguish expected generated config/state/store changes from immutable profile/backend identity. Prevent unsafe regeneration via prestart bindings; poststart detection alone is not prevention.
2. Establish an explicit bounded contract for named usernet ownership and absence/settlement using read-only process/socket/PID evidence. PID disappearance alone is not sufficient if detached startup remains uncertain. No kill-by-name, broad cleanup, service changes or new arbitrary retry loop.
3. Preserve immutable cleanup target/environment established at reservation. If host identity drifts, do not blindly stop a newly selected home/VM; preserve failed cleanup evidence. New native approval must cover the exact safe cleanup path.
4. Synthetic checks: successful VM stop but helper remains; stale/reused/malformed PID; unexpected shared user; helper launch failure/late work; missing process metadata; config rewrite; identity drift during cleanup; no added deadline grace; state-publication failure retains independent evidence. Keep existing pending-spawn/inflight ordering and historical cleanup errors.
5. If sound bounded settlement cannot be proven, record blocked native gate and propose smallest separately approved operational alternative. Do not implement a replacement backend/daemon or weaken acceptance to get green.

**Focused commands:** new lifecycle test plus existing `test-launch*.py`, `test-state.py`, `test-runner.py`.

## Batch 3 — full host verification, review and native proposal

**Depends on:** Batches1–2.
**Files:** host tests, scope.md, BACKEND-CONTRACT.md, reviews/, content-inputs.json.

1. Run all host checks and source replay, verify unchanged project/input/expectation/classifier hashes, inspect syntax and dirty boundaries. Existing101 historical checks are not current proof.
2. Independent adversarial review of combined actual diff, synthetic schedules, executable/home binding and shared-data/native effect boundary. Fix only allowed host defects and rerun affected checks. Before final freeze run full matrix once on stable bytes.
3. Update scope to disclose exact generated files, shared network asset removal/recreation, detached helper effects and cleanup limits. Native proposal must name every affected real path, current asset inventory/recovery evidence and user-confirmed exclusive interval covering relevant shared ownership. Do not assume runtime data/backups deletion authority; unresolved ownership blocks B.
4. Preserve native envelope: one start, one Image build, at most ten300s boots,60min cumulative/55min workload,8CPU/16GiB VM, existing exact container/image, offline cache,2GiB guest growth/3GiB floor,256MiB host budget, original one-path38->38 correction, exact forecast and stop rules. No native retries or repairs.
5. Freeze complete noncircular content manifest including identity/lifecycle code/tests/evidence and scope. Select fresh absolute expiry only in proposal; don't extend older grants. Check all required files are in seal; no partial manifest treated as approval.
6. Request approval B once with digest, exact effects, uncertainty, reversibility and result evidence. If ready, do not stop merely to ask whether to request approval: user already asked to proceed. Rejection/cancellation/timeout fails closed.

## Approval B — separate exact native execution gate

NOT granted by A or this plan. At request time, bind resolved VM/container/disk/network identities, exact sealed source/config/runner, whole-home effects, attempt/deadline/resource envelope, recovery and prestart predicates. If approved, create immutable approval/authority-binding/final runner seal and execute exact approved batch autonomously through verification, evidence export, shutdown and result review. No additional prompt per build/boot inside unchanged B. Failure ends workload authority; guarded cleanup remains within original limits. No correction build/restart/refreeze under B.

## Later ticket work — planned, not authorized here

- Interpret baseline results and remaining critical-failure/devm/bootstrap/dynamic/parent-pilot coverage without turning expected RED into acceptance. Propose exact follow-up repair/test scope; .80.1 remains parked unless explicitly reassigned.
- Resolve electrical topology/transfer/tolerance/initial-state/full transition envelope/nonmonotonic A73 pair and P-THERM contract. Missing physical facts remain blockers, not unsupported-capability conclusions.
- Obtain exact source/test approval for each bounded kernel candidate or justified no-change, then pinned build/schema and combined effect inventory. Public/source integration needs its own current boundary/commit authority.
- Physical acceptance belongs to separately approved instrumented runtime work with recovery/baseline gates. No board access through this plan. Final .80 closure only after its actual acceptance criteria, not baseline03 completion.

## Verification commands

```bash
E=.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/native-integration-baseline-03
# Run each through bounded harness captures; these are host-only scripts, not control.py CLI.
for t in "$E"/test-*.py; do python3 -I -B "$t" || exit; done
python3 -I -B "$E/preflight.py"
bash -n "$E/project/run.sh"
git diff --check
```

Inspect test subprocess boundaries before running new files. Syntax checks use ast.parse without writing bytecode. Check unchanged fourteen plans by checkpoint byte/mode hashes; this new plan is a separate fifteenth path, not drift to conceal. Hash-check pinned evidence and preserved pre-edit files. Tests with mocked helpers are not runtime proof.

## Acceptance criteria for host campaign

- [ ] All known config-generation inputs/paths and shared effects bound; no unsafe fallback accepted.
- [ ] Identity drift rejects before reservation/effects and at launch; seal covers guard and manifest.
- [ ] Cleanup/ownership/settlement checks do not confuse VM Stopped with complete backend shutdown.
- [ ] Existing deadline/fence/error-history/source/expectation restrictions preserved; focused negatives and complete host matrix pass.
- [ ] Independent review resolved or explicit blocker recorded; native proposal ready only if sound.
- [ ] Dirty work/prior outcomes retained; durable evidence and next gate named.

## Reporting and continuation

Report only phase boundaries, material defects, scope/ownership blockers and approval B. Routine reads/tests/within-scope review corrections continue without prompts. Save concise Bead progress/checkpoint when context runs low; keep unfinished work open and do not fabricate a success outcome. A fresh child revalidates canonical approval status, expiry, scope and workspace before effects.

Plan saved in project plans directory. Execute with test-driven-development and verification-before-completion skills after approval A; use exact native gate B only when ready.
