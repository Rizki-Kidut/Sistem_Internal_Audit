# P2.1 — Excel Checklist Import Parser Architecture Review

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Decision:** `ARCHITECTURE APPROVED WITH OPEN DECISIONS`

This is a design review only. No parser, UI feature, database schema, migration, or hosted database
change was made.

## 1. Current architecture findings

- The active implementation is root `src/`, with React/Vite and Supabase access organized under
  `src/services/`. The nested `project/` directory remains an older snapshot and was not inspected
  as an implementation target or changed.
- `BankChecklistPage` manages only the System bank. Its Import and Export buttons are disabled
  placeholders. `checklistBankService.ts` has CRUD and grouping helpers but no import API.
- Manufacturing bank editing is currently inside the Manufacturing checklist panel; its service
  has bank CRUD and initialization/synchronization behavior. Product checklist UI selects an active
  Product template for the instruction row's `proses_id`; no Product Bank authoring/import UI exists.
- `package.json` has no XLSX/Excel parser dependency and no general workbook/file import utility.
  Product evidence upload uses the `audit-evidence` bucket and is unrelated to bank import.
- P1B added `proses_id` and stable order for System. Product has the reusable hierarchy
  Template → Phase → Category → Item, source-reference JSON on those levels, nullable phase
  compatibility fields, and raw sample text plus optional count/unit. Manufacturing retains one
  shared bank and now has `target_audience`, `source_file`, `source_worksheets`, and
  `source_reference`. Its audit rows carry immutable historical source snapshots.
- System `checklist_bank_items` currently has no persisted import-source reference or source-label
  field. Product and Manufacturing have source-reference fields, although they do not provide a
  common import-batch identity or source-document-number column.
- System's `metode_verifikasi_default` is `NOT NULL DEFAULT 'Observasi'` in the existing schema,
  while the current System bank service's payload sends `null` when the field is omitted. An import
  writer must omit this field to use the DB default or provide the existing non-null default; it
  must not send explicit NULL. This pre-existing service/schema mismatch should be verified and
  addressed separately before relying on that service for import writes.
- System, Manufacturing, and Product Bank write policies are Admin-only after identity scoping.
  Product Bank has no anon table privileges; Product clone is authenticated-only and
  `SECURITY INVOKER`. Product audit category snapshots are readable to Admin, Lead Auditor, or
  auditors authorized for their owning row, while mutations are Admin-only. P1B.1.2's runtime
  authorization evidence is in the P1B2 validation report.

### Workbook inspection

The three workbooks under `tests/fixtures/checklist-import/` were inspected as OOXML ZIP packages
using Python standard-library ZIP/XML readers; no parser package was installed or added. The files
were valid `.xlsx` packages and contained no formulas in the inspected source workbooks.

| Workbook | Observed sheets and detail |
|---|---|
| `CL FY 2026 - QA-06 (Manufactur Awal).xlsx` | Sheet is `QA-05`; the document number cell is `QA-06`. This is a real sheet/document distinction. Rows also contain evaluation/auditor-note columns that must not become bank content. |
| `Check List FY 2026 - Manufactur Fact 1 + Shift 1.xlsx` | Sheets `LA`, `ST`, `SMT`, `INJ`. The question/context values in the inspected B/H columns match across all four after excluding repeated table headings. Import one canonical shared bank, retain all contributing sheet/row provenance, and still compare sheets on each import. |
| `Check List Audit Produk (Laporan) - Factory 1.xlsx` | Sheets `PO`, `EVA`, `LA`; includes Tahap Produksi and Fase Penyerahan blocks. The `EVA` sheet has literal sample-column values `()` at S38 and `@` at S40. These are source values to surface, not silently blank out. |

The fixture README describes alternate sample fixture filenames, while the actual checked-in files
use the names above. Detection therefore must inspect workbook structure, not trust filename alone.

## 2. Recommended parser architecture

Use **one shared workbook intake/parser core plus three format-specific adapters**. Do not implement
three unrelated file readers, and do not flatten all formats into a single question-row hierarchy.

```text
Selected .xlsx
   ↓
File gate / workbook integrity checks
   ↓
Shared workbook reader (sheets, cells, merges, addresses, raw values)
   ↓
System adapter | Shared Manufacturing adapter | Product adapter
   ↓
Typed intermediate representation + diagnostics
   ↓
Process mapping + duplicate and business validation
   ↓
Admin preview and explicit confirmation
   ↓
One server-side transactional import RPC (future phase)
```

The shared core should read the OOXML workbook once, expose exact sheet/cell coordinates, track
merged ranges, and collect workbook metadata. Each adapter owns its own sheet signatures, row-state
machine, hierarchy interpretation, field mapping, and diagnostics. Merged-cell propagation must be
explicit adapter behavior; the reader must not forward-fill every blank cell globally.

Parsing must remain pure and separate from persistence. Recommended modules are a workbook/file
intake helper under `src/lib/checklistImport/`, three adapter modules there, a validation/duplicate
module, and a new service used only for import RPC calls. React components should use that service
and never call Supabase directly.

A browser Web Worker is preferable for workbook decoding so malformed or large workbooks do not
block the React page. The initial source files are under 204 KiB, but size and expansion limits still
need to be enforced before parsing.

No parser package is present today. Keep the adapter contract library-independent until P2.2
dependency review selects and pins a maintained version from an approved distribution channel.
Merged-cell support and strict parser-error behavior are required; for example, SheetJS documents
merged-range metadata and notes that worksheet parse errors are suppressed by default unless strict
error handling is enabled. Its own security-advisory page lists CE advisories. ExcelJS also has
recent advisories affecting its streaming reader/writer APIs through 4.4.0. These facts do not
select a package; they make version, source, license, and advisory review a release gate.
[SheetJS merge handling](https://docs.sheetjs.com/docs/csf/features/merges/),
[SheetJS parse options](https://docs.sheetjs.com/docs/api/parse-options/),
[SheetJS security advisories](https://cdn.sheetjs.com/advisories/),
[ExcelJS advisory](https://github.com/advisories/GHSA-66pw-fcw9-5qqq).

## 3. Normalized intermediate representation

Use a discriminated format union with shared provenance and diagnostics, and separate structures
for System questions, shared Manufacturing items, and Product hierarchy. Example design (not
implemented code):

```ts
type ImportFormat = 'SYSTEM' | 'MANUFACTURING_SHARED' | 'PRODUCT';
type Severity = 'ERROR' | 'WARNING' | 'INFO';

interface SourceWorkbook {
  fileName: string;
  fileSize: number;
  sha256: string;
  detectedFormat: ImportFormat;
  sheetNames: string[];
}

interface SourceRef {
  sheetName: string;
  rowNumber: number;
  cellAddresses: string[];
  contributingRows?: number[]; // clause headings, wrapped/multiline continuation rows
  sourceDocumentNumber: string | null;
  originalSourceLabel: string | null;
  rawCells: Record<string, { present: boolean; value: string | number | boolean | null }>;
}

interface Diagnostic {
  code: string;
  severity: Severity;
  message: string;
  sourceRefs: SourceRef[];
  field?: string;
}

interface ImportPreview<T> {
  schemaVersion: number;
  workbook: SourceWorkbook;
  processMappings: Record<string, string>; // source scope/sheet -> selected proses_id
  records: T[];
  diagnostics: Diagnostic[];
}

type SystemItem = {
  kind: 'system-item'; source: SourceRef; displayOrder: number;
  stage: string; pic: string | null; group: string; sourceGroupLabel: string;
  clause: string | null; questionNumber: string | null;
  parentQuestion: string; supportingPrompts: Array<{ text: string; source: SourceRef }>;
};

type ManufacturingItem = {
  kind: 'manufacturing-item'; sourceRefs: SourceRef[]; displayOrder: number;
  sharedBank: true; section: string; respondentGroup: string | null;
  clause: string | null; questionNumber: string | null; questionText: string;
};

type ProductTemplate = {
  kind: 'product-template'; sheetName: string; mappedProsesId: string | null;
  templateName: string | null; templateVersion: string | null; phases: ProductPhase[];
};
interface ProductPhase {
  source: SourceRef; displayOrder: number; phaseName: string;
  processName: string | null; inspectionResultChart: boolean | null;
  standardVersion: string | null; categories: ProductCategory[];
}
interface ProductCategory {
  source: SourceRef; displayOrder: number; name: string; guidance: string | null;
  tool: string | null; criteria: string | null;
  sampleRequirementText: string | null; sampleCount: number | null; sampleUnit: string | null;
  items: ProductItem[];
}
interface ProductItem {
  source: SourceRef; displayOrder: number; text: string;
  tool: string | null; criteria: string | null;
  sampleRequirementText: string | null; sampleCount: number | null; sampleUnit: string | null;
}
```

Each record retains filename/hash, sheet, row/cell references, source document number, source label,
raw values, display order, and parent/child identity. The values `null`, empty cell, empty-string cell,
and literal text such as `()`/`@` must remain distinguishable in `SourceRef`. Adapter-normalized
nullable fields may use null for an absent source value, but the source-cell state stays available
for preview and provenance. Warnings/errors always point to their source cells/rows.

## 4. Format-specific parsing rules

| Format | Parsing behavior |
|---|---|
| System | Detect General Questions before the four stage headings. Parse stage and PIC from stage headings; preserve IPO heading and original label. Map the source Risk and Opportunity group to repository `Analisa Risiko`, while storing the original label. Keep a parent question distinct from indented/supporting prompts: parent becomes `pertanyaan_utama`, prompts remain ordered `sub_pertanyaan`, not separate questions. Keep clause and question number separate. Ignore evaluation and auditor-note cells as execution data. Preserve source order so General Questions precede the four stages. Read document number from the workbook header separately from tab name; the fixture has QA-06 in the header and QA-05 as the tab. |
| Manufacturing/Shift | Require/review the LA, ST, SMT, and INJ sheets. Interpret the shared checklist once. Compare normalized source question/context values across all supplied sheets; for equal content create one bank record with all sheet/row references. A mismatch between sheet content is a blocking conflict requiring correction/selection; never create four process-specific banks. Carry Section A/B and respondent-group context into `bagian` and `target_audience`. Clause-only heading rows set context for later question rows and remain part of provenance. Extract a leading question number only into a separate field while retaining full raw question text. Exclude observation, evaluation, and audit-result columns. Preserve row order. |
| Product | Parse each PO/EVA/LA sheet into its own process-specific template only after explicit Master Process selection. Detect both Tahap Produksi and Fase Penyerahan, preserving null, false, and populated phase chart/standard values. Parse category guidance separately from executable item rows. Only unambiguous item rows create executable `ProductItem` records. Keep multiline criteria and source wording. Preserve sample text exactly; parse count/unit only for an unambiguous simple number-plus-unit form, and keep both parsed fields null for mixed/ranged/qualified text. Do not infer a process from tab name or the text in a process cell. Exclude result and judgement columns. Surface `()` and `@` with exact cell references and raw values. |

Specific sample text such as `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`, and `5 pcs` can retain the
numeric part and unit because each is a single unambiguous pair. Text containing alternatives,
ranges, qualifiers, or ambiguous punctuation remains unchanged in the raw field and receives no
parsed count/unit unless an explicit reviewed rule is added later.

## 5. Source fidelity rules

- Raw source strings are immutable inputs to parsing. Trimming, case-folding, punctuation removal,
  spelling correction, unit normalization, and whitespace collapsing may be used only for duplicate
  comparison, never for imported values.
- Record the original source label alongside any repository mapping. In particular,
  `Risk and Opportunity` maps to `Analisa Risiko` without losing its original wording.
- Keep source document number, filename, worksheet name, and row/cell references as separate values.
  Never substitute filename or sheet title for a document number.
- Preserve parent questions, prompts, clause headings, respondent group, phase/category/item
  relationships, and their order.
- Preserve `NULL` versus `FALSE`; do not supply chart defaults while parsing. Preserve blank cell
  state in source provenance, even where the domain column is nullable.
- Keep raw sample text and parsed count/unit as independent fields. Do not translate or normalize
  units. Category sample guidance stays at category level; item-level values override at clone time
  according to the already-validated P1B behavior.
- Keep literal `()` and `@` as their raw source values and surface them for review. Never silently
  reinterpret them as empty, NULL, or a number.
- Do not evaluate formulas. No formula cells were observed in the three current fixtures. A formula
  in a bank-content cell should block import unless a later approved rule defines safe cached-value
  behavior. Formula cells in execution-only columns remain excluded.
- Never import evaluation, observation, judgement, audit note, or evidence values as reusable bank
  content.

## 6. Preview UI workflow

Recommend a dedicated Admin-only Checklist Bank Import wizard launched from the existing Import
entry point (which is currently a disabled placeholder), with a format selector for System,
Manufacturing/Shift Shared Bank, and Product. This avoids using audit execution screens to author
reusable bank data and gives Product/Manufacturing imports a clear home.

1. Select one `.xlsx` file. Show filename, byte size, SHA-256, detected format/confidence, sheets,
   hidden/extra sheets, and source document numbers. Let the Admin override format only when an
   adapter can validate the selected structure.
2. Run parsing locally and show each sheet's row count, parsed record count, skipped execution
   columns, and warnings/errors. Every displayed record links to original sheet and row/cells.
3. Show a grouped hierarchy preview: System stage/group/parent/prompts; Manufacturing shared
   section/respondent/clause/items; Product template/phase/category/items.
4. Require one explicit Master Process mapping for the System workbook. Require a separate mapping
   for every Product sheet. Show source process text only as a hint; never preselect a mapping from
   a similarly named label. Manufacturing has no process mapping and requires the explicit
   confirmation: “Import once into the shared Manufacturing Bank for AuditManufaktur and AuditShift
   (LA, ST, SMT, INJ).”
5. Provide duplicate and sheet-comparison views. Let an Admin correct mappings and unambiguous
   field-classification issues in a preview overlay. Keep raw values visible, mark every override,
   require a reason for a raw-value edit, and rerun validation after every change.
6. Enable Import only when blocking errors are zero, all required mappings are selected, and the
   Admin has confirmed any warnings. Show an import receipt with batch ID, inserted/no-op counts,
   mappings, and source references. Do not silently re-import or overwrite rows on retry.

Preview state should remain in memory, not `localStorage`, browser URLs, analytics, or application
logs. Reloading the page should require choosing the file again.

## 7. Validation severity

| Severity | Import behavior | Examples |
|---|---|---|
| ERROR | Blocks import until corrected and revalidated. | Wrong extension/signature, corrupt/encrypted/unsupported workbook, failed integrity checks, unrecognized or missing required sheet/header, missing process mapping, required source question/item missing, ambiguous parent/category/item classification, conflicting Manufacturing sheet content, conflicting duplicate identity, formula in bank-content cell, unsupported hierarchy. |
| WARNING | Import allowed only after explicit Admin confirmation; raw value remains unchanged. | Literal `()` or `@`; source document and worksheet label differ; sample text cannot be parsed numerically but raw text is preserved; repeated exact rows within a single sheet; extra/hidden sheet intentionally excluded; unexpectedly blank optional source value. |
| INFO | Displayed but does not require confirmation. | Execution columns intentionally ignored; exact existing bank item will be a no-op; workbook has no formulas in mapped bank cells. |

NULL/FALSE distinctions are valid source values and do not become warnings by themselves. A format
adapter must not downgrade an error to a warning simply to allow partial import.

## 8. Process mapping strategy

- System: one required `proses_id` selected for the workbook; apply it to every imported System row.
  `General Questions` still belong to that process but remain their own checklist group. Do not
  resolve by legacy process text, filename, or source-sheet name.
- Product: one required `proses_id` per PO/EVA/LA sheet, stored on that sheet's template and
  revalidated against active Master Process records at import. Displayed process text helps the
  Admin decide but is not the mapping. A tab name alone is insufficient.
- Manufacturing/Shift: no `proses_id` is attached to this shared bank. Import each canonical source
  item once and retain provenance to all equal LA/ST/SMT/INJ copies. Both audit types continue to
  initialize from the same active bank.

## 9. Duplicate handling

Use stable comparison keys for detection, not to mutate source text. Show the key, both raw records,
and source references before an Admin decides.

- Manufacturing's database already has unique `(bagian, nomor)`. Across the four expected sheets,
  matching content is one shared item with multiple provenance references; conflicting content at
  the same key blocks import.
- Product template uniqueness is `(proses_id, nama, versi)`; preserve NULL version rather than
  synthesizing a year. Same key and identical content is a no-op; same key and changed content is a
  conflict requiring a new approved version/name or an explicit skip.
- System has no natural-key unique constraint. Detect likely duplicates using mapped process,
  stage/sub-process, group, question number, parent text, and source prompts. Exact duplicates are
  preview warnings; different text at the same candidate key blocks until resolved. Do not fuzzy
  merge or delete existing rows.
- Repeated identical rows inside one sheet are shown, not silently removed. The expected copies
  across Manufacturing sheets are the one exception, and are collapsed only after sheet equality is
  checked.
- An exact existing bank record can be an idempotent no-op. Never update an existing bank record
  automatically. Changed source content should create a deliberate new version/row or be skipped;
  Admin review must not rewrite audit-owned historical snapshots.
- Use an idempotency key derived from source SHA-256, format, and canonical process mappings so a
  retry of the same reviewed batch does not duplicate data. A changed mapping produces a different
  import identity.

## 10. Transactional import design

1. Parse and validate the whole workbook before any write. Build an immutable reviewed payload and
   hash it along with the mapping choices.
2. Submit the entire workbook payload in one authenticated RPC. A Product workbook contains three
   mapped sheets, so those templates must commit together or not at all. Manufacturing's shared
   bank items and source provenance must likewise be one transaction.
3. Revalidate the Admin identity, `proses_id` existence/status, payload schema/version, required
   values, duplicates, unique keys, and idempotency key server-side. Browser preview is not trusted
   as authorization or business validation.
4. Acquire an import-batch advisory lock for the idempotency key, check for an existing completed
   batch, then insert batch/provenance and bank records inside the same PostgreSQL transaction.
   Use explicit no-op/conflict outcomes; never implicit `ON CONFLICT DO UPDATE` bank edits.
5. Roll back all batch/header/hierarchy/provenance writes on any failure. Return structured record
   counts and conflict/source identifiers. Store only a successful import receipt.
6. Existing audit checklists and snapshots are not import targets. New bank rows affect future
   checklist creation/cloning only. Never trigger an explicit Manufacturing synchronization or
   otherwise rewrite historical audit wording as a side effect of import.

The database needs an additive migration before implementation for an import-batch identity and
durable row provenance. At minimum, the design must persist batch hash, format, filename, source
document, Admin identity, mapped process IDs, timestamps, and one-or-more source sheet/row/cell
references per bank record. System currently has no source-reference fields; either add typed
provenance fields there or use an Admin-protected typed source-link table. Manufacturing and Product
already have source-reference JSON, which can remain the row-level data while the batch ledger
provides a common audit trail. Decide retention of the raw workbook separately; the initial design
does not retain raw binaries.

## 11. Security assessment

- Gate the page and Import button to `ADMIN` in the app. This is a usability guard only; the server
  RPC must call the authoritative `is_admin_identity()` check. Do not treat a hidden button or
  `user_profiles` value in browser state as sufficient authorization.
- Parse entirely in browser memory for the initial small workbooks. Do not upload source files to
  Supabase Storage. Drop references and clear preview state on cancel, logout, file replacement, or
  completion; do not write workbook contents or sample text to logs.
- Accept only `.xlsx` initially. Treat the extension and browser MIME as hints: check the ZIP
  signature and OOXML package members, reject encrypted/malformed packages and macro-enabled
  content, and validate parser-reported workbook integrity. A nonstandard `application/octet-stream`
  browser MIME may be allowed only when signature and package checks succeed.
- Proposed provisional bounds: 10 MiB compressed upload, 50 MiB aggregate uncompressed entries,
  20 worksheets, 20,000 nonempty rows, and 100,000 nonempty cells. Enforce bounds before/while
  decoding and in the parser worker. These values are initial safeguards and need confirmation
  against expected future workbook size.
- Reject external content/macros; do not evaluate formulas or external links. Bound ZIP expansion,
  XML entity/structure size, worksheet dimensions, row indexes, and parser time. Abort parsing on
  resource thresholds and present a clear blocking diagnostic.
- Use a private future import RPC with a fixed `search_path`, `SECURITY INVOKER` where the table
  grants/RLS support it, explicit authenticated EXECUTE only, and Admin-only RLS. Revoke anon and
  PUBLIC execution. If a controlled `SECURITY DEFINER` function is later required, justify it
  separately, fix its search path, and test as runtime roles.
- Do not reuse `audit-evidence`; it has Product evidence path semantics and audit-row authorization.
  If server-side staging becomes necessary, create a separate private bucket with Admin-only upload
  and read, random object names, content/size checks, explicit expiry, and cleanup for failed,
  cancelled, and abandoned imports.
- Browser parsing authorization does not permit import. No write occurs until explicit confirmation,
  and RLS/RPC checks apply again to the final database operation.

## 12. Proposed implementation phases

1. **P2.2 dependency and schema design:** decide parser package/version/source, process mapping,
   Product template naming/version, duplicate/version behavior, import audit retention, and size
   limits. Design the additive batch/provenance migration; review RLS and RPC contracts.
2. **P2.3 pure parser core:** add format union, reader abstraction, integrity/bounds checks, Worker
   boundary, and deterministic unit tests. No database writes.
3. **P2.4 adapters:** implement System, shared Manufacturing, and Product adapters against the three
   checked-in fixtures. Add malformed, duplicate, formula, missing-sheet, row-order, and fidelity
   test fixtures. Verify raw sample values and `()`/`@` survive.
4. **P2.5 preview and mapping:** build Admin-only preview, hierarchy view, source-row navigation,
   diagnostics, explicit process mappings, shared-bank confirmation, duplicate review, and corrected
   value overlays.
5. **P2.6 transactional import:** add the approved additive schema/RLS/RPC, server-side
   revalidation, idempotency and all-or-nothing import behavior; test in disposable local PostgreSQL
   with runtime Admin/non-Admin/anon roles.
6. **P2.7 regression gate:** compare imported rows against fixture-derived golden data, test retry,
   conflict/no-op and rollback, verify existing snapshot immutability and checklist cloning, run
   application checks, then seek a separate deployment approval before any hosted rollout.

## 13. Risks and unresolved decisions

### Product-owner confirmation required

1. Confirm the explicit Master Process mapping for each Product sheet PO, EVA, and LA, and the
   System workbook. The parser will never infer this mapping. Workbook process labels can guide the
   choice, but Master Process IDs remain authoritative.
2. Confirm Product template naming and version semantics. The workbook contains audit document
   numbers, not necessarily a reusable template version. The recommended default is to derive a
   descriptive template name from source file/sheet and leave `versi` NULL unless an explicit source
   revision exists; do not use the audit number or year as an invented version.
3. Confirm conflict behavior when a candidate duplicate key exists with different content. The safe
   default is block and require an explicit new Product version/name or skip; preserve existing
   System/Manufacturing rows and never update them automatically.
4. Confirm whether an Admin may import rows containing literal `()` or `@` after seeing a warning,
   or must correct/skip them first. The architecture always preserves the source text.

### Engineering decisions before implementation

- Select a patched, maintained parser dependency and approved package source after checking current
  advisories, license, browser-worker support, merged cells, and strict parse errors. No parser was
  installed during this review.
- Confirm the provisional 10 MiB compressed / 50 MiB expanded / row/cell limits against expected
  future workbooks.
- Add a provenance/batch design for System, which lacks source fields. Define who can view import
  receipts and how long metadata is retained.
- Decide whether the checklist import UI is a section within `BankChecklistPage` or a dedicated
  Admin-only route. A shared wizard is preferred because the current System, Manufacturing, and
  Product bank tools are separate.
- Resolve or separately verify the System `metode_verifikasi_default` NOT NULL versus service
  payload-null mismatch before reusing the existing save service.
- If the four Manufacturing sheets diverge in a future workbook, require Admin reconciliation before
  import; do not weaken the confirmed shared-bank design or silently select a sheet.

## Scope and change record

- Files changed: `docs/reports/BANK-CHECKLIST-P2-1-PARSER-ARCHITECTURE.md` and `PROJECT_STATUS.md`.
- No application implementation, parser dependency, migration, schema, or database data changed.
- No Staging or Production system was accessed or modified. The local workbook fixtures were read
  only; no database was used in this design review.
