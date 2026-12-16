# P1B.1.2 — Product & RLS Validation Report

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Final decision:** `PRODUCT VALIDATION PASS — RLS PASS`

P1B.1.2 resolves the ambiguous Product test query and completes the requested Product behavior
and runtime authorization checks. No application feature or migration change was needed. P2 Excel
Parser work was not started in this phase.

## Environment and safety

- Database: existing disposable local Supabase PostgreSQL container
  `supabase_db_p1b1-supabase`, PostgreSQL 17.12.
- Test connections used local `docker exec ... psql`; each script used `-v ON_ERROR_STOP=1`.
- The focused Product sample run ended with `ROLLBACK`. The full behavioral script commits its
  fixtures so concurrent requests can be tested. After concurrency validation, only the known P1B
  fixture IDs were removed using normal checklist Draft and Team unlock transitions. A final query
  found zero test instruction rows, process rows, profiles, or Team headers. The temporary Lead
  Auditor authorization fixture was tested in a transaction and rolled back.
- The baseline was the already-established P1A2/P1B local Supabase stack documented in the P1B.1
  report. P1A2 provenance and the local migration setup were not altered in this phase. The
  requested path `docs/reports/BANK-CHECKLIST-P1B-VALIDATION-REPORT.md` is absent in the repository;
  the available P1B record, `BANK-CHECKLIST-P1B-IMPLEMENTATION-REPORT.md`, and both P1B.1 reports
  were inspected instead.
- Staging and Production were not accessed or modified. No hosted migration workflow, `db push`,
  migration repair, or migration-history mutation was run.

## Query defect and correction

The sample aggregation joins `checklist_produk_items i` to `checklist_produk_fase f`; both tables
have `urutan_tampil`. The query now orders with `i.urutan_tampil` in both raw-text and parsed-value
aggregations. This is the semantically correct field because each aggregate lists executable item
sample requirements in item display order. `f.urutan_tampil` orders phases, a different hierarchy
level, and is not the order for these item values.

No test was relaxed. The assertions still compare the full ordered raw and parsed arrays.

## Product behavior results

| Area | Result and evidence |
|---|---|
| Process filtering | PASS. Wrong-process and inactive templates were rejected; the active template for the instruction row's `proses_id` cloned. |
| Hierarchy and category separation | PASS. One valid clone returned 3 phase rows, 3 category guidance snapshots, and 7 executable item rows. Guidance-only category produced no item row. |
| Repeated clone | PASS. A repeated request returned the same checklist id and did not duplicate hierarchy rows. |
| Raw sample text | PASS. Ordered values remained exactly `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`, `5 pcs`, inherited `5 Label`, and `1 pcs / 1 pce`. |
| Parsed sample values | PASS. The corresponding count/unit values remained `1:pcs`, `1:pce`, `5:Label`, `5:Bucket`, `5:pcs`, `5:Label`, and `NULL:NULL`. Mixed text `1 pcs / 1 pce` remained raw and did not receive an inferred count or unit. |
| Category sample fallback | PASS. The item with no item-level sample values inherited the category's exact `5 Label`, count `5`, unit `Label`. |
| Phase compatibility | PASS. Source `NULL` chart/standard values remained NULL, `FALSE` remained false, and populated `TRUE`/`Standard v1` values were preserved. Blank phase process names remained NULL. Template version `v1` and source NULL version were distinguished and retained. |
| Evidence and completion | PASS. Setting Product status to `Selesai` without phase evidence failed with the expected completion error. After evidence was added, the audit blocker returned 14 item blockers for 7 executable items and omitted category guidance. After all 7 executable items were recorded, the blocker array was empty. |
| Clone failure rollback | PASS. A temporary trigger deliberately failed on a source item after hierarchy creation began. The RPC raised, and no checklist, phases, categories, or items remained for that row. The temporary trigger and function were removed before commit. |
| Concurrent clone | PASS. Two concurrent authenticated Admin sessions invoked the same row/template clone. Both returned checklist id `9a5d853d-5012-4601-8bea-ebd0d5eed81f`; final counts were exactly 1 checklist, 1 phase, 1 category, 1 item. Both sessions exited 0. |
| Existing Product execution defaults | PASS. Clone left judgement, execution result, and sample execution values unset. Existing execution behavior completed the fixture and removed all completion blockers. |

The focused Product SQL prefix reached all sample and phase assertions and printed `ROLLBACK;` with
no error. The full behavioral SQL completed and printed:

```text
NOTICE:  P1B1 behavioral SQL assertions passed; fixture rows remain for the separate concurrency test and cleanup.
COMMIT
```

The notice is the script's existing text; fixtures were then cleaned after the separate concurrency
test.

## Runtime RLS and authorization results

All runtime checks below used PostgreSQL roles and `request.jwt.claim.sub`/`request.jwt.claims`,
except `anon`, which used `SET ROLE anon` without an authenticated identity. The primary behavioral
suite's Admin and Team auditor IDs were synthetic disposable identities. The Lead Auditor test used
a temporary company-wide Lead capability and rolled back its identity rows.

| Role | Authenticated identity | Team context | Operation | Expected | Actual |
|---|---|---|---|---|---|
| `authenticated` | Admin `40000000-0000-4000-8000-000000000011` | Admin scope | System bank CRUD; create/manage Product bank hierarchy; read Product audit categories | Permitted | PASS; Admin CRUD/hierarchy assertions passed; 3 category snapshots visible. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000012` | Team A `31000000-0000-4000-8000-000000000011` | Insert into System and Product banks | Denied | PASS; both operations raised `insufficient_privilege`. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000012` | Team A | Read own Product category snapshots | Permitted | PASS; 3 rows visible. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000013` | Team B `31000000-0000-4000-8000-000000000012` | Read Team A Product category snapshots | Denied | PASS; 0 rows visible. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000013` | Team B | Update Team A Product category snapshots | Denied | PASS; 0 rows updated; follow-up owner check confirmed no unauthorized value persisted. |
| `authenticated` | Temporary Lead Auditor `40000000-0000-4000-8000-000000000014` | No Team membership; company-wide Lead capability | Read Team A Product category snapshots | Permitted | PASS; 3 rows visible. |
| `authenticated` | Temporary Lead Auditor `40000000-0000-4000-8000-000000000014` | No Team membership | Update Product category snapshots | Denied | PASS; 0 rows updated. Test identity transaction rolled back. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000013` | Team B | Directly execute private `finding_source_context` helper | Denied | PASS; no EXECUTE privilege and call raised `insufficient_privilege`. |
| `anon` | None | None | Read Product bank; execute Product clone RPC; execute private Finding helper | Denied | PASS; bank read and both calls raised `insufficient_privilege`; clone EXECUTE was absent. |
| `authenticated` | Auditor `40000000-0000-4000-8000-000000000012` | Team A | Update Shift execution result and observation after Admin marked the checklist ready; attempt to change a protected Manufacturing snapshot | Execution permitted; snapshot mutation denied | PASS; execution values persisted, snapshot update raised `Struktur Manufaktur tidak dapat diubah Auditor`, and snapshot remained unchanged. |
| Catalog permission check | `authenticated`, `anon` | N/A | Product clone and Manufacturing initializer RPC grants/security model | Only intended EXECUTE grants; both invoker-security | PASS; contract assertions verified authenticated execute, anon denied, and `SECURITY INVOKER`. `audit_execution_blockers` grants to anon/authenticated matched the migration contract. |

These runtime checks demonstrate the migration-role snapshot-backfill exception did not allow
ordinary authenticated auditors to rewrite Manufacturing history. Product clone and Manufacturing
initializer were actually exercised as authenticated Admin; runtime behavior and the SQL contract
both confirmed their invoker security model.

## Manufacturing and System regressions

The full behavior suite also passed prior-phase regressions:

- Manufacturing and Shift initialized from the same active shared bank, without per-process
  filtering. Snapshot capture, linked-item refresh/unlink lifecycle, manual unlinked rows, ordinary
  update immutability, explicit sync idempotence, and preservation of historical wording passed.
- `finding_source_context` returned the captured Manufacturing clause and not changed bank text.
- The completion blocker returned snapshot-backed Manufacturing item labels and did not use current
  bank wording. The corrected assertion is documented in the P1B.1.1 report.
- Manufacturing initialization deliberate failure rolled back without partial rows.
- System exact process linking/selection, unmatched/duplicate non-linking, referenced-process delete
  restriction, General Questions constraint/order, CRUD, and item ordering assertions passed.

## Commands and actual results

Focused Product sample/phase assertions (the prefix ends after the assertions at line 374):

```sh
{ sed -n '1,374p' tests/sql/bank_checklist_foundation_behavioral.sql; printf '\nROLLBACK;\n'; } \
  | docker exec -i supabase_db_p1b1-supabase psql -U postgres -d postgres \
      -v ON_ERROR_STOP=1 -P pager=off
```

Result: exit 0; Product hierarchy, sample raw/parsed arrays, category fallback, and NULL/FALSE
assertions all completed; final output `ROLLBACK`.

Full SQL behavior and contract commands:

```sh
docker exec -i supabase_db_p1b1-supabase psql -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -P pager=off < tests/sql/bank_checklist_foundation_behavioral.sql

docker exec -i supabase_db_p1b1-supabase psql -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -P pager=off < tests/sql/bank_checklist_foundation_contract.sql
```

Results: behavioral suite exit 0 with the notice and `COMMIT` shown above; contract suite exit 0
with `DO`.

Concurrent clone: two independent local `psql` sessions used authenticated Admin identity
`40000000-0000-4000-8000-000000000011`; session A held the RPC's row advisory lock while session B
called the same RPC. Both exits were 0 and both returned the same checklist id. Resulting hierarchy
counts were `1 | 1 | 1 | 1`.

Application checks:

| Command | Result |
|---|---|
| `npm run typecheck` | PASS |
| `npx eslint` on the 12 changed P1B TypeScript source files | PASS |
| `npm run build` | PASS; existing outdated Browserslist data and large-chunk advisories only |
| `node --test tests/bank-checklist-foundation.test.cjs` | PASS; 1 test, 1 pass, 0 failures |
| `git diff --check` | PASS |

## NOT RUN and limitations

- Browser smoke tests were NOT RUN; this phase had no usable local browser test environment.
- Full-repository `npm run lint` was NOT RUN. Changed-file ESLint was run on all 12 changed P1B
  TypeScript files; this report does not claim a full-repository lint result.
- The concurrent test ran as two independent local PostgreSQL sessions, not separate browser/API
  requests. It proves RPC lock serialization under simultaneous PostgreSQL calls.
- The baseline is the recovered/local P1A2 migration replay documented in P1B.1, not a hosted data
  dump. Counts and identities used by these behavior tests are synthetic and disposable.

## Defects, corrections, and files changed

The ambiguous `urutan_tampil` error was a test query defect. It was corrected by qualifying the
item-order column with alias `i`. Runtime authorization diagnostic evidence also showed that the
earlier “other Team” assertion had not switched away from Team A's JWT. The test now sets Team B's
identity before asserting zero visibility and zero changed rows. These are fixture/query corrections;
no Product/RLS implementation defect was found, and no production code or migration was changed.

Files changed in P1B.1.2:

- `tests/sql/bank_checklist_foundation_behavioral.sql`
- `docs/reports/BANK-CHECKLIST-P1B2-VALIDATION-REPORT.md`
- `PROJECT_STATUS.md`

The already-existing P1B implementation files and additive P1B.1 migrations remain uncommitted
workspace changes from prior phases; P1B.1.2 did not modify those files.

## Migration and SQL artifact SHA-256

| Artifact | SHA-256 | P1B.1.2 change |
|---|---|---|
| `supabase/migrations/20261211090000_bank_checklist_foundation.sql` | `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` | Unchanged |
| `supabase/migrations/20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` | `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf` | Unchanged |
| `supabase/migrations/20261215100000_fix_team_responsibilities_trigger_record_access.sql` | `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5` | Unchanged |
| `tests/sql/bank_checklist_foundation_behavioral.sql` | `387153472dfb8e9efc0140faf565d04eafa126966b046d87c3bd3bcb9e442683` | Updated query and runtime identity fixture assertions |
| `tests/sql/bank_checklist_foundation_contract.sql` | `e38dd91d63108ebbfb6e24c40f1ebe88402d17feff760a7e4b065dfe897d47be` | Unchanged |

**Isolation confirmation:** all database work in this phase used the disposable local PostgreSQL
container. Staging and Production were not accessed or modified.
