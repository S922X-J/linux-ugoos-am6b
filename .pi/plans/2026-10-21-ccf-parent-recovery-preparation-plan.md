# Checked parent-recovery preparation plan

Issue: linux-ugoos-am6b-drd.80.3; parent session .80.
Design: `.pi/plans/2026-10-21-ccf-parent-recovery-design.md`.
Date: 2026-10-21. Workspace: existing checkout, private copied sources only.

User approved host-only interface/test preparation after final design review. No recovery implementation, C compilation/execution, VM startup, production changes or amg renewal.

Goal: prepare separately reviewable missing-capability baseline and regression fixtures for later bounded native execution.

Files under `.pi/runs/linux-ugoos-am6b-drd.80/P-POWER/cpu-clock-repair/parent-recovery-preparation/`:
- copied C `drivers/clk/clk.c` with an opt-in request rejection gate before migration/application, plus private registration/query/recovery/teardown plumbing stubs;
- copied S `include/linux/clk-provider.h` with request/result types and optional checked callbacks;
- private pilot helper header, built-in-only/unexported;
- copied generic fixture with reversible wrapper/registration changes, original22 test/assertion/setter bodies retained;
- unchanged full12-case G12 fixture;
- independent appended checked-parent model and tests; no expected assertion relaxed;
- assembler/inverse verification, source/input hashes, static review and continuation.

Order: write interface contract and tests; prepare safe stubs only. Engine remains absent. Opt-in parent-changing requests return -EOPNOTSUPP before legacy migration, checked acquisition, provider transition setters or software reparenting. Existing non-opt-in C behavior remains intact. Registration/cleanup plumbing may use existing CCF operations because no new recovery ownership can yet exist; do not describe stubs as implementing checked teardown.

Static verification: Python syntax and inverse-byte reconstruction; exact34 case/assertion/setter preservation; patch applicability and strict checkpatch without tree license claims; source review. No compiler invocation. Later native baseline must distinguish missing-capability RED from retained original before-write behavioral RED and must not execute known unsafe legacy acquisition injection.

Completion of preparation means reviewed artifacts, not recovery working. Full matrix from design remains acceptance target; any incomplete model cases are explicit gaps blocking a native scope proposal. Fresh native authority and observed new baseline RED precede implementation of the new recovery engine.
