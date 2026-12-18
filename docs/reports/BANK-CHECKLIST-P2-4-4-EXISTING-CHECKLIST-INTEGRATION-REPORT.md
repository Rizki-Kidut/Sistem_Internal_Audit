# P2.4.4 — Existing Checklist Integration Gap Analysis & Master Bank Linkage

**Review type:** Read-only repository architecture review  
**Repository:** `Rizki-Kidut/Sistem_Internal_Audit`  
**Reviewed commit:** `c02724f9754c18b3c6344d95dbdf3897bc494a7e`  
**Review date:** 2026-12-17  
**Scope:** System, Manufacturing/Shift, Product audit checklist runtime and checked-in migration history. No source, migration, status, or database changes were made. This report is the sole file created by this task.

## 1. Executive summary

The approved Master Bank design can be integrated additively while retaining the existing audit checklist headers, hierarchy, local item UUIDs, Finding links, and runtime execution paths. Those existing tables already function as working copies and should remain authoritative at runtime.

The current repository does **not** implement immutable published Master revisions or source-revision pins. The current System bank is mutable and process scoped; Product uses mutable template hierarchy; Manufacturing uses one mutable bank. System clone is split across client requests and is not atomic. Manufacturing and Product use transactional SQL clone functions, but clone from mutable bank rows and do not pin a published revision. Manufacturing also has a client-side “sync bank” path that can add items after creation.

The local snapshots provide a good compatibility base, especially for Manufacturing and Product. System questions are copied as text and remain locally readable, but have only a nullable `bank_item_id` provenance FK (`ON DELETE SET NULL`). Findings point to local checklist item UUIDs and reports/read models query those local IDs. Preserve those identifiers and add provenance alongside them.

Existing policies and triggers intentionally limit auditors to execution-field updates; structural changes are currently Admin-oriented. Current delete flows physically delete local checklist rows (subject to Finding delete protection), and no structural audit-event ledger exists. Completion checks every current row, without active/deactivated semantics. Product’s “Selesai” validation checks phase evidence, not question answers; final audit completion separately checks every Product item. `reopen_audit_execution(uuid)` has no reason parameter or Admin role check in its function body and no completion/reopen event history. These are direct gaps against the approved contract.

**Conclusion:** This repository review is **not ready for final database contract approval or migration**. A typed, additive linkage design is recommended, but hosted schema/migration-ledger verification and read-only data reconciliation are prerequisites. Product Owner decisions remain for exact process mapping, Product stream/template mapping, lifecycle authority/statuses, and promotion details.

## 2. Repository baseline and commit SHA

- HEAD: `c02724f9754c18b3c6344d95dbdf3897bc494a7e`.
- Active source and migrations are root `src/` and `supabase/migrations/`; nested `project/` was excluded.
- At inspection, `git status --short` showed pre-existing untracked P2.4 reports (`P2.4.1`, `.2`, `.3`, and working-copy review) and `supabase/.temp/`. These were left untouched. Their presence means the working tree was not clean before this report.
- Required baseline documents were read: `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, P0/P1B/P2 reports, and P2.4.1–P2.4.3 reports. Earlier reports are treated as hypotheses and cross-checked against current source/migrations.
- Checked-in history contains `20261211090000_bank_checklist_foundation.sql` and a manufacturing snapshot backfill migration, but no revision/stream/published-revision tables. A migration file in Git does not establish what is deployed.
- No hosted Staging or Production database, migration ledger, or records were accessed in this phase.

## 3. Existing checklist architecture map

| Family | Existing audit header | Existing audit items/hierarchy | Existing Master Bank | Clone method |
|---|---|---|---|---|
| System | `public.checklists` (`row_id` → `audit_instruction_rows.id`) | `public.checklist_items` (`checklist_id` → header); all question/execution values live here | `public.checklist_bank_items`, keyed to `proses` through nullable `proses_id`; `kelompok_ipo` supports General-like values but rows are process scoped | `createChecklistFromRow()` in `src/services/checklistService.ts`: insert header, select passed bank items matching `row.proses_id`, bulk insert local items in a later request |
| Manufacturing/Shift | `public.checklist_manufaktur_shift` (`row_id` → instruction row) | `public.checklist_manufaktur_items` (`checklist_id` → header); `jenis_checklist` retains Plant/Shift pairs on the header | `public.checklist_manufaktur_bank_items`, shared; unique `(bagian, nomor)` | `create_manufacturing_checklist_from_row(uuid)` SQL RPC: transactionally creates header plus copies active bank items; `initializeManufacturingItemsFromBank()` later reconciles/adds from current mutable bank on the client |
| Product | `public.checklist_produk` (`row_id` → instruction row) | `checklist_produk_fase` → `checklist_produk_categories` → `checklist_produk_items`; runtime preserves Template → Phase → Category → Item meaning (categories are snapshot rows; item also carries category snapshot linkage) | `checklist_produk_bank_templates` → `_phases` → `_categories` → `_items`; template carries `proses_id`, status, `versi` | `create_product_checklist_from_template(uuid,uuid)` SQL RPC clones active matching template and hierarchy atomically; no-template path inserts only a header from client |

Every family is keyed back to its existing `audit_instruction_rows` row and `kode_audit`; Product and Manufacturing creation require locked/assigned team context via flow/triggers. This linkage should remain. No new runtime checklist header is justified.

## 4. Actual service/component/RPC dependency map

### System

- Active worklist: `src/components/pages/ChecklistAuditPage.tsx`; its routed detail calls `ChecklistTab` in `src/components/pages/instruksi-audit/ChecklistTab.tsx`. System execution is `src/components/pages/pelaksanaan/SystemAuditExecutionPanel.tsx`.
- `ChecklistTab` loads current mutable bank data using `getChecklistBankItems()`, and its create action calls `createChecklistFromRow(row, seksiList, auditorList, bankItems)`.
- `createChecklistFromRow()` in `src/services/checklistService.ts` creates a header through `saveChecklist()` and then inserts matching active process bank rows to `checklist_items`. There is no transaction spanning these calls and no DB duplicate guard for System headers/items visible in the inspected schema.
- `saveChecklistItemPreparation()` performs direct client update/insert; `deleteItem()` performs direct physical delete. `getGeneralChecklistItems()` filters `kelompok_ipo === General`; General is currently selected from the same process-scoped rows, not a shared stream. `groupItemsBySubProses()` intentionally excludes General from process groups.
- `saveSystemQuestionExecution()` directly updates only `hasil` and `komentar_auditor`; the UI requires both for an evaluated question.

### Manufacturing

- Active editor: `ManufacturingChecklistPanel` embedded in `ChecklistTab`; execution: `ManufacturingAuditExecutionPanel`.
- Create button calls service `createManufacturingChecklistFromRow()` → RPC `create_manufacturing_checklist_from_row(p_row_id)`.
- RPCs are defined/replaced in `20260820130000_create_batch5c_manufacturing_shift_checklist.sql` and `20261211090000_bank_checklist_foundation.sql`. The later body uses advisory transaction locking, idempotently returns an existing header, and inserts items from the active mutable bank.
- Panel `syncBank()` calls `initializeManufacturingItemsFromBank()` which reads active bank plus existing `bank_item_id`s, then inserts missing rows. This is an additional client initialization pathway and can import newer bank content into an already-created audit.
- Bank and item preparation CRUD are direct service table operations. Manufacturing item content is snapshotted into `bagian_snapshot`, `target_audience_snapshot`, `nomor_snapshot`, `klausul_snapshot`, `item_pemeriksaan_snapshot` by `20261211090000_bank_checklist_foundation.sql` trigger/backfill. Runtime UI, Finding service and later blocker function can read these snapshots.

### Product

- Active editor: `ProductChecklistPanel` embedded in `ChecklistTab`; completion/execution are handled by execution services and `auditExecutionService.ts`.
- The UI permits either selecting a mutable active template or explicitly creating an empty checklist. `createProductChecklistFromRow()` calls RPC only with a template; without one it inserts a header with no phases/items.
- `create_product_checklist_from_template()` is SECURITY INVOKER, takes an advisory lock, checks row type/team and template status/process, returns an existing checklist if present, then copies template/header metadata, phases, category snapshot rows and items in one database transaction.
- Product snapshots include header template name/version, phase chart/standard snapshots, category text/guidance/tool/criteria/sample snapshots, and local item text/category links. Existing structure must remain hierarchical.
- Phase/item/header save/delete is direct service CRUD with client-side Draft checks and database triggers for lifecycle restrictions. Evidence upload uses private Storage and separate metadata update/cleanup calls.

### Cross-family consumers

- `src/services/auditExecutionService.ts` aggregates the three existing local working-copy tables for progress and calls `complete_audit_execution` / `reopen_audit_execution` RPCs.
- `src/services/findingService.ts` resolves labels/details from local item UUIDs in all families. `findings.source_item_id` is a scalar polymorphic source ID; each local item also has `finding_id`.
- `finding_source_context(text,uuid)` in `20261211090000_bank_checklist_foundation.sql` reads local checklist values. Manufacturing source context uses the local `klausul_snapshot`; the P1B-era function previously joined mutable bank text, which later migration replaces.
- Report services and Form003/agenda/report SQL use instruction rows, Findings, and local checklist structures. P2.4.3 cited `internalAuditReportService.ts`, `daftarKetidaksesuaianService.ts`, and `rangkumanHasilAuditService.ts`; these paths must continue reading local snapshots and should never substitute current Master rows for an old audit.

## 5. Existing Master Bank linkage assessment

**Verified facts**

- System bank rows have `proses_id`, `sub_proses`, `kelompok_ipo`, order, number, clause, question, subquestions and mutable status. `checklistBankService.ts` directly creates/updates rows or toggles status. RLS currently restricts bank writes to Admin under `20261211090000_bank_checklist_foundation.sql`.
- General-like rows are not enforced as exactly three, shared, immutable, or globally ordered. The runtime helper treats “Pertanyaan Umum” as a category among local rows. It is not the approved shared General stream.
- Manufacturing has one shared mutable bank and import provenance fields; no revision header/stream pin exists.
- Product has mutable templates/hierarchy and a `versi` string, not an immutable publication revision. No schema constraint enforces exactly three Product streams or excludes Product SMT.
- There are no audit header columns/FKs for source revisions in any of the three families.
- Master references such as `bank_item_id`, `bank_template_id`, `bank_phase_id`, `bank_category_id` coexist with local data, but they do not identify an immutable published revision.

**Assessment:** the current mutable banks can serve as legacy/import inputs during a controlled transition, but cannot be treated as published revision history. Do not backfill fabricated revision IDs.

## 6. Revision reference design comparison

| Option | Strengths | Costs/risks | Assessment |
|---|---|---|---|
| References directly on existing family headers | Simple reads and atomic pin with clone; no extra per-audit relationship row. System can store two separately named typed FKs (`general_revision_id`, `process_revision_id`); Manufacturing/Product each one FK. | Header table alteration; nullable legacy references; table-specific FK targets required. Does not enforce “both System refs set together” without a check/trigger. | Good if all refs are stable, direct typed revision entities; smallest approach. |
| Separate typed source-link tables | Keeps headers untouched; can attach source role and audit history. | An extra row and uniqueness/role constraints; polymorphic audit header risks unenforced FK if a generic `audit_id` can point to three header tables. Typed tables or separate FK columns are required, reducing simplicity. | Valid when future multi-source/version history is needed, but larger than needed now. |
| Family-specific source-reference tables | Each table has an enforceable FK to its corresponding audit header and a typed FK to revision. Clean separation and can enforce required System dual refs with one row. | Three extra tables/joins and more RLS policies; relationship row creation must be in same clone transaction. | Safest typed linkage, but unnecessary extra schema if direct header FKs suffice. |

**Recommendation:** add nullable, typed, immutable provenance references to the existing audit headers: System `general_revision_id` and `process_revision_id`; Manufacturing `manufacturing_revision_id`; Product `product_revision_id`. Each column must FK to the matching family revision table (no polymorphic FK). Add a constraint/trigger for System: both are null for unreconciled legacy rows or both point to valid published revisions at clone time. Enforce pin immutability after creation. If the revision model must support multiple successive source sets per same header, use typed link tables instead; current business rules call for one atomic source pin at creation, so header fields are smaller and clearer.

## 7. Recommended minimal integration architecture

Keep current audit headers/items as runtime working copies. Introduce family-specific immutable revision snapshots in the Master layer and reference those revisions from existing headers. Clone each selected published revision into the existing local tables in one DB transaction. Keep local item UUIDs generated independently; retain existing bank IDs as nullable provenance/compatibility only. Do not make audit read paths join revision tables for question content.

A revision snapshot should preserve source hierarchy/order and stable bank entity identifiers as provenance. For Product, revision rows retain template/phase/category/item hierarchy. For System, General and each of 21 process streams are distinct streams and source references. Revision-aware clone functions should verify stream key, publication status, audit type/process mapping, and idempotency under a lock. RLS should expose only approved reads and route structural writes/publication through narrow RPCs with role, assignment, lifecycle, and row locks checked inside the transaction.

## 8. System General + Process dual-revision clone design

1. Resolve the audit row’s authoritative Master Process ID; reject missing/ambiguous mapping before writing.
2. Lock/serialize on the instruction row and reject or return an already existing checklist according to one documented idempotent contract.
3. Select current Published `SYSTEM_GENERAL` revision and the matching `SYSTEM_PROCESS` revision. Validate exactly 3 General items and that process revision contains no General-category records.
4. In one transaction insert the existing `checklists` header with both revision IDs, then copy three General items and ordered process items into existing `checklist_items`. Generate local UUIDs. Persist full local question/subquestion text and ordering; map source bank ID where available without using it as local PK.
5. Verify both revisions remain published/immutable under transaction and source association belongs to expected stream. If either revision fails validation, rollback header, both item sets, and pins together.
6. Runtime `getItemsByChecklist()` continues reading local `checklist_items`; `getGeneralChecklistItems()` partitions by General category. The approved General rows become immutable structurally; process/local rows follow agreed team edit contract.

Do not copy General into process revisions or add General three times. Current legacy `pic_proses`, `item_monitoring_jelas`, and `kondisi_pencapaian_target` header fields overlap some prior General semantics and require content reconciliation before retirement or display changes.

## 9. Manufacturing revision linkage design

Use one shared `MANUFACTURING` stream revision across both `AuditManufaktur` and `AuditShift`, consistent with current shared bank behavior. Extend `create_manufacturing_checklist_from_row()` so, inside its existing transaction and advisory lock, it selects the applicable published revision, pins it on `checklist_manufaktur_shift`, and copies revision content into `checklist_manufaktur_items` snapshots. Keep Plant/Shift selection and header snapshots as they are.

Remove client-side `initializeManufacturingItemsFromBank()` as an initialization authority after the revision clone is live; otherwise a later mutable bank can be mixed into a pinned audit. If an approved explicit “add from bank” feature remains, it must add audit-local items with revision provenance from the pinned revision (or mark manual) and be audited. Preserve `bank_item_id` for compatibility; do not load runtime content by joining current bank. Existing snapshot columns support this, but legacy rows with null snapshots need reconciliation/backfill classification.

## 10. Product hierarchical revision linkage design

Retain Product hierarchy Template → Phase → Category → Item in revision storage and in the existing local runtime hierarchy. Map the approved stream mapping to one resolver: Injection; LA/Assembling; Surface Treatment. Product SMT must be rejected. Current `proses_id`-to-template relation is not enough evidence that all mappings are correct; require PO-approved mapping.

Extend the template clone RPC contract to accept/resolve a published Product revision, verify it is the applicable stream and the instruction row mapping is allowed, pin `product_revision_id` on `checklist_produk`, and clone header/phase/category/item local snapshots atomically. Do not flatten categories into a generic question table. Preserve existing phase/category snapshot relations and local item IDs. The existing no-template path creates an empty header; policy decision is needed whether future creation must always clone a published revision or whether empty/manual audit checklists remain allowed as a special explicit path. Do not silently remove the path before legacy and workflow review.

## 11. Local UUID and Finding compatibility analysis

**Must remain stable:** `checklist_items.id`, `checklist_manufaktur_items.id`, `checklist_produk_items.id`, Finding UUIDs, `findings.source_item_id`, local `finding_id`, report references and existing header/hierarchy UUIDs.

Revision/master IDs are provenance only. New local rows receive new local UUIDs. No `UPDATE id`, item replacement, delete/reinsert migration, or FK redirection is needed for revision pinning. Existing `findings.source_item_id` is polymorphic and intentionally points to the local family item ID; the typed `source_type` disambiguates it. Existing `finding_id` FKs use `ON DELETE RESTRICT`; delete guard triggers prevent removal when a Finding is linked. Those protections must remain.

System local text has no explicit snapshot-suffix columns but is itself copied onto the local row and read directly. Its `bank_item_id` is `ON DELETE SET NULL`, so local data remains readable after master row deletion but provenance may disappear. Manufacturing has explicit text snapshots and P2.4.3 migration backfilled them, although this source review cannot verify hosted completeness. Product stores local content and category/phase snapshots. Finding labels/details in `findingService.ts` use local values, so new Master revisions must not replace those reads. Reports and SQL helpers must likewise remain local-first.

Historical local rows without revision pins remain valid legacy snapshots. Keep their text, IDs, and Finding links; classify provenance as Verified legacy source only where source is directly evidenced and exact, Inferred source where reconstructed from current bank/snapshot matching, otherwise Unknown. Never fabricate a historical Published revision.

## 12. Team Editing and RLS gap analysis

**Current policy/trigger facts from checked-in migrations**

- `20260825160109_enforce_identity_scoped_audit_access.sql` defines Admin-all policies for checklist headers/items. Auditor SELECT is instruction-row scoped. Auditor item UPDATE policies exist only to allow execution, and `guard_identity_execution_mutation()` rejects structural column changes.
- `guard_identity_execution_insert()` in `20260825170649_create_finding_review_workflow.sql` rejects auditor inserts containing preparation/Finding values and limits Admin from inserting execution values. `20260922144500_fix_execution_insert_guard_dispatch.sql` fixes dispatch across the three item tables.
- Bank write policies are Admin-only. This is consistent with auditors being prohibited from Master Bank mutation.
- `20260822090000_create_batch6b_audit_execution.sql` protects working copies after audit completion. Family-local “Selesai” protections also exist. Current local delete APIs physically delete rows when allowed; item Finding constraints/guards block deletion for linked evidence.
- `audit_instruction_rows` assignment access uses `auditor_can_access_instruction_row`; current policy terminology and helpers emphasize assigned Auditor/Lead access but do not permit their structural writes.

**Required gaps**

- Both Lead and Assigned Auditor need equal structural rights within assigned audit while editable. Existing policies/triggers expressly reject this.
- Append-only question creation and invariant order are not enforced; `urutan_tampil` can be supplied/updated by client and direct CRUD is used.
- Deactivation is not represented as a soft state with mandatory reason. Delete is physical except Finding-linked cases.
- General question immutability is not enforced as a distinct class in table/RPC policy.
- Structural changes have no append-only actor/timestamp/before-after audit trail.
- Existing `is_admin_identity()` policy is broad Admin CRUD on working copy and could permit modifying General rows absent specific guard.

**Recommendation:** narrow SECURITY DEFINER RPCs (or equivalent trusted DB transaction boundary) for add, edit, deactivate and approved field changes. Each locks the instruction row; validates assigned team membership (Lead/Assigned Auditor equally), current lifecycle and structural invariants; rejects General mutation; appends at the end; requires deactivation reason; retains rows as inactive; inserts immutable event records atomically. Keep direct table policies from granting broad insert/update/delete. Separate Admin read/review and controlled promotion RPC permissions from audit-team edits. Do not solve this by broad grants.

## 13. Completion and reopening gap analysis

| Family | Current authoritative behavior | Gap vs approved requirement |
|---|---|---|
| System | `audit_execution_blockers()` in `20260822090000_create_batch6b_audit_execution.sql`, refined `20260822110000_refine_batch6b_checklist_execution_separation.sql`, checks a checklist exists, nonzero items, and each current item has result/observation; Finding completeness also applies for A/B/C. | No active/deactivated predicate, no guaranteed three immutable General rows, no distinction between General/Process; all rows block, and unknown question deletion/change semantics. Validation is in DB for final completion, UI progress independently recomputes from all rows. |
| Manufacturing | DB blocker requires header `Selesai`, nonzero items, and every local item result/observation; A/B/C Finding requirements apply. Service/UI status and execution readiness checks add another layer. | No deactivation exclusion or structural event semantics. Older blocker versions joined mutable bank for labels; later foundation uses snapshots. No published revision pin. |
| Product | `checklist_produk.status='Selesai'` trigger validates at least one phase and evidence per phase. Final row completion blocker separately requires checklist status, nonzero items, and every item judgment/result; NG requires category and Finding. | Product status trigger does not check question answers; final completion does. No active/deactivated semantics. UI `validateProductChecklistCompletion()` only checks phase/evidence. Multiple layers can report different readiness. |

Completion/reopen is serialized by locking the instruction row in `complete_audit_execution()`. Completion history is not an event/history table in these functions. `reopen_audit_execution(uuid)` also locks but accepts only row ID, does not require a reason or inspect Admin identity in the function body; checked-in grant history includes authenticated execution. This does not meet approved Admin-only, reasoned reopen with retained completion history and explicit `Reopened` state.

**Recommended contract:** one server-side completion RPC locks the instruction row and checks every active local question for required execution fields; checks exactly three mandatory active General rows for System and both source pins; requires valid published pin pair for new audits; includes all active added local questions; excludes deactivated rows; validates Finding prerequisites; then records a completion event/state atomically. Reopen is a distinct Admin-only RPC requiring nonblank reason, preserving prior event/history and setting explicit reopened lifecycle status. UI and progress call the same blocker/read contract but are not authoritative validators.

## 14. Admin review and promotion integration

Add a review panel to the existing `ChecklistAuditPage`/family detail, visible only to Admin. Read the existing audit-local rows plus immutable structural event ledger and show Added/Modified/Deactivated, before/after values, reason, actor, timestamp, audit QA/source row, process or family stream, and source revision. This is an extension of current checklist UI, not a new menu.

For selective promotion, Admin selects accepted event(s) or field deltas from the audit copy; a narrow promotion RPC validates that source audit and event are readable, source revision is known, target stream matches, and target draft is current. It applies approved deltas to the one active Draft (or creates it under existing import lifecycle), preserving source audit and all other audits. Promotion is a copy into a Draft only; publication remains separate explicit Admin action. If draft is stale relative to Published, require rebase/review before accepting. PO decisions remain for who may propose, rationale requirements, conflict resolution, and event-level vs item-level acceptance.

## 15. Legacy migration and reconciliation requirements

No current live records were inspected. Source code and checked-in migration files cannot establish actual hosted counts, deployed constraints, or completed backfills. Before any hosted migration, authorized read-only reconciliation must:

1. Verify deployed schema, RLS/grants, function definitions and migration ledger against checked-in history; identify out-of-band dashboard changes.
2. Export read-only counts and keys for all three headers/items, current bank entities/statuses, process IDs/names, Product templates/hierarchy, Manufacturing snapshot nulls, Findings/local source IDs, and report references.
3. Check multiple headers per instruction row, duplicate/ambiguous General candidates, current/legacy System General header fields, unknown process mappings, Product template-to-process ambiguity, Manufacturing null/mismatched snapshots, and orphaned or polymorphic Finding sources.
4. Produce a reviewed reconciliation map. Assign `Verified legacy source`, `Inferred source`, or `Unknown source`; do not describe inferred/current matches as historical Published revisions.
5. Keep all local audit content, UUIDs, FK relationships and report references intact. Backfill only nullable provenance/snapshot values with documented evidence; unknown stays null/unknown.

Recommended legacy handling: new nullable typed source reference columns; new clone paths require pins; legacy rows remain without pins and continue through local snapshots. Do not force every existing row to point to a fabricated revision. If a provenance classification column is chosen, it must be explicit and additive.

## 16. Risk register

| Risk | Severity | Evidence / consequence | Mitigation |
|---|---|---|---|
| No hosted schema or ledger verification | Critical | Checked-in migrations can diverge from Staging/Production; additive FK/function migration may fail or collide | Read-only ledger/schema/data reconciliation before migration approval |
| System header/item partial creation | High | Client header insert and later item insert are separate requests; failed second call leaves empty header | One transaction RPC creates header, pins both revisions and copies both streams |
| Mutable bank enters pinned audit after create | High | Manufacturing `syncBank()` client reconciliation; mutable template/banks | Remove or constrain sync path; all clone sources immutable revision |
| Finding/history UUID breakage | Critical | `source_item_id` points to local item IDs and FK relationships are restrictive | Keep local rows/IDs; add provenance only; tombstone/deactivate rather than delete |
| Auditor structural edit access mismatch | High | RLS/trigger allow execution only; broad policy changes risk cross-audit access | Narrow assignment/lifecycle-aware RPCs and immutable edit events |
| General content duplication or drift | High | Current process-scoped General-like bank rows and legacy header fields | Reconcile data; shared stream exactly three; validate pair atomically |
| Product stream/process mapping error | High | Existing template process IDs do not prove approved stream mapping | PO-approved mapping table/resolver and rejection of SMT Product |
| Completion semantics inconsistent | High | Family UI/service checks differ from DB final blocker; no deactivation state | Single server contract and consistent display of blockers |
| Reopen lacks authorization/reason/history | High | Current RPC takes only row UUID and lacks explicit Admin check/reason/event | Explicit Admin RPC with required reason and append-only lifecycle event |
| Manufacturing snapshot source gaps | Medium/High | Migration backfill exists but hosted completeness unknown; old rows may have null snapshots | Read-only null/source reconciliation; preserve local row values |
| Product manual-empty path | Medium | No-template creation creates header only and bypasses revision snapshot | PO decision on whether it remains an explicit supported path |
| Existing reports read mixed live/upstream values | Medium/High | Report assembly includes current instruction/team context while checklist content local | Audit call sites; keep checklist/Finding sources local; define final report freeze semantics |

## 17. Recommended additive migration sequence

1. **Prerequisite only:** authorized read-only deployed schema/ledger and data reconciliation; approve stream/process mappings and unresolved PO decisions.
2. Add stream/revision tables and typed immutable family snapshots, with RLS, privilege revokes, lifecycle guards and validated Admin import/publish RPCs. Initial import can publish R1 only after explicit review; later imports create/update one Draft and never auto-publish.
3. Add nullable typed source revision FKs to existing audit headers. Add integrity rules for System dual references and pin immutability. Leave legacy rows null.
4. Add atomic revision-aware family clone RPCs. System one RPC copies General + Process and sets both pins. Manufacturing/Product RPCs set one pin and copy audit-local snapshots. Preserve existing idempotency contract and local UUID generation.
5. Reconcile/backfill explicit legacy source classes and any snapshot gaps. Never invent historical revision numbers. Validate counts, references and Finding/report reads before switching UI calls.
6. Add structural change event table(s) and narrow assignment/lifecycle-aware editing RPCs; represent local deactivation with reason and stable order. Add Admin review/promote-to-Draft RPCs after PO authorization decisions.
7. Centralize server completion/reopen contract; add history events and explicit Reopened lifecycle. Keep reporting and Finding refs unchanged.
8. Remove mutable bank clone/sync runtime paths only after verified cutover, call-site audit and rollback plan. Retire old mutable entities only in a later separately approved phase.

No destructive rewrite of historical migrations is recommended. The order above is architectural; actual order must be recalculated against deployed ledger before implementation.

## 18. Test and acceptance matrix

| Area | Required acceptance evidence |
|---|---|
| System streams | Exactly 21 process streams; exactly one immutable shared General stream with 3 ordered items; process streams contain none; all process mappings valid |
| System clone | Concurrent duplicate create is idempotent; General + process pins and local rows commit or rollback together; copied content/order correct; no duplicate General |
| Manufacturing clone | One shared revision across both applicable row types; one import initializes one stream; pin+header+snapshot rows atomic; no client mutable-bank sync mixing |
| Product mapping/hierarchy | Exactly Injection, LA/Assembling, Surface Treatment; SMT rejected; template/phase/category/item hierarchy, order and snapshots preserved |
| Local identity/Finding | Existing row UUIDs and Finding UUID/source/FKs unchanged; new item UUIDs are local; reports/Finding labels continue after Master edit/deactivation |
| Editing/RLS | Lead and Assigned Auditor can edit only assigned editable audit; equal rights; append-only additions; no reorder; General immutable; deactivation requires reason; immutable event has actor/time/audit/checklist/op/before-after/reason; no cross-audit access; no bank writes |
| Completion/reopen | Active questions in every family required; exactly 3 General required; deactivated excluded; local added included; all answer order permutations accepted; completion race serialized; Admin-only reopen requires reason and preserves history |
| Promotion | Admin review appears in existing checklist screen; selective approved deltas go only to matching Draft; source/other audits unchanged; stale Published base requires rebase review; explicit publish required |
| Legacy | Verified/inferred/unknown classes reconcile; unknown stays unpinned; no local IDs/Finding/report references change; snapshot nulls handled without deleting data |
| Database security | RLS/policies, function owner/security/search path/grants and trigger behavior verified on actual target schema; anon denied; narrow RPC authorization tested |
| Runtime/reporting | Checklist, execution, agenda, Finding, CAR/report, print and dashboards still read existing local working copies and preserve historical output |

## 19. Files and database objects requiring implementation-phase changes

**Expected application files (not modified in this review):**

- `src/services/checklistService.ts`, `src/services/checklistBankService.ts`
- `src/services/checklistManufakturService.ts`, `src/services/checklistProdukService.ts`
- `src/services/auditExecutionService.ts`, `src/services/findingService.ts`
- `src/components/pages/ChecklistAuditPage.tsx`
- `src/components/pages/instruksi-audit/ChecklistTab.tsx`
- `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx`
- `src/components/pages/instruksi-audit/ProductChecklistPanel.tsx`
- `src/components/pages/pelaksanaan/SystemAuditExecutionPanel.tsx`, `ManufacturingAuditExecutionPanel.tsx`
- `src/lib/types.ts`, `src/lib/enums.ts`; report/read-model services identified by call-site audit (`internalAuditReportService.ts`, `daftarKetidaksesuaianService.ts`, `rangkumanHasilAuditService.ts`) only if needed.

**Expected database objects (exact names to be finalized after deployed-schema verification):**

- New typed stream/revision/snapshot tables for System General, System Process, Manufacturing, Product; import/draft/publication metadata and canonical digest/version fields.
- Nullable FKs on `checklists`, `checklist_manufaktur_shift`, `checklist_produk` for revision pins; System two columns and pair validation.
- Revision-aware clone RPCs replacing/augmenting `create_manufacturing_checklist_from_row` and `create_product_checklist_from_template`; new atomic System clone RPC.
- Structural change event table(s), deactivation/reason fields on local question rows, DB helper guards/RPCs and scoped grants/policies.
- Completion/reopen lifecycle events and revised `audit_execution_blockers`, `complete_audit_execution`, `reopen_audit_execution` authorization/validation contract.
- Updated triggers/functions which currently prevent Auditor structural edits, enforce immutable General, prevent delete of historical evidence, or read mutable Master rows.

Do not add any of the above until reconciliation and PO decisions are complete. Do not alter `findings.source_item_id`, local item PKs, existing Finding FKs or Product hierarchy.

## 20. Open questions requiring Product Owner decisions

1. Confirm the exact 21 System Master Process IDs/names and authoritative mapping from `audit_instruction_rows.proses_id` to each stream.
2. Confirm that existing legacy “Pertanyaan Umum” and the three header fields do not contain additional General question meaning; approve reconciliation treatment.
3. Confirm Product mapping: which Master Process maps to Injection, LA/Assembling and Surface Treatment; confirm no Product SMT and whether multiple templates live within one stream.
4. Confirm Product audits may still be created empty/manual, or whether every new Product checklist must pin a Published stream revision.
5. Define exact statuses in which structural edits are allowed, and whether both Lead/Assigned Auditor can edit after preparation is marked ready but before audit execution begins.
6. Confirm lifecycle representation for Reopened and who may mark an audit Complete; approved text specifies Admin-only reopen but not explicit completion role.
7. Confirm event retention and whether reason is required for every edit or only deactivation/manual override.
8. Define promotion submitter rights, review granularity, required rationale, conflict/rebase policy, and how a promoted delta merges with an existing Draft.
9. Confirm whether revision pins are immutable for the lifetime of a checklist, including after reopen.
10. Define report freeze semantics for derived upstream fields versus checklist/Finding local snapshots.

## A. Final response summary

### A. Overall conclusion

- **Ready for final database contract?** No. The additive linkage direction is clear, but deployed schema/ledger verification and legacy reconciliation remain unresolved.
- **Blocked?** Migration readiness is blocked on hosted read-only reconciliation and product mappings; implementation authorization is explicitly not granted.
- **Product Owner decisions required?** Yes; see Section 20.

### B. What can be reused without redesign?

- Existing family headers and local runtime tables as authoritative working copies.
- System flat local question representation and local text copies.
- Manufacturing local snapshot columns and existing atomic clone RPC shape.
- Product local template/phase/category/item snapshot hierarchy and transactional clone shape.
- Existing local UUID and Finding/report relationships, execution panels, instruction-row linkage and report consumers.

### C. What must be modified?

- Add typed nullable revision pins to existing headers and immutable published revision storage.
- Replace System client-side create with one atomic dual-revision clone; update Manufacturing/Product clone RPCs to select/pin Published revisions; eliminate mutable Manufacturing sync mixing.
- Implement narrow structural-edit/deactivate/event RPCs and General immutability.
- Unify server completion and Admin reasoned reopen/history semantics; update existing UI/read models to expose progress/review.
- Perform explicit source/snapshot reconciliation before backfill or cutover.

### D. What must not be changed?

- Do not replace the audit working-copy tables with a second runtime checklist system.
- Do not change local item IDs, Finding UUIDs, `findings.source_item_id`, `finding_id`, report references or audit history.
- Do not flatten Product hierarchy or add Product SMT.
- Do not fabricate legacy revision references or rewrite historical Finding/report data.
- Do not alter nested `project/`, execute migrations, or access hosted databases in this review.

### E. Critical risks

- Hosted schema may differ from checked-in SQL.
- System creation currently permits partial header/item state.
- Mutable-bank sync can contaminate an existing Manufacturing checklist.
- Existing Auditor structural edits, deactivation, edit trail and General protection are not implemented.
- Reopen currently lacks explicit Admin/reason/history contract.
- General duplicates and Product/process mappings cannot be safely inferred from repository files alone.

### F. Recommended next phase

A read-only hosted schema/ledger and data reconciliation phase, followed by PO decisions and a finalized typed schema contract. Only after those gates should an implementation phase be authorized.

### G. Exact files created or modified

- Created: `docs/reports/BANK-CHECKLIST-P2-4-4-EXISTING-CHECKLIST-INTEGRATION-REPORT.md`
- Modified: none.
