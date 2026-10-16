# P-ID passive identity collection proposal

**Issue:** `linux-ugoos-am6b-drd.15` — board identity and minimal DTS
**Decision:** `linux-ugoos-am6b-r3e` — human selected proposal drafting only
**Design:** [partial P-ID evidence](../../docs/work-packages/P-ID.md)
**Date:** 2026-10-16 · **Branch:** `main`

## Execution amendment — explicit read-only permission

After this draft, user said: “ok. yes you can look at the machine whenever you
need as long as it is read-only”. Project `.host-target` supplies target; it was
overlooked during drafting, not missing. Existing SSH identity and trusted host
key were resolved locally, and root SSH authenticated successfully. No further
request for host details is needed. Private `connection.json` under the P-ID run
directory binds target/account/key metadata without publishing address/secrets.

Approval records `linux-ugoos-am6b-o3f`, `linux-ugoos-am6b-jm2` and
`linux-ugoos-am6b-t7r` bind that human permission to successive bounded read
scopes. Five passive SSH sessions ran: preflight, release-field clarification,
boot hashes/metadata, CRC-checked script/static flags and cached version-format
check. The latter two separately superseded the draft's binary-script and
cmdline-read exclusions **only for in-memory parsing with no raw export**.
No boot script was executed, firmware acquired/exported or board configuration
changed.

No generic collector was needed: guarded, retained one-shot inspection commands
provided evidence, with local helper/container fixtures and pre-execution safety
review. The original custom-collector and single-session assumptions below are
historical proposal text, not unmet prerequisites to those already authorized
reads. Existing `ocs.4/.5` hardware/boot gates remain unchanged. Latest findings,
failures and exact evidence refs are in [P-ID](../../docs/work-packages/P-ID.md).
Whole task remains partial; read-only access is not safe-boot acceptance.

## Original proposal — historical, superseded where noted above

### Goal and authorization state

Narrow the missing installed/selected-DT and loader evidence without changing
board state deliberately. This is a **proposal, not execution approval**.
No connection, collector execution, reboot, build or VM startup has occurred.
Reading existing metadata cannot prove physical PCB population, electrical safety,
selected loader bytes or all transformations. Missing evidence remains missing.

**Target unresolved:** user must identify the SSH alias/host and account for the
same previously observed AM6B+. Do not scan the network, guess an address, or
reuse historical credentials/permissions. Before approval, resolve connection
metadata locally, require an already-trusted host key (strict checking; no
known_hosts edits), disable forwarding and confirm intended target with user.
Keep host/account/key fingerprint in private approval evidence, not public docs.
If credentials/MFA are unavailable, stop; never request secrets in chat/logs.

## Smallest bounded pass

One authenticated SSH connection; no reconnect/retry without review. Use existing
account and noninteractive shell, no sudo/password prompts, PTY, agent/X11/port
forwarding or uploaded remote file. Send a reviewed collector over stdin using
already-installed Python 3; if unavailable, stop rather than install anything.
Collector performs only the allowlisted reads below and emits bounded sanitized
JSON. No command substitution/evaluation from collected content.

First validate OS and cached root DT identity against expected prior R22:
CoreELEC `22.0-Piers_rc1`, build `75626f5a6e955cdee0aa1a4c97b0d8660e1ea1af`,
Linux `5.15.196` / `aarch64`, model `UGOOS AM6B`, compatible `amlogic, g12b`,
DT ID `g12b_AM6b_b4g`. Difference means stop before further collection and ask
whether target/install changed; emit mismatch field names, not unexpected raw
values. Do not treat product strings as physical proof. Verify `/flash` is
mounted read-only before reading boot artifacts. No remount.

| Read surface | Exact permitted output and bounds |
| --- | --- |
| `uname -r -m`; `/etc/os-release` | Kernel/architecture; only VERSION_ID, BUILD_ID, LIBREELEC_PROJECT, LIBREELEC_DEVICE, LIBREELEC_ARCH, ID, NAME. Parse as data, never source file; 16 KiB maximum |
| `/sys/firmware/devicetree/base/{model,compatible,amlogic-dt-id,coreelec-dt-id}` | Existing string properties only, at most 4 KiB each; absent is a result; strip NUL separators and escape control characters |
| `/sys/firmware/devicetree/base/chosen` | At most 128 immediate entries inspected; output presence of the two version properties below and count of other names only. Exclude values of `bootargs`, serial/MAC/unique-ID properties and every non-allowlisted property |
| `chosen/u-boot,version` and `chosen/bootloader-version` under the DT base above | Two literal candidate property names; not assumed to exist. If present, retain only a strict software-version token (numeric version plus conventional rc suffix); no raw property text. Maximum 4 KiB each; unrecognized content yields `unrecognized`, not a guessed version |
| `/proc/mounts` | Only `/flash` filesystem type and read-only flag; no UUID, source device or other mounts in output; 64 KiB input maximum |
| `/flash` and `/flash/extlinux` | Maximum 128 immediate entries each; output names/types/sizes only for files named elsewhere in this table plus `SYSTEM`, `extlinux`, `aml_autoscript`, `s905_autoscript`; other names become a count only. No recursive walk. Reject unexpected file types/symlinks for subsequent boot-file reads |
| `/flash/kernel.img` | SHA-256 and byte count, streamed locally on board, at most 128 MiB; no image bytes returned |
| `/flash/dtb.img`; `/sys/firmware/fdt` | SHA-256 and byte count, at most 2 MiB each; no raw DT export. FDT is cached boot metadata, not physical-memory access |
| Existing regular text `/flash/boot.ini`, `/flash/uEnv.ini`, `/flash/uEnv.txt`, `/flash/extlinux/extlinux.conf` | At most 64 KiB each. Return SHA-256, byte count and static token flags only: literal `kernel.img` / `dtb.img`; `load`, `booti`, `bootm`, `fdt`, `saveenv`, `env save`, `mmc write`, `nand write`, `fatwrite`, `ext4write`, `source`, `run`. Do not return raw lines, arbitrary paths, substitutions or bootargs. Reject non-text content; flags may occur in comments and are not execution proof |

Missing files/properties are recorded once; no substitute search. Binary
`aml_autoscript`/`s905_autoscript`, installed firmware, module payloads and raw
block devices are **not read** in this pass. Directory listing may reveal their
presence but does not authorize acquisition or execution. Hash inequality still
does not explain selected DT or loader fixups. Script flags alone cannot approve
a nonpersistent boot path; opaque/indirect scripts remain a blocker.

**Budgets:** at most 160 MiB total bytes read, 1 MiB JSON output and 120 seconds
remote wall time, with bounded per-file reads and a collector deadline. Bound SSH
connection timeout to 10 seconds and host-side invocation to 150 seconds. A
reviewed collector must enforce cumulative/output limits and fail closed on
oversize inputs, read failures, target drift or unexpected symlinks/types.
No automatic retry or broader discovery after missing data.

## Explicit exclusions and unavoidable effects

No `fw_printenv`/`fw_setenv`, U-Boot shell, reboot/power change, UART attachment,
mount/remount, filesystem/storage writes, raw disk/partition reads, `/dev/mem`,
register/efuse/calibration reads, debugfs, I²C/MDIO/HCI/radio probes, module loads,
firmware acquisition/load, service changes, GPIO/regulator actions or network
scan. No full DT, full bootargs, arbitrary journal/dmesg export, credentials,
unique identifiers, private calibration or Dolby collection.

SSH authentication/audit records, process execution, CPU work and file reads
have ordinary runtime/cache effects; do not describe this as zero-impact.
Read-only `/flash` avoids deliberate artifact writes; do not modify logging or
access-time policy to hide collection. Abort on unexpected behavior. There is
no rollback for audit records or observation; stop the collector/connection,
retain bounded partial evidence privately and report gaps. No destructive cleanup.

## Before requesting execution approval

1. Bind exact target/account and already-trusted SSH host key privately. If target
   or trusted key is missing, ask user; no connection to discover it.
2. Implement the minimal allowlisted collector under
   `.pi/runs/linux-ugoos-am6b-drd.15/P-ID/` only. First test synthetic fixtures:
   expected/mismatched identity, absent data, size/cumulative/output/deadline
   limits, symlink/nonregular rejection, control characters and secrets in
   excluded fields. Prove no raw DT/image/script/bootargs content escapes.
   Static version/token parsing never proves boot selection. No new dependency.
3. Review exact collector, shell/SSH invocation, target metadata and output
   redaction. Hash collector/tests and freeze those hashes in approval evidence.
   No request may authorize an unspecified future collector or changed target.
4. Use `ticket_approval` for this Bead with exact target, collector SHA, one
   connection, effects/budgets above, expected identities, stop/rollback rules,
   output location and unresolved physical/loader limits. Any drift, rejection,
   cancellation or timeout fails closed. Only explicit approval permits access.
5. After approved execution, validate sanitized JSON against fixture-tested
   expectations. Record command/exit/time, missing/changed evidence, input/output
   hashes and approval ref privately; update P-ID report/Bead without upgrading
   hashes or strings to hardware acceptance. Request separate scope for deeper
   boot-script/loader analysis if this pass cannot resolve selection.

No extra physical measurement task is implied. Existing PCB documentation,
photos already available to user, or historical sanitized serial boot capture
could fill remaining gaps without a new board operation. Opening enclosure,
attaching UART or probing rails needs separately reviewed safety/authority.
D22 retained DTS files lack a per-file SPDX header; source inspection does not
grant copying rights. Prefer independently evidenced board description and
retain explicit attribution/license review before any imported source.

## Proposal verification and handoff

This draft changes no API, kernel, tooling or execution authority. Verify saved
file, relative link, exact exclusion/budget/approval wording and project checks:

```sh
test -f .pi/plans/2026-10-16-p-id-passive-collection-plan.md
wc -l .pi/plans/2026-10-16-p-id-passive-collection-plan.md
bash -n .envrc
nix flake check --no-build --all-systems
nix develop --command bash -c 'git --version && rg --version'
git diff --check
git diff --cached --check
```

Next input: **SSH alias/host and account identifying intended unit** (no secrets).
Then local collector implementation/tests/review and exact approval request;
not device access yet. P-ID remains partial until its full requirements pass.
Use test-driven-development for collector code and verification-before-completion
before evidence claims. Preserve existing `ocs.4/.5` hardware/boot gates.
