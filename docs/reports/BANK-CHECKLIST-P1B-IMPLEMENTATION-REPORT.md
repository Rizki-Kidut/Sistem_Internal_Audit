# P1B — Bank Checklist Database Foundation & Historical Protection

**Status:** `IMPLEMENTED_UNVERIFIED — LOCAL REVIEW ONLY`  
**Branch:** `feature/bank-checklist-foundation`  
**Hosted database:** unchanged. The migration has not been applied to Staging or Production.

## Scope and references

Read `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, and the available accepted reports. The
P0 report in this checkout is named
`docs/reports/BANK-CHECKLIST-IMPORT-P0-REPORT.md`; the earlier alias
`BANK-CHECKLIST-P0-REPORT.md` is not present. P1A1 and P1A2 migration provenance reports and the
CSV manifest are present. Work is limited to the active root implementation; the nested `project/`
snapshot was not changed.

This phase adds the reusable database foundation and clone paths. Excel parsing, import batch UI,
and source fixture import are not part of this implementation and remain for the subsequent import
phase. No fixture rows were seeded.

## Implemented changes

### System checklist

- Added nullable `checklist_bank_items.proses_id → proses.id ON DELETE RESTRICT`, retained the
  legacy `proses` text, and backfilled only exact `proses.nama_proses = checklist_bank_items.proses`
  matches with exactly one candidate. Unmatched and duplicate-name matches remain null.
- Added `urutan_tampil` to the reusable bank and audit checklist rows. Copy and UI grouping retain
  question/stage order; General Questions render before stage groups.
- Added `Pertanyaan Umum` to both bank and audit checklist checks, centralized enums, validation,
  manual form options, and copy logic. It remains outside the five IPO groups.
- Bank Checklist UI now requires an explicit Master Proses selection and highlights unlinked legacy
  items for Admin reconciliation. Checklist creation matches only by `proses_id`.

### Manufacturing and Shift

- The existing single shared bank remains unfiltered by process. Both `AuditManufaktur` and
  `AuditShift` continue to initialize from every active shared bank item.
- Added `target_audience`, source workbook/sheet/reference fields, and audit snapshots for section,
  respondent group, number, clause, and multiline item text.
- Backfilled existing bank-linked audit rows from the current bank values. A trigger captures values
  on insertion or when an audit row is linked to a different bank item, while preserving an existing
  snapshot on ordinary updates. Manual rows remain unlinked and their snapshots remain null.
- Manufacturing initialization RPC and explicit bank synchronization write snapshot values.
  Preparation, execution, Finding source labels/context, and completion blockers now use snapshots;
  the app no longer embeds a live Manufacturing bank join for audit rendering.

### Product checklist

- Added process-specific Product templates with the hierarchy Template → Phase → Category → Item.
  Template, phase, category, and item rows have stable UUID keys and source file/sheet/reference
  fields. Template process selection is explicit and restricted to the instruction row's `proses_id`.
- Phase chart and standard/version fields are nullable in the reusable template. Audit phases keep the
  existing non-null chart field for compatibility and add nullable snapshot columns so a blank source
  remains distinguishable. A blank phase `nama_proses` is copied as null.
- Category guidance and category sample guidance live separately from executable items. Cloning
  makes audit-owned category snapshots; only template item rows create executable audit items.
- Raw sample requirement text and optional parsed numeric count/unit are preserved separately at
  category and item level. Item values override category guidance during clone when present. Existing
  integer fields and completion/evidence rules remain intact.
- Added an idempotent, transaction-scoped template clone RPC with row-type, team, active-template,
  and process mapping checks. The existing Product panel offers active templates for the row's
  process and retains the existing empty-checklist path.

## Security findings and policy changes

Read-only Staging inspection verified `public.is_admin_identity()` exists as a stable
`SECURITY DEFINER` SQL function with `search_path=pg_catalog, public`, delegates to
`current_identity_type()='ADMIN'`, and is executable by `authenticated` but not `anon`. The new
policies use that existing predicate. No Production access was used for this verification.

- Product Bank tables have RLS enabled, Admin-only SELECT/INSERT/UPDATE/DELETE policies, explicit
  authenticated grants, and revoked `anon`/`PUBLIC` table privileges.
- System Bank write policies require Admin identity; anonymous write policies/privileges are
  removed. Existing authenticated Admin policy remains compatible.
- Product audit category snapshots are readable by Admin, lead auditors, or auditors authorized for
  the owning instruction row. Writes are Admin-only. RPC functions use fixed search paths and
  restricted execute grants; the new Product clone RPC is `SECURITY INVOKER`.
- Manufacturing audit and Product audit snapshots follow the current audit row authorization
  policies. The Manufacturing initializer remains invoker-security and its anonymous execute grant
  is revoked.

## Migration provenance

One new additive migration was created:

| Local version | File | SHA-256 | Hosted application |
|---|---|---|---|
| `20261211090000` | `supabase/migrations/20261211090000_bank_checklist_foundation.sql` | `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` | Not applied |

The hash is the local file content at this report revision. The migration is not in the remote
ledger and must receive normal migration review/reconciliation before any hosted application. No
historical migration was modified, reconstructed, repaired, or reapplied.

Migration sections, in order:

1. System process FK, exact unique-only text backfill, checklist group constraint, and stable order.
2. Manufacturing respondent/provenance columns, audit snapshot fields/backfill/trigger.
3. Product template hierarchy, indexes, `updated_at` triggers, RLS, audit references and category
   snapshot storage.
4. Atomic Product template clone, shared Manufacturing initializer replacement, Finding source
   context snapshot reads, and snapshot-based audit completion blockers.

## Test and acceptance matrix

| Area | Result | Evidence / limit |
|---|---|---|
| TypeScript | **PASS** | `npm run typecheck` |
| Changed-file lint | **PASS** | ESLint over every changed TypeScript source file |
| Static contract tests | **PASS** | `node --test tests/bank-checklist-foundation.test.cjs` |
| Production build | **PASS** | `npm run build`; existing large-chunk and outdated Browserslist warnings remain |
| Diff whitespace | **PASS** | `git diff --check` |
| Full repository lint | **FAIL** | 16 pre-existing unused-import errors in untouched root files and `project/` snapshot; no changed file is reported |
| SQL schema contract script | **NOT RUN** | `tests/sql/bank_checklist_foundation_contract.sql` requires a local migrated database |
| Migration SQL execution / PostgreSQL parse | **NOT RUN** | Neither `psql` nor Supabase CLI is installed; migration was not sent to a hosted DB |
| Backfill row counts / ambiguous process rows | **NOT RUN** | Would require applying the additive migration; no data was changed |
| Snapshot mutation, Finding, and blocker behavior | **NOT RUN** | Static checks cover wiring only; database behavior needs isolated local integration tests |
| RLS/RPC role impersonation | **NOT RUN** | Requires local Auth/Postgres roles; policy source was reviewed but not runtime exercised |
| Product evidence/completion regression | **NOT RUN** | Existing completion/evidence rules were not edited; end-to-end workflow needs database/browser setup |

Static tests assert the FK/backfill shape, group allowance, shared Manufacturing source selection,
snapshot wiring, Product process routing, category/executable separation, and Admin-only policies.
They do not substitute for PostgreSQL integration tests.

## Risks and unresolved items

1. **Legacy snapshot accuracy:** rows without prior snapshots can only be backfilled from the bank's
   current text at migration time. If the bank changed after an old audit was created, the original
   wording cannot be reconstructed from the current schema. The new snapshots prevent later changes
   from affecting that audit after migration.
2. **Migration is unexecuted:** SQL syntax, grants, RLS behavior, trigger behavior, and row backfill
   counts still require isolated local database validation and code review before hosted use.
3. **Process reconciliation:** exact matches are automated; unmatched or duplicate exact names
   remain null and require Admin decisions through the Bank Checklist UI. No fuzzy match is used.
4. **Template authoring/import:** Product template structures and clone/read services exist, but the
   Excel parser, import preview, full template authoring screens, Manufacturing sheet-conflict
   review, and batch metadata are not implemented in P1B.
5. **Manufacturing provenance population:** schema now stores `source_file`, `source_worksheets`, and
   `source_reference`; actual LA/INJ/SMT/ST worksheet provenance is populated when the P2 importer
   commits the source workbook. It has not been fabricated or seeded here.
6. **Static regression limits:** automated Node tests inspect migration/source contracts; they do not
   prove runtime transaction rollback, concurrent idempotency, or RLS enforcement.

## Exact files changed

- `supabase/migrations/20261211090000_bank_checklist_foundation.sql`
- `src/lib/enums.ts`
- `src/lib/types.ts`
- `src/services/checklistBankService.ts`
- `src/services/checklistService.ts`
- `src/services/checklistManufakturService.ts`
- `src/services/checklistProdukService.ts`
- `src/services/findingService.ts`
- `src/components/pages/BankChecklistPage.tsx`
- `src/components/pages/instruksi-audit/ChecklistTab.tsx`
- `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx`
- `src/components/pages/instruksi-audit/ProductChecklistPanel.tsx`
- `src/components/pages/pelaksanaan/ManufacturingAuditExecutionPanel.tsx`
- `tests/bank-checklist-foundation.test.cjs`
- `tests/sql/bank_checklist_foundation_contract.sql`
- `PROJECT_STATUS.md`
- `docs/reports/BANK-CHECKLIST-P1B-IMPLEMENTATION-REPORT.md`

## Review gate

The local branch is ready for code and migration review, but database behavior is not verified. Do
not infer that Staging or Production has this schema. Before any hosted application, run the SQL
contract and behavioral test matrix against an isolated local database, review the migration against
the P1A2 provenance baseline, confirm the hash above, then follow the reconciled migration workflow.
