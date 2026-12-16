# P1A — Bank Checklist Database Preflight & Dependency Audit

**Status:** Architecture preflight only. No source, migration, hosted schema/data, package, or deployment changes were made. **Scope of live verification:** connected `CertiTrack-Staging` project only. The account exposed `CertiTrack-Staging` (`wlsmqufirefmscjwaoka`) and inactive `CertiTrack-Upgrade-Test`; no Production project was listed.

## Executive decision

**READY WITH CONDITIONS.** P1B can proceed as additive design/migration work after (1) authoritative Production project/access and its migration ledger are available, (2) Admin selects the System workbook's `proses.id`, and (3) Admin decides whether Manufacturing multiline subprompts are one checklist item or children. Manufacturing applicability is confirmed: one shared canonical bank for LA, INJ, SMT, and ST. Before applying any migration, reconcile repository migrations against the target project; a migration filename is not proof of application.

This report distinguishes **verified repository facts**, **verified Staging facts**, **inferred risks**, and **unresolved items**. The accepted P0 report and actual fixture inspection remain the source for workbook cell-level evidence; this preflight did not alter that report.

## 1. Hosted schema and migration reconciliation

### Verified repository / procedure

- Root `supabase/migrations/` contains 65 SQL files. The history is additive in practice and project closeout documents say applied migrations are immutable; corrections are added as new migrations.
- `PROJECT_STATUS.md` and `docs/*staging*verification*` record manual Staging migration application/verification and Vercel Preview/browser verification. They do not establish Production parity.
- There is no root `supabase/config.toml`, no checked-in schema snapshot/generated Supabase DB types, no `.github/workflows` migration job, and no package script for migration status/deploy. `package.json` scripts are app build/lint/typecheck/dev/preview only. Supabase CLI is not available in this workspace.
- Repository filename identity does not consistently match remote ledger identity. The local history has a same-basename pair at `20260918174500_...form014...sql` and `20260918175500_...form014...sql`; Staging reports separate ledger names `fix_batch9b_form014_final_trigger_dispatch` and `_v2`. Three local filenames also contain doubled `.sql.sql` suffixes/embedded timestamps. Therefore compare exact migration **version, ledger name, SQL content/hash, and resulting schema**, not count or basename alone.

### Verified connected Staging facts

- Supabase `list_migrations` returned 66 Staging ledger entries, latest `20260928100047 add_form003_check_completion_date`. This is a ledger fact, not proof that each live object has the intended definition or that Production matches.
- Read-only live catalog inspection verified `checklist_bank_items` exists, has 0 rows in this Staging project, stores process as text and has no `proses_id`; `kelompok_ipo` is constrained to the five existing IPO labels. `audit_instruction_rows.proses_id` is nullable and references `proses(id) ON DELETE SET NULL` with an index. `checklist_manufaktur_bank_items` and Manufacturing audit items exist. Staging has 21 `proses` rows, 0 instruction rows, and 0 normalized process-name duplicates. `proses` has a unique index on `kode_proses`, but no unique index on `nama_proses` or normalized name.
- The checked-in history includes very permissive early `anon, authenticated` CRUD policies, followed by later identity-scoped policies. The effective live policies and grants must be verified in each target environment before designing Admin-only import authority.
- The Staging `checklist_bank_items` count of zero means there are no staged System bank process values to backfill or validate. It says nothing about Production.

### Unresolved without target DB sessions

Production project/ref, applied migration versions, drift, current table contents, row-level policy/grant state, function definitions, trigger definitions, and production process-name duplicates are not verifiable from the connected projects. Staging ledger presence alone cannot prove migration SQL equivalence. Repository migration files alone cannot prove they were applied.

### Read-only manual reconciliation

For each actual target project, capture `supabase migration list --linked` (or `supabase migration list --db-url "$DATABASE_URL"` against an explicitly approved read-only connection) and compare local/remote versions. Do not use `db push`, `migration repair`, `db reset`, or apply commands during this preflight. Then query the target project:

```sql
-- Remote migration ledger (Supabase-managed schema; availability depends on project/role)
select version, name from supabase_migrations.schema_migrations order by version;

-- Target columns/FKs/indexes/constraints/policies for the bank and audit snapshots
select table_name, column_name, data_type, is_nullable
from information_schema.columns
where table_schema='public' and table_name in
 ('checklist_bank_items','checklist_items','checklist_manufaktur_bank_items',
  'checklist_manufaktur_items','checklist_produk','checklist_produk_fase','checklist_produk_items',
  'audit_instruction_rows','proses') order by table_name, ordinal_position;
select conrelid::regclass as table_name, conname, pg_get_constraintdef(oid)
from pg_constraint where connamespace='public'::regnamespace
 and conrelid::regclass::text in
 ('checklist_bank_items','checklist_items','checklist_manufaktur_items','audit_instruction_rows','proses');
select schemaname, tablename, policyname, roles, cmd, qual, with_check
from pg_policies where schemaname='public' and tablename like 'checklist%';
```

These commands/queries are for manual execution against the intended environment; they were not run against Production. If the migration ledger schema is inaccessible, capture `supabase migration list` output and a schema dump/catalog export instead.

## 2. Manufacturing live-join dependency audit

Search covered active root `src/` and all root SQL migrations, including later functions. The consumers below read current bank values through `bank_item_id`; exact live behavior is verified in repository code/migrations, while the live Staging function definitions were also inspected for the three named functions. Historical applied status of each migration is separately subject to Section 1.

| Consumer | Live bank fields | Use today | Required snapshot field/replacement | Regression test |
|---|---|---|---|---|
| `src/services/checklistManufakturService.ts` — `getManufacturingItems`, `createManufacturingItem`, `updateManufacturingItem`, `initializeManufacturingItemsFromBank` | Relation selects `*`; initializer reads `id`, `urutan_tampil`, `status`; item writes bank ID/order only | Loads/displays checklist and bank management; creates references, does not snapshot bank text | Store `bagian`, `nomor`, `klausul`, `item_pemeriksaan` and respondent/section context at insertion; use snapshot for audit item reads. Keep nullable bank ID as provenance | Change/deactivate bank after checklist creation; old audit and new audit show different correct revisions; manual rows remain valid |
| `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx` — checklist table and bank modal | `bagian`, `nomor`, `klausul`, `item_pemeriksaan`, `status` | Displays live bank and audit checklist; bank CRUD edits reusable source | Audit table reads snapshots; bank modal continues to read live bank | Snapshot remains stable after bank edit; bank CRUD still updates current template |
| `src/components/pages/pelaksanaan/ManufacturingAuditExecutionPanel.tsx` — item renderer | `bagian`, `nomor`, `klausul`, `item_pemeriksaan` | Displays question identity during execution, alongside observation/judgement | Replace relation display with snapshot fields | Execution renders original values after source bank edit/deactivation |
| `src/services/findingService.ts` — `getFindingsByRows` label construction | `nomor`, `item_pemeriksaan`, `klausul` | Displays/source-labels Findings | Build label from audit snapshots | Existing Finding label and source remain stable after bank edit |
| `src/services/findingService.ts` — `getFindingSourceContext` | `nomor`, `item_pemeriksaan`, `klausul` | Supplies Finding reference and source details; clause is used as reference | Read snapshots, never current bank fields | Existing Finding detail/reference remains unchanged after edit |
| SQL `public.finding_source_context(text,uuid)` introduced in `20260821150000_create_batch6a_findings_plor.sql` | `klausul` (bank join); returns Manufacturing source context | Finding reference/detail payload | Replace with snapshot `klausul_snapshot` and text snapshots | RPC context for historical source is identical before/after bank mutation |
| SQL `public.audit_execution_blockers(uuid)` in `20260822090000_create_batch6b_audit_execution.sql`, replaced/refined in `20260822110000_refine_batch6b_checklist_execution_separation.sql` | `item_pemeriksaan` fallback label; also row execution fields | Validates completion and produces blocker labels | Use snapshot question label (fallback to `no_proses_dicek` / generic label only if snapshot is null) | Incomplete-item error identifies original question after bank change |
| SQL `public.create_manufacturing_checklist_from_row(uuid)` in `20260820130000_create_batch5c_manufacturing_shift_checklist.sql`, later replacement in `20260820160000_scope_team_master_by_annual_plan.sql` | Reads active `id`, `urutan_tampil`, `bagian`, `nomor` for order; does not copy text | Creates audit header and initial item references | Copy all snapshot fields within same transaction, in stable order | Create from each supported `tipe_baris`; fields snapshot; nonmatching row type rejected |
| `supabase/migrations/20260825160109_enforce_identity_scoped_audit_access.sql` — `manufacturing_bank_auditor_read` policy | Uses `bank_item_id` relation (not question text) | Authorization: auditor can read bank row if linked to an accessible audit | Do not remove blindly. Reassess bank visibility; audit rendering no longer needs live-bank permission, but Admin bank management and any compatibility callers still do | Non-Admin cannot edit bank; auditor can read authorized audit snapshots without unrelated bank rows |

No view/materialized-view live question join was found in the active migration/source search. Repo hits in System checklist services/types are the separate System bank, not Manufacturing consumers. Table-level RLS joining bank IDs is an authorization dependency, not a content display dependency.

**Historical protection:** snapshots must be inserted on *every* path that adds a bank row, including RPC initialization and explicit “Sinkronkan Bank Aktif”. Bank ID remains nullable provenance and should not be used to render/report historical text. Editing the bank must affect future checklist creation only. Protect completed checklists as today, but also protect in-progress historical content from mutable source joins.

## 3. System process reconciliation

### Verified current relationship

`audit_instruction_rows.proses_id` is an FK to `proses.id`, nullable with `ON DELETE SET NULL`. The System bank has only a text `proses` value and a navigation index `(proses, sub_proses, kelompok_ipo)`; no FK. Bank CRUD/read/matching is in `checklistBankService.ts`, `BankChecklistPage.tsx`, and `checklistService.ts`. `createChecklistFromRow()` loads the process master name by `row.proses_id`, then filters active bank rows by exact string equality `bank.proses === proses.nama_proses`. Process rename/spacing differences can silently omit records; duplicate normalized process names make backfill ambiguous.

Staging read-only query returned 21 process master rows, 0 System bank rows, 0 instruction rows, and no duplicate normalized process names; therefore 0 bank rows require Admin reconciliation in Staging. The live catalog has a unique index on `proses.kode_proses` only; `nama_proses` and normalized names are not constrained unique. Production cannot be inferred. The complete live uniqueness/index definition should be captured per environment.

### Read-only reconciliation query (run on each target)

This returns one row per distinct legacy bank process value with a status and candidate IDs/names. Normalization is intentionally conservative: trim and collapse whitespace, case-insensitive; punctuation/accent/translation differences remain unresolved for Admin.

```sql
with norm_process as (
 select id, nama_proses,
        lower(regexp_replace(btrim(nama_proses), '\s+', ' ', 'g')) normalized
 from public.proses
), norm_bank as (
 select proses, count(*) bank_rows,
        lower(regexp_replace(btrim(proses), '\s+', ' ', 'g')) normalized
 from public.checklist_bank_items group by proses
), matches as (
 select b.proses, b.bank_rows, p.id, p.nama_proses
 from norm_bank b left join norm_process p using (normalized)
)
select proses, max(bank_rows) bank_rows,
       count(id) candidate_count,
       case count(id) when 0 then 'UNMATCHED' when 1 then 'UNIQUE_MATCH' else 'AMBIGUOUS' end match_status,
       jsonb_agg(jsonb_build_object('id',id,'nama_proses',nama_proses)) filter (where id is not null) candidates
from matches group by proses order by proses;

-- Duplicate normalized process master names, including IDs requiring Admin adjudication
select lower(regexp_replace(btrim(nama_proses), '\s+', ' ', 'g')) normalized,
       count(*) process_count, jsonb_agg(jsonb_build_object('id',id,'nama_proses',nama_proses)) candidates
from public.proses group by 1 having count(*) > 1;

-- Existing audit instruction references; confirms null distribution and referenced process names
select r.proses_id, p.nama_proses, count(*) row_count
from public.audit_instruction_rows r left join public.proses p on p.id=r.proses_id
group by r.proses_id,p.nama_proses order by row_count desc;
```

Backfill only when `candidate_count = 1`, inside an additive migration with pre/post counts and FK validation. Do not use `ON DELETE SET NULL` for the new bank FK if the product rule requires master process integrity; recommend `ON DELETE RESTRICT`. Leave unmatched/ambiguous bank rows text-only/null FK and require explicit Admin mapping before enabling ID-based matching. Preserve legacy `proses` text for display/rollback during transition. Do not execute updates in P1A.

## 4. General Questions compatibility matrix

| Layer | Verified current behavior | Minimal safe support for `Pertanyaan Umum` |
|---|---|---|
| DB constraints | Staging constrains both `checklist_bank_items.kelompok_ipo` and `checklist_items.kelompok_ipo` to five IPO values. `20260822110000_refine_batch6b_checklist_execution_separation.sql` defines those lists. | Add the sixth distinct value in a new corrective migration after count/constraint inspection; retain historical values. |
| Types/enums | `src/lib/enums.ts` `KELAMPOK_IPO`, `KelompokIPO`, `KELAMPOK_IPO_LIST` include five values; types use this union. | Add `PERTANYAAN_UMUM` as a sixth group value and label; avoid pretending it is an IPO element (rename generic UI label “Elemen Proses” to “Kelompok Pertanyaan” for the sixth group or conditional wording). |
| Bank service/UI | `checklistBankService.ts` validates against `KELAMPOK_IPO_LIST`; `BankChecklistPage.tsx` renders grouped IPO elements and form select; sorting is lexical DB order. | Validate and import sixth value; explicit stable ordering with General first, followed by source five-group ordering; do not rely on lexical order. |
| Copy to audit | `checklistService.ts` copies `kelompok_ipo`, number/question/clause/subquestions; audit rows preserve values. | Keep same field and copied snapshot; no new nullable “IPO” field needed if semantics are documented as question group rather than actual IPO dimension. |
| Audit UI | `ChecklistTab.tsx` groups rows under every `KELAMPOK_IPO_LIST` member. It nests groups under `sub_proses`, which does not represent general questions before stages. | Add a distinct General group outside/above stage groups (or a nullable stage with explicit General scope); preserve source order and child-prompt structure. For this workbook, question numbers and parent-child prompts are independent from IPO label. |
| Execution / finding / report | System execution and Finding source consume copied question/clause/result fields; group is not the meaning of result or finding category. Completion gates validate existence/evaluation/evidence rather than a particular IPO group (verify target SQL definitions before migration). | Confirm no hidden reports hard-code exactly five labels; group addition should not alter judgement/result rules. Test export/report rendering if group is emitted. |

The safe minimal model keeps `kelompok_ipo` as a legacy column name but broadens its meaning to a question group for compatibility. Long-term normalization can rename it only in a separate non-P1 change; do not conflate general questions with `Input Proses`.

## 5. Minimal Product Bank schema proposal

### Verified current model

`checklist_produk` (audit header) → `checklist_produk_fase` (audit phase, `nama_proses`, non-null `inspection_result_chart` default false, nullable `no_inspection_standard`, evidence JSON) → `checklist_produk_items` (category, integer `jumlah_sampel_minimal`, required item text, tool, criteria, actual sample integer, measurement, judgment). Product execution/findings read audit rows; completion requires at least one phase and evidence on every phase. `ProductChecklistPanel` only edits audit-owned data. `jumlah_sampel_minimal integer` cannot preserve raw fixture forms such as `5 pcs`, `1 pce`, `5 Label`, `5 Bucket`; category guidance also exists separately from named items. Completion/evidence behavior is enforced in SQL and services and must remain unchanged.

### Proposed additive template shape

1. `checklist_produk_bank_templates`: stable ID, `proses_id` FK (`ON DELETE RESTRICT`), source process label, template name/version/status, source workbook/sheet and import batch provenance, timestamps. Unique active/version policy should be explicit, not guessed from a process-only unique key.
2. `checklist_produk_bank_phases`: template FK, phase name/order, nullable `nama_proses` override (needed because source phase process can be absent), nullable chart flag, nullable standard/version, provenance. Avoid copying template process into every phase when derivable; keep phase override only for true phase-level source meaning.
3. `checklist_produk_bank_categories`: phase FK, category label/order, raw category sample guidance, nullable category tool/criteria/sample guidance where source category row actually supplies these. This is necessary because fixture category rows can carry check/tool/criteria/sample data while lacking a named item.
4. `checklist_produk_bank_items`: category FK, item label/order, tool, criteria, **raw sample requirement text** and optional parsed numeric/unit columns only if consumers need arithmetic. Do not discard raw text or assume a numeric unit. Keep item `kategori` derived through category FK.
5. Audit snapshot additions: nullable template/phase/item source IDs plus immutable snapshot data on audit `fase`/`items` (phase labels/process/chart/version; category label/guidance; item/tool/criteria/raw sample requirement). Keep actual `jumlah_sampel`, result, judgment and evidence audit-owned. Source IDs are lineage only and must not drive rendering.

Avoid duplicating template `proses_id` into phase rows unless a phase genuinely overrides process. Keep current `checklist_produk` audit header fields and evidence workflow untouched. Chart/version remain nullable: fixture labels and attachment instructions are not actual values. Admin must decide if category rows with check content are first-class guidance or actual executable checks; source semantics cannot be safely inferred.

## 6. Import architecture, security, atomicity

### Recommendation

Use **client-side parsing for preview only, followed by a single Admin-guarded atomic RPC commit** for each approved import batch. A server-side staging service is unnecessary for the current small, fixed set of workbook layouts; a persisted row staging table adds cleanup, RLS, partial-state and retention burden. Add a batch metadata record in the same transaction as imported rows. If workbook size/cell limits are later exceeded, revisit row staging or server parsing.

### Security and behavior

- Admin-only import authority, enforced both in UI and at the database boundary. Reuse current identity helper only after verifying its deployed name/semantics. RPC must check authenticated identity using a trusted Admin predicate, use explicit `search_path`, validate type/schema/version/process mappings and row counts, and be non-executable by `anon`/`PUBLIC`; authenticated execute is safe only with internal authorization. Direct INSERT/UPDATE policies must not let non-Admins bypass RPC.
- RLS enabled on import batch and template/bank tables. Admin CRUD; auditor access limited to authorized audit snapshots. Import provenance metadata is Admin-readable. Do not store workbook binary or personal/session header data in import rows by default.
- Preview is deterministic and side-effect free: parser returns normalized candidate rows, source coordinate, warnings/conflicts, duplicate grouping and proposed actions. Commit revalidates all constraints server-side; no client-supplied “trusted” parse result.
- Batch metadata: format/type, file SHA-256, parser/schema version, source filename (sanitized), worksheet list, chosen process mappings, importer user/time, counts, status, and resulting bank/template revision. Unique idempotency key on format + file hash + target mapping + parser version. Re-import same key returns no-op/existing result; changed file/mapping is a new batch. Conflicts require explicit Admin resolution, never silent overwrite.
- One transaction inserts metadata and every row/revision. Any validation/constraint error rolls back the entire batch. Provide explicit “new revision” vs “update existing” behavior; do not mutate historical snapshots. Persist an import batch only on success (or separately log a failure record if that log itself cannot misrepresent committed rows).
- Provisional safe limits pending actual fixture byte measurement: compressed upload ≤10 MiB, expanded workbook ≤50 MiB, ≤20 sheets, ≤100,000 non-empty cells. Reject encrypted, macro-enabled, malformed, external-link and zip-bomb-like workbooks; bound formula evaluation (do not execute formulas), strings and parser time. Show actual file limits in UI. Fixture count is 1+4+3 sheets; the narrow expected sheet names/layouts can be checked. Final caps need Admin acceptance and measured parser behavior.

## 7. Exact additive migration plan (proposed, not created)

1. **P1B — compatibility/schema foundation:** nullable `checklist_bank_items.proses_id` FK to `proses(id)` with `ON DELETE RESTRICT`; index; retain text during backfill. Add safe unique-normalized backfill only for exact one-candidate names, report unmatched/ambiguous records, do not update ambiguous rows. Expand System bank/audit item group checks to include `Pertanyaan Umum`; create explicit order helper in app, not a DB enum. Keep `checklist_manufaktur_bank_items` process-independent: do not add or require `proses_id`, and do not filter by `audit_instruction_rows.proses_id`. Add source hierarchy plus worksheet provenance (LA, INJ, SMT, ST) at canonical question/import-lineage level; import the shared set once, but compare question content, clause, hierarchy and order across sheets on every import. Conflicts block automatic merge pending review. Add audit snapshot columns; backfill snapshots from existing bank joins where non-null, preserving null/manual items. Add constraints/indexes after duplicate/null profiling. Migration replaces RPC definitions so both `AuditManufaktur` and `AuditShift` copy every active shared-bank question and its snapshot. Add Product template header/phase/category/item tables, FKs/indexes, RLS/grants; no automatic fixture seed until mapping approval.
2. **P1B corrective function/security migration:** replace `create_manufacturing_checklist_from_row`, explicit bank-sync path remains service-side but writes snapshots; replace `finding_source_context` and `audit_execution_blockers` to read audit snapshots. Retain identity guards and per-row type checks. Any RLS policy changes are additive/replacement with verified Admin helper, no anon import writes.
3. **P2 import metadata/RPC migration:** `checklist_import_batches` (Admin-only RLS, file hash/schema version/counts/mapping/status/actor/time) and guarded atomic commit RPC(s) once parser payload contracts are fixed. Unique idempotency constraint. No row staging table initially.
4. **P3/P4 only if needed:** additional revisions/versioning constraints or atomic template clone RPC, based on reviewed UX. No destructive changes or rewrites of applied historical migrations.

Before each target apply: capture migration ledger, schema/constraints/policies/functions, counts and snapshot content; after apply compare. The Supabase Staging ledger/repository mismatch must be reconciled first.

## 8. Exact implementation file/function list

### P1B database/historical protection

- New additive `supabase/migrations/<timestamp>_bank_checklist_foundation.sql` (System process FK/group; Manufacturing hierarchy/snapshots; Product template tables; constraints/indexes/RLS).
- New additive `supabase/migrations/<timestamp>_bank_checklist_snapshot_functions.sql` (replace `create_manufacturing_checklist_from_row`, `finding_source_context`, `audit_execution_blockers`; any associated policy changes).
- `src/lib/enums.ts`, `src/lib/types.ts`.
- `src/services/checklistBankService.ts`, `src/services/checklistService.ts` (`createChecklistFromRow`, grouping/sort/validation), `src/services/checklistManufakturService.ts` (initializer/manual sync/CRUD snapshot writes), `src/services/findingService.ts` (labels/context), `src/services/checklistProdukService.ts` (template clone/snapshot).
- `src/components/pages/BankChecklistPage.tsx`, `src/components/pages/instruksi-audit/ChecklistTab.tsx`, `ManufacturingChecklistPanel.tsx`, `ProductChecklistPanel.tsx`, `src/components/pages/pelaksanaan/ManufacturingAuditExecutionPanel.tsx`.
- `PROJECT_STATUS.md` only when implementation starts/ends, per repository rules.

### P2 parser/preview and import commit

- `src/components/pages/BankChecklistPage.tsx`; new `src/components/pages/bank-checklist/ChecklistImportWizard.tsx` plus three format-specific preview/parser modules (separate parsers); `src/services/checklistImportService.ts`; new additive import batch/RPC migration; `src/lib/types.ts`; relevant Admin authorization helper integration. Do not share one permissive “generic sheet parser” across formats.

### P3/P4 workflow integration

- P3 template UX and validated import: Bank Checklist page and new bank-checklist components, three parser modules, import service, import RPC migration.
- P4 copy/lineage/workflow: `src/services/checklistService.ts`, `checklistManufakturService.ts`, `checklistProdukService.ts`, `findingService.ts`, `ChecklistTab.tsx`, `ManufacturingChecklistPanel.tsx`, `ProductChecklistPanel.tsx`, `ManufacturingAuditExecutionPanel.tsx`, plus additive clone/constraint migration if required.

## 9. Regression test matrix

| Area | Acceptance/regression case |
|---|---|
| Migration parity | For each target, ledger and resulting schema reconcile; migration is additive; no production writes during preflight; migration is repeat-safe where project conventions require it. |
| Process FK | Unique normalized legacy process maps once; unmatched/ambiguous remain unresolved; null audit row process remains valid; deleting referenced process is restricted; System creation uses FK and no exact text equality. |
| General questions | `Pertanyaan Umum` passes service/DB validation, is rendered separately before process stages in source order, and copied checklist/execution/finding retain it; each five IPO group keeps existing behavior. |
| Manufacturing snapshots | Create and sync snapshot bank values; mutate/deactivate/delete bank source; old checklist, execution, Finding labels/context and blocker messages remain unchanged; new checklist uses current bank revision; manual item remains supported. |
| Manufacturing multi-sheet | LA/INJ/SMT/ST identical question sequence yields one canonical set with provenance retained for all four source sheets; no fourfold duplication and no process filtering; audit header differences excluded; future conflicting clause/audience/hierarchy/order/text blocks automatic merge and require review. |
| Product template | Process-specific selection; phase order/chart/version null handling; category-level guidance and items survive clone; raw sample forms/units preserved; execution sample/result fields start empty; completion evidence checks unchanged. |
| Import security/atomicity | Non-Admin UI/API/RPC denied; anon denied; malformed/oversized/conflicted import has zero committed rows; successful import + batch metadata atomic; same hash/mapping idempotent; different target mapping is distinct; rollback on late row failure. |
| Parsing | Fixture coordinates/header variants, merged cells, continuation rows, hidden rows, formulas, blank values and repeated print headers follow P0 verified parser requirements; unsupported layout errors identify sheet/cell. |
| Audit type routing | Imported items copied only to matching `AuditInstructionRow.tipe_baris`: System/Reguler, Manufacturing/AuditManufaktur, Shift/AuditShift, Product/AuditProduk; no cross-type checklist creation. |

## 10. Risks and Admin decisions

1. **Production visibility:** no Production project/session is available in the connected account. Obtain authorized project/ref and read-only migration/catalog evidence before production-specific backfill counts or any apply.
2. **Staging migration drift:** 65 local files vs 66 ledger entries and filename/name variations require a version-by-version reconciliation; names/counts alone are insufficient.
3. **System process mapping:** the workbook’s “Manajemen Manufactur Awal” label does not identify a unique structured process code. Admin must select the canonical process row; no automatic fuzzy mapping.
4. **Manufacturing applicability — resolved:** Admin confirmed the actual checklist is shared across LA, INJ, SMT, and ST; one canonical bank, imported once, no bank process FK/filter, and shared active items copied to both `AuditManufaktur` and `AuditShift`. This is a product requirement, not an unresolved decision. Future imports still compare all four source worksheets and block conflicts for review.
5. **General question hierarchy:** current audit item shape can retain question group and parent/sub-question fields, but current UI assumes stage→IPO; General must not be hidden in a stage or coerced to Input.
6. **Manufacturing question hierarchy/source interpretation:** preserve source hierarchy and content exactly; whether mixed multiline subprompts remain a single item or split into children is unresolved because splitting changes checklist counts and completion semantics.
7. **Product category row meaning:** category header rows contain useful tool/criteria/sample content, sometimes without an item label. Admin confirms whether they are executable inspection steps or guidance nodes.
8. **Product phase process inheritance:** handover phase process cell is blank in actual fixture. Admin decides null/phase override vs inherit template process; importer must not silently inherit.
9. **Current RLS:** early migrations opened anon CRUD and later identity migration reworks policies. Verify effective target policies/grants and function ACLs before adding import authority.
10. **Snapshot completeness:** snapshot paths must include RPC and manual sync; service-only coverage is incomplete. Existing completed-checklist guards do not protect text read through mutable bank joins.
11. **Parser limits:** caps are provisional until measured against fixtures, browser parser behavior, and ZIP expansion safety.

**Final recommendation: READY WITH CONDITIONS.** Begin P1B only after target-environment migration reconciliation and the Admin decisions above. This report is the only file created for P1A; no P1B implementation was started.
