# P1B.1.1 — Manufacturing Completion Blocker Focused Diagnosis

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Final decision:** `BLOCKER RESOLVED — NEXT TEST BLOCKED`

## Exact reproduction and returned output

The focused fixture ran inside a transaction on the existing disposable local Supabase PostgreSQL
container (`supabase_db_p1b1-supabase`, PostgreSQL image `17.12.0.006`). It created a valid
`AuditManufaktur` instruction row with an active locked Team and a Draft
`checklist_manufaktur_shift` header. Two incomplete rows were inserted: one remained linked to its
original bank item; the other was relinked to `M-03` and then unlinked. The P1B insertion/link
triggers captured the source text and clause; the corresponding live bank wording was changed before
the completion blocker was called.

Exact identifiers from the passing focused reproduction of the original relink/unlink sequence:

| Record | ID |
|---|---|
| Instruction row | `97000000-0000-4000-8000-000000000001` |
| Checklist header | `2e074dfc-16d4-4d63-b331-baceb64804d3` |
| Original linked audit item | `59292c80-f657-47cd-b860-9f57fd7e0a6d` |
| Relinked then unlinked snapshot item | `3b86a76b-1b63-4d23-b040-0eb9f83d3f9a` |
| Original still-linked bank item | `98000000-0000-4000-8000-000000000001` |
| Relinked bank item whose snapshot is retained | `98000000-0000-4000-8000-000000000003` |

The assertion's stale expected label was `Original checklist line one`. After the test relinked the
second audit row to bank item `M-03` and unlinked it, its expected snapshot-backed label was
`Inactive shared item`; `hasil IS NULL` and `hasil_pengamatan IS NULL`. The live bank text was
changed to `Changed current bank wording 3`, while the audit snapshot remained `Inactive shared item`.

Actual SQL output from `audit_execution_blockers('97000000-0000-4000-8000-000000000001')` for this
minimal reproduction:

```text
blocker_count=5
blockers={"Audit belum dapat diselesaikan. Checklist Manufaktur/Shift belum ditandai Selesai.","Audit belum dapat diselesaikan. Item Manufaktur/Shift 'Original checklist line one' belum memiliki Judgement.","Audit belum dapat diselesaikan. Item Manufaktur/Shift 'Original checklist line one' belum memiliki Hasil Pengamatan.","Audit belum dapat diselesaikan. Item Manufaktur/Shift 'Inactive shared item' belum memiliki Judgement.","Audit belum dapat diselesaikan. Item Manufaktur/Shift 'Inactive shared item' belum memiliki Hasil Pengamatan."}
```

The returned array was not empty. Both item-specific messages for the relinked/unlinked row contain
`Inactive shared item`, while the other still-linked row is correctly named `Original checklist line
one`. No message contains the changed live bank wording. `finding_source_context` returned
`Clause Inactive`, the snapshot clause. The focused fixture transaction ended with `ROLLBACK`.

## Root cause

**Primary classification: C. Assertion defect.**

In the full P1B.1 fixture, row `50000000-0000-4000-8000-000000000012` initially copied the
`Original checklist line one…` bank item. The test then changed that audit row's `bank_item_id` to
the third test bank item (`M-03`, source label `Inactive shared item`) and subsequently unlinked it.
The snapshot lifecycle correctly captured and retained the newly linked item's wording. The
completion blocker correctly reported that historical snapshot. The assertion still expected the
earlier label `Original checklist line one`, so it failed despite a correct returned blocker.

No production function, mutation guard, service, or migration is changed in this phase. The test now
asserts the exact judgement and observation messages using the actual row snapshot, and verifies
that the changed bank wording is absent. This keeps the snapshot contract strong without loosening
the assertion to a generic nonempty result.

## Focused regression and P1B checks

| Check | Result |
|---|---|
| Minimal valid blocker fixture and exact array capture | PASS; 3 returned messages |
| Relink/unlink snapshot remains `Inactive shared item` after current bank text changes | PASS |
| Finding context reads `Clause Inactive` snapshot | PASS |
| Corrected full-suite Manufacturing blocker assertion | PASS |
| Manufacturing explicit sync and no historical wording rewrite | PASS; full suite advanced past this section |
| Manufacturing initialization atomic failure rollback | PASS; full suite advanced past this section |
| System tests in full behavioral script | PASS; full suite advanced through System tests |
| `tests/sql/bank_checklist_foundation_contract.sql` | PASS (`DO` completed) |
| P1B migration hash | Unchanged: `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` |

Test artifact SHA-256 values at this report revision:

| Artifact | SHA-256 |
|---|---|
| `tests/sql/bank_checklist_manufaktur_blocker_diagnostic.sql` | `161a7f0f9552935bbe59523841a2456fd649974a73f5fefcaf404715a619ae1f` |
| `tests/sql/bank_checklist_foundation_behavioral.sql` | `258c720016f5071f83331195922a69ac317864b023b03916c0aa853b92d75dd5` |
| `tests/sql/bank_checklist_foundation_contract.sql` | `e38dd91d63108ebbfb6e24c40f1ebe88402d17feff760a7e4b065dfe897d47be` |

## Full behavioral SQL result after correction

The complete `tests/sql/bank_checklist_foundation_behavioral.sql` rerun passed the corrected
Manufacturing blocker assertion, explicit sync assertions, deliberate initializer failure rollback,
and Product template process/status filtering, clone idempotence, hierarchy counts, category/item
separation, and template version checks. It stopped at the next assertion with this exact PostgreSQL
error:

```text
psql:/tmp/behavior.sql:333: ERROR:  column reference "urutan_tampil" is ambiguous
LINE 1: ...SELECT array_agg(sample_requirement_text ORDER BY urutan_tampil)...
```

The failure is in the test query: the sample requirement aggregation joins `checklist_produk_items`
and `checklist_produk_fase`, both of which have `urutan_tampil`. The suite was stopped at this first
subsequent failure as requested. `psql` had `ON_ERROR_STOP=1`; the open behavioral transaction was
rolled back when the script stopped. No statements after line 333 are counted as run.

## Remaining Product and RLS limitations

- The sample raw-text/numeric assertions (`1 pcs`, `1 pce`, `5 Label`, `5 Bucket`, `5 pcs`) and
  phase NULL/false fidelity checks occur after the ambiguous query and are NOT RUN in the full suite.
- Product evidence, execution/judgement, completion, deliberate clone rollback, and runtime
  authorization tests occur later and are NOT RUN.
- Product category snapshot cross-Team visibility, anon restrictions, private helper execution
  denial, and concurrent clone behavior remain NOT RUN.
- Focused blocker SQL uses PostgreSQL owner execution to isolate function semantics from request
  identity/RLS. Runtime authorization was not inferred from this test.
- No Staging or Production systems were accessed or modified. All SQL used disposable local Docker
  PostgreSQL; no hosted migrations were run.

## Files changed

- `tests/sql/bank_checklist_foundation_behavioral.sql` — precise snapshot-derived blocker assertion
  and fixture precondition.
- `tests/sql/bank_checklist_manufaktur_blocker_diagnostic.sql` — minimal focused reproduction and
  regression for blocker label, snapshot immutability, and Finding context.
- `docs/reports/BANK-CHECKLIST-P1B1-1-MANUFACTURING-BLOCKER-REPORT.md` — this report.
- `PROJECT_STATUS.md` — current validation status and next blocker.

No application source or migration changed. The nested `project/` snapshot was not changed. P2
Excel Parser work remains blocked until the ambiguous test query and remaining Product/RLS checks
are completed.
