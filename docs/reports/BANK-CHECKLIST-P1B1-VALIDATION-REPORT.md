# P1B.1 — Isolated Database Validation & Behavioral Regression

> This report records the P1B.1 result at the time of that run. The completion-blocker assertion
> was subsequently diagnosed as an assertion defect and corrected; see the focused
> [P1B.1.1 report](BANK-CHECKLIST-P1B1-1-MANUFACTURING-BLOCKER-REPORT.md). The corrected full suite
> advanced to a separate ambiguous Product test-query error and remains incomplete.

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Final decision:** `IMPLEMENTED — VALIDATION BLOCKED`

P1B was executed against a disposable local Supabase PostgreSQL database. Its SQL parsed and
executed against both an empty P1A2 baseline and a synthetic legacy-data baseline. Backfill results
matched the expected exact/ambiguous/unmatched behavior. Static contracts and application checks
passed. Full behavioral validation did not complete: the SQL suite stopped at its completion-blocker
assertion, so Product clone behavior, full authorization behavior, concurrency, and browser behavior
are not claimed as verified. P2 must wait for those checks to be resolved and rerun.

## Environment and baseline

- Local Supabase CLI 3.6.0 and Docker PostgreSQL image `17.12.0.006`; isolated stack names used
  `supabase_db_p1b1-supabase` and `supabase_db_p1b1-final`.
- No hosted database or migration workflow was used. No Staging or Production access or mutation
  occurred. No `db push`, migration repair, or migration-history mutation was run.
- Baseline provenance: 66 ordered P1A2 statement arrays from the audited
  [P1A2 manifest](migration-provenance-manifest.csv), which records each exact remote SQL statement
  and SHA-256. The artifact replayed versions `20260804133335` through `20260928100047`, including
  the one Staging-only reconciliation statement retained in that manifest. P1A2 did not record the
  server image version. The final synthetic backfill baseline replayed the same 66 statements plus
  the pre-P1B correction listed below (67 migrations before directly invoking P1B).
- `supabase/.temp/` is local CLI state. The direct `psql -f` application of P1B was not recorded as
  a hosted or CLI migration-history entry.
- The backfill seed used valid synthetic records. It temporarily disabled the pre-existing faulty
  Team-header validation trigger only while creating fixture headers, then re-enabled it; the
  separate Team member checks and lock RPC were exercised. This workaround exposed a real baseline
  defect and was not applied to any hosted database.

## Migration execution and hashes

| Migration/artifact | SHA-256 | Result |
|---|---|---|
| `20261211090000_bank_checklist_foundation.sql` | `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` | PASS: empty-baseline parse/execution; PASS: synthetic legacy baseline execution; hash unchanged |
| `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` | `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf` | PASS: allows only migration-role writes to new snapshot fields on the Manufacturing audit table |
| `20261215100000_fix_team_responsibilities_trigger_record_access.sql` | `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5` | PASS: valid fixture Team header/member operations and lock RPC after correction |

The two corrections are additive and leave historical migrations unchanged. PostgreSQL failures
observed before correction were:

1. The P1A2 `validate_team_responsibilities()` trigger accessed `OLD.team_id` while executing on
   `audit_team_masters`, which has no such field. The forward correction dispatches by trigger table
   before reading table-specific fields.
2. On nonempty legacy data, the P1B snapshot backfill fired the existing execution mutation guard
   and failed with `Struktur Manufaktur tidak dapat diubah Auditor`. The pre-P1B correction allows
   only `postgres`/`supabase_admin` migration-role changes limited to the five snapshot columns and
   `updated_at`; authenticated behavior remains under the existing guard.

The P1B file was not edited. Exact output from the synthetic-data migration included `UPDATE 1` for
System links, `UPDATE 1` for Manufacturing snapshots, and `UPDATE 2` for Product phase compatibility
snapshots. No SQL execution error remained in either complete P1B migration run.

## Historical data impact on the synthetic baseline

| Measure | Observed |
|---|---:|
| Exact unique System process name linked | 1 |
| Unmatched System process left unlinked | 1 |
| Ambiguous duplicate-name System process left unlinked | 1 |
| Manufacturing audit rows backfilled with snapshots | 1 |
| Legacy audit rows whose original wording cannot be proven from available source | 1 |
| Product audit phase rows receiving compatibility snapshot values | 2 |
| Product compatibility defaults with source NULL preserved as NULL | 1 |

These counts describe disposable synthetic rows, not live or production-like data.

## Test matrices

### System checklist behavior

| Check | Result |
|---|---|
| Exact unique legacy process backfill; unmatched and duplicate exact names stay unlinked | PASS (migration backfill query results) |
| General Questions group constraint and CRUD | PASS (behavior run reached later Manufacturing section) |
| Bank selection by `proses_id`, active rows only; General Questions precede stages; copied order | PASS (behavior run reached later Manufacturing section) |
| Delete referenced Master Proses is restricted | PASS (behavior run reached later Manufacturing section) |
| Exact ordered-item behavior through the application service | NOT RUN as browser/app integration |

### Manufacturing and Shift snapshots

| Check | Result |
|---|---|
| Shared active bank initializes both `AuditManufaktur` and `AuditShift`; repeat initialization is idempotent | PASS (fixture-specific rows; baseline had additional active shared-bank rows) |
| Section/respondent/number/clause/multiline text snapshot capture | PASS |
| Linked-bank change, unlink retention, manual unlinked row without fabricated snapshots | PASS up to the blocker assertion |
| Snapshot remains unchanged after current bank text changes and ordinary row edit | PASS up to the blocker assertion |
| Finding source context reads snapshot reference | PASS (`Clause Inactive`); note was NULL in fixture |
| Completion blocker uses snapshot-backed item label | FAIL / unresolved: assertion did not find expected label; no defect conclusion drawn because the same run did not preserve a separately captured blocker array/output |
| Explicit sync idempotence and no historical wording rewrite | NOT RUN: the run stopped before the synchronization section |
| Deliberate initializer failure rollback | NOT RUN |

### Product hierarchy and clone RPC

| Check | Result |
|---|---|
| Template process/status filtering, hierarchy clone, idempotent repeat, source NULL fidelity, raw sample text, atomic failure | NOT RUN: script stopped before Product section |
| `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`, `5 pcs` raw values and parsed values | NOT RUN |
| Concurrent clone requests and duplicate prevention | NOT RUN |
| Existing Product evidence/execution/completion behavior | NOT RUN |

### RLS and RPC authorization

| Check | Result |
|---|---|
| Local `anon`/`authenticated` runtime table/RPC permissions and identity-scoped snapshots | NOT RUN: script stopped before authorization section |
| Product and Manufacturing functions retain invoker security | PASS: catalog privilege/security assertions in the static SQL contract; runtime role behavior not verified |
| Private helper direct execution denied at runtime | NOT RUN |

The SQL contract test was run separately and passed. It verifies schema/catalog contracts; it is not
treated as proof of runtime RLS or role behavior.

## Application regression

| Check | Result |
|---|---|
| `node --test tests/bank-checklist-foundation.test.cjs` | PASS (1 test file, 1 test) |
| SQL schema contract `tests/sql/bank_checklist_foundation_contract.sql` | PASS (`DO` completed on the local P1B database) |
| `npm run typecheck` | PASS |
| Changed-file ESLint on the 12 changed application TypeScript files | PASS |
| `npm run build` | PASS; existing outdated Browserslist and large-chunk advisories |
| `git diff --check` | PASS |
| Full repository lint | NOT RUN; P1B implementation report records existing unrelated lint errors |
| Browser smoke tests | NOT RUN; no usable local browser binary/environment was available |

The new behavioral SQL script is `tests/sql/bank_checklist_foundation_behavioral.sql`; its current
exact hash is recorded in the hash table below. The tested run exited
with `ERROR: Completion blocker omitted the snapshot-backed item name` after System tests and the
Manufacturing snapshot/finding-context checks. Do not treat unexecuted statements after that point
as results.

## Defects and remaining limitations

- Two verified migration blockers were corrected with additive migrations described above. The P1B
  migration SHA remains unchanged.
- The completion-blocker assertion needs a focused reproduction that captures the exact returned
  array and identifies the valid row/table fixture before deciding whether this is a product defect
  or an assertion mismatch.
- Product clone hierarchy/rollback/concurrency, runtime RLS authorization, and authenticated
  auditor execution behavior remain unvalidated. Browser smoke tests were not run.
- The local P1A2 baseline is reconstructed from the recovered ledger statement arrays, not from a
  local dump of the hosted database. No claim is made about live data impact.
- P2 Excel parser/import work is not ready to start.

## Files changed in this validation phase

- `PROJECT_STATUS.md`
- `docs/reports/BANK-CHECKLIST-P1B1-VALIDATION-REPORT.md`
- `supabase/migrations/20261211085000_allow_migration_manufacturing_snapshot_backfill.sql`
- `supabase/migrations/20261215100000_fix_team_responsibilities_trigger_record_access.sql`
- `tests/sql/bank_checklist_foundation_backfill_seed.sql`
- `tests/sql/bank_checklist_foundation_behavioral.sql`

The P1B implementation files were already modified on the working branch before P1B.1 validation;
they remain part of that implementation slice. The nested `project/` snapshot was not changed.

**Isolation confirmation:** all PostgreSQL work used disposable local Docker containers. Staging and
Production were not accessed or modified.

### Test artifact hashes

| Test artifact | SHA-256 |
|---|---|
| `tests/sql/bank_checklist_foundation_contract.sql` | `e38dd91d63108ebbfb6e24c40f1ebe88402d17feff760a7e4b065dfe897d47be` |
| `tests/sql/bank_checklist_foundation_backfill_seed.sql` | `97f4276240758376ccf6e245303bc9917065e06831201d4e867167105bd13e40` |
| `tests/sql/bank_checklist_foundation_behavioral.sql` | `ec0f8a74eefc7db61af47076f1b1f2df2a7cf2c06867f98a46649d7a002af53d` |
