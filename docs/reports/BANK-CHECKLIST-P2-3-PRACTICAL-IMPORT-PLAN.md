# P2.3 — Practical Excel Import Reassessment & Implementation Plan

**Review date:** 16 December 2026  
**Scope:** Bank Checklist import for the three supplied formats only.  
**Decision:** **NOT READY — SPECIFIC TECHNICAL BLOCKER**

## 1. Executive decision

Keep SheetJS CE 0.20.3 as the preferred reader for a narrow, read-only import of the three known
templates. It already demonstrated exact string-cell/address and merge fidelity on the three
workbooks in the compatibility PoC. Its addressable cell model is a better fit than a row-only API
for these merged, coordinate-dependent forms.

Do not require document owners to remove legacy external-link metadata before import. The original
files contain external workbook references, cached external values, external defined names, and a
logo drawing macro reference, but the actual checklist questions and fields needed here are stored
in worksheet cells; the three books have no worksheet formulas. The importer needs cell values,
addresses, sheet order, and merges. It does not need to resolve names, open links, or invoke drawings.
No workbook evidence establishes that those interactive features are required to extract the
checklist bank.

One material check remains: P2.2.2 rejected the original fixtures before invoking SheetJS, and P2.2.1
compared SheetJS with direct OOXML inventories but did not establish zero local/network access while
SheetJS processed each original. A small, isolated read-only harness must parse all three untouched
fixture bytes while local-file and network access are observed/disabled, and confirm worksheet data
fidelity. Until that check passes, do not authorize implementation. This check does not require
cleaning the originals, a custom ZIP/XML parser, broad fuzzing, or preserving Excel behavior.

The current two-stage ZIP/XML hardening prototype is not a practical production prerequisite for
this controlled three-template feature: it adds a custom parser surface, and its XML parsing and
timeout limits were not actually complete. Use the reader's documented non-evaluating cell read
path, minimal file/count/format validations, strict known-layout adapters, and a bounded Worker
smoke check. If the no-access check shows SheetJS tries to resolve an external reference or otherwise
accesses a path/network, stop and reassess the specific behavior; do not expand into a general
OOXML-security project.

No application code, dependencies, database, or migration were changed in this phase. The original
workbooks and the nested `project/` snapshot were left untouched. No Staging or Production access was
performed.

## 2. Verified current application architecture

- Active source is root `src/`; active database history is root `supabase/migrations/`. The nested
  `project/` tree is an older snapshot and was not used as an implementation target.
- `src/components/pages/BankChecklistPage.tsx` manages the System bank. Import/Export controls are
  still placeholders; the page calls services for data access.
- `src/services/checklistBankService.ts` provides System bank CRUD/grouping. The P1B migration added
  `proses_id` and display ordering. System source-label and import-batch provenance are not present.
- `src/services/checklistManufakturService.ts` manages one shared Manufacturing bank. P1B added
  audience/source fields and immutable audit-time snapshots. Current bank provenance can represent
  filename, contributing sheets, and source references.
- `src/services/checklistProdukService.ts` consumes Product templates and clones them into audit
  records. P1B added reusable Template → Phase → Category → Item bank tables and audit-time snapshots.
  Existing phase fields allow nullable standard/version text and a chart boolean. Import metadata is
  represented at hierarchy levels by source fields/JSON, but no common batch receipt exists.
- `package.json` contains no spreadsheet reader or import dependency. React components must continue
  to call service functions; parsing and normalization should live in import/domain modules.
- Current import persistence does not exist. P1B tables, product cloning, snapshot constraints, and
  Admin-only bank write policies are present in `20261211090000_bank_checklist_foundation.sql`.
- P1B validation reports record passing local disposable PostgreSQL behavior/RLS checks. Those
  reports do not validate an import flow or authorize applying migrations to a hosted database.

The current implementation supports the intended target hierarchy without rebuilding audit
execution. Recommended changes remain additive and isolated to the import service, adapters, UI, and
future import receipt/provenance/transaction migration.

## 3. Three workbook format requirements and fixture evidence

The checked-in fixtures were inspected directly and SheetJS's prior compatibility PoC compared all
1,393 populated string values at their cell addresses and all 1,205 merged ranges. The current
fixture hashes and sizes are recorded in P2.2.3. Do not identify format from filename alone.

### System Checklist

- Actual sheet name is `QA-05`; document reference in E7 is `QA-06`. Keep these as separate source
  metadata and never infer the audit QA identity from either.
- General Questions B11:B19 precede stage/IPO content and remain a separate group.
- Stage/PIC text is embedded in B22/B76/B170/B273. Preserve raw label and parsed PIC separately.
- Group labels in H represent Input, Method, Output, Resource, and Risk and Opportunity. Map the
  latter to the existing `Analisa Risiko` concept while keeping its original label.
- Clause is in B, question number in H, and question/supporting text in I. Preserve source order,
  question numbering, line breaks, and dash-prefixed supporting prompts. Blank/merged continuation
  rows are not new questions.
- Exclude evaluation/result/comment columns Y:AB. Require Admin to map the workbook to Master
  Process; do not guess from its filename, sheet, or subject.

### Manufacturing Checklist

- The four sheets are LA, ST, SMT, and INJ. Their populated B-column question/context sequences
  match exactly in the supplied fixture; this is one shared bank, not four banks.
- Track section A/B, respondent group, clause context, numbered question, text, and row order from
  the stateful B-column layout. Preserve the original numbered text and the scoped number separately.
- Ignore session header differences, process/check fields, observations, judgements, and auditor
  comments. Use question cells only; do not import execution/result columns.
- Store one canonical question set, with source references to each contributing sheet/cell. Keep
  the audit-time snapshot fields in `checklist_manufaktur_items`; bank import must never rewrite
  existing audit snapshots.

### Product Checklist

- Sheets PO, EVA, and LA are separate templates, each requiring an explicit Admin mapping to Master
  Process. The source process labels are Injection, Surface Treatment, and Assembling; treat these
  as evidence to show Admin, not as automatic IDs.
- Retain separate Tahap Produksi and Fase Penyerahan phases. The handover source has no process value;
  do not copy the production mapping into handover.
- Keep category guidance separate from executable items, while retaining K/O/S values where present
  on a category row. Preserve category guidance and item-level sample values as distinct fields.
- Preserve raw sample strings exactly, including `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`, and the
  observed `()` / `@` values at their source coordinates. Surface unusual literals as review warnings;
  never trim, normalize, or silently discard them.
- Chart and standard/version values are nullable. S9/S34 attachment instructions are not version
  values. Exclude W/AC measurement and judgement cells.
- Keep Product audit-time category/item/phase snapshots intact; later bank edits/imports must not
  change existing checklist evidence.

## 4. Recommended Excel reader and read-only behavior

Use SheetJS CE 0.20.3 from the exact official CDN tarball evaluated in P2.2.1, subject to the
no-access fixture check and a fresh dependency review when implementation begins. Configure reading
to expose workbook sheets, cell addresses/types/values, formula metadata, and merge ranges; preserve
raw string content (`trim: false`). Parse entirely in an app-owned Worker from the selected file's
bytes. Do not call any write/export APIs.

The PoC found exact string values, cell addresses, sheet order, and merge ranges across the fixtures.
It also found the library accepts malformed or policy-forbidden files on its own and does not impose
ZIP expansion or row/cell budgets. Therefore the reader is a workbook decoder, not the validator:
check `.xlsx`/ZIP readability and resource limits before or during read, and validate known sheets
and coordinates in the format adapters. A small Worker responsiveness/termination test is required;
do not build a custom watchdog framework.

Read-only import means:

- Treat formulas as metadata; never calculate/recalculate them. The three current workbooks have no
  worksheet formulas. If a future required checklist cell contains a formula, accept only a
  demonstrably present cached value; otherwise return an error requiring a valid literal value.
- Do not call workbook link-update, formula evaluation, macro, drawing, or write APIs. Ignore
  external-link parts, external defined names, cached external workbook data, and drawing actions;
  none is an import field.
- Do not resolve or fetch any workbook reference, and do not send workbook bytes/content outside the
  application. Parsing is local in the browser Worker; only normalized confirmed records go to the
  authenticated application backend.
- Do not modify or sanitize source workbooks. A value-only import intentionally does not preserve
  interactive Excel behaviors, logos, buttons, or drawing actions.

### External-reference evidence and remaining verification

P2.2.3 inventory confirms reachable external-link parts targeting local/UNC paths, external cached
cells, external defined-name expressions, and a logo picture action naming an external macro. It
also confirms no worksheet formula cells, no external HTTP hyperlinks, and no link in the required
cell data. These features are not followed merely because the application reads ordinary sheet
cells, but the existing PoC did not demonstrate that runtime fact on the untouched originals. The
compatibility check must use the three original hashes, invoke SheetJS directly on original bytes,
instrument/disable network and file APIs, assert no access attempts, and compare only required sheet
names/order, cell values/addresses, and merges. The check must not open targets or change fixture
bytes. Do not claim that passing it establishes the entire workbook harmless; it establishes only
that checklist extraction did not follow external behavior.

## 5. Minimum validation rules

| Validation | Purpose and result |
|---|---|
| `.xlsx` extension and successful workbook read | Catch wrong file types and unreadable/corrupt workbooks. Extension is a user-facing gate; reader success establishes parseability. |
| Compressed size cap (initial proposal: 5 MiB) | Bound upload and initial memory use; fixtures are all below 0.2 MiB. Keep a modest headroom and reject before `arrayBuffer()`. |
| Worksheet cap (initial proposal: 20) | Bound sheet traversal and reject unexpected workbook structures. Count hidden sheets too; then require the known format's exact expected sheets. |
| Total nonempty row/cell caps (initial proposal: 20,000 rows / 100,000 cells) | Bound parsing and normalized data allocation. Count actual populated cells/rows rather than trusting declared dimensions. |
| Expected worksheet names and order | Prevent choosing a wrong format or silently omitting/duplicating a required sheet. System expects QA-style single sheet but shows actual sheet/document references; Manufacturing expects LA/ST/SMT/INJ; Product expects PO/EVA/LA. Any supported operational variation must be explicitly enumerated. |
| Required cells/columns and recognized layout anchors | Detect template drift before partial extraction; adapters validate the known coordinate/heading signatures and required values. |
| Required values and formula policy | Block missing process/category/question/item values and required formulas without reliable cached values. Do not persist incomplete records. |
| Duplicate and cross-sheet consistency checks | Block conflicting question content/mapping; collapse exact Manufacturing duplicates into one shared record while keeping all source links. For existing-bank duplicates, report exact match/no-op or conflict; never silently overwrite. |
| Explicit Master Process mapping | Enforce Admin decision for System and each Product template; no inferred mapping. Manufacturing remains process-independent. |
| Import preview and explicit confirmation | Make extracted records, warnings, errors, duplicate decisions, and mapping visible before any write. |

The proposed caps are a practical first release envelope, not a claim of general hostile-OOXML
protection. Revisit only if real approved templates exceed them or a demonstrated resource issue
requires a narrower targeted change. Do not add broad path scanners, macro threat taxonomies, ZIP
fuzzing suites, or arbitrary content rejection rules.

## 6. Normalized intermediate representation

Use a discriminated union so format-specific hierarchy remains explicit rather than flattening the
three sources. Every record carries stable source coordinates and original labels.

```ts
type ChecklistImportFormat = 'SYSTEM' | 'MANUFACTURING_SHARED' | 'PRODUCT';
type DiagnosticSeverity = 'ERROR' | 'WARNING' | 'INFO';

interface SourceCellRef {
  sheet: string;
  cells: string[];              // precise cells/ranges that contributed
  rows: number[];               // continuation/context rows where relevant
}
interface ImportDiagnostic {
  code: string;
  severity: DiagnosticSeverity;
  message: string;
  source?: SourceCellRef;
  existingEntityId?: string;
}
interface ImportBase {
  source: SourceCellRef;
  originalLabels: Record<string, string | null>;
  order: number;
}
interface SystemRecord extends ImportBase {
  kind: 'system_question';
  group: 'PERTANYAAN_UMUM' | 'INPUT' | 'METHOD' | 'OUTPUT' | 'RESOURCE' | 'ANALISA_RISIKO';
  sourceGroupLabel: string | null;
  stage: string | null;
  pic: string | null;
  nomor: string;
  klausul: string | null;
  pertanyaanUtama: string;
  subPertanyaan: string[];
  prosesId: string;             // confirmed Admin mapping
}
interface ManufacturingRecord extends ImportBase {
  kind: 'manufacturing_question';
  bagian: string;
  targetAudience: string | null;
  nomor: string;
  klausul: string | null;
  itemPemeriksaan: string;
  sources: SourceCellRef[];      // same canonical question across LA/ST/SMT/INJ
}
interface ProductTemplateRecord extends ImportBase {
  kind: 'product_template';
  sourceSheet: 'PO' | 'EVA' | 'LA';
  prosesId: string;             // explicit Admin mapping
  processSourceLabel: string | null;
  phases: Array<{
    name: string;
    sourceProcessLabel: string | null;
    chart: boolean | null;
    standardVersion: string | null;
    categories: Array<{
      name: string;
      guidance: string | null;
      items: Array<{
        name: string;
        tool: string | null;
        criteria: string | null;
        sampleRequirementText: string | null; // exact raw source string
        source: SourceCellRef;
      }>;
      source: SourceCellRef;
    }>;
    source: SourceCellRef;
  }>;
}
```

Envelope fields include format, source filename/size/hash, workbook sheet list, source document
reference, records, diagnostics, and a versioned payload schema. No execution/result fields are
allowed in this IR. The hash is for provenance/idempotency; if only the client computes it, label it
as client-observed and do not claim server verification of original bytes.

## 7. Import preview design

Before persistence, show a read-only preview with:

- selected format, original filename/size/hash, source document reference, actual worksheet names,
  extracted totals, and any sheet/document mismatch;
- System grouped by General Questions → stage/PIC → process element, with original labels and
  question/sub-question structure;
- Manufacturing as one shared bank with section/respondent/clause context, canonical count, and
  LA/ST/SMT/INJ source coverage (never four duplicated banks);
- Product as PO/EVA/LA templates, each showing its explicit process selection and phases, categories,
  guidance, item/tool/criteria/sample text, plus nullable chart/version fields;
- diagnostics grouped into blocking errors, warnings, exact duplicates/no-op candidates, and
  informational source references. Clicking a diagnostic should identify the source sheet and cell.

Confirmation is disabled while errors remain or required mappings are missing. Warnings such as
Product `()` and `@` require explicit acknowledgment. No bank record, batch receipt, storage object,
or audit row is written during selection, parsing, mapping, or preview. Preview state is in memory
and discarded on cancel/expiry.

## 8. Process-mapping workflow

- System: Admin selects one active Master Process for the imported System workbook. Show source
  document title/subject and sheet/reference mismatch; never auto-map by similar names.
- Manufacturing: no Master Process mapping is required for its common bank. Preserve the worksheet
  names as source applicability/provenance only.
- Product: Admin explicitly selects a Master Process separately for PO, EVA, and LA. Show source
  process labels as suggestions/evidence only. Do not cascade Production's process to Handover
  where the workbook does not specify it.
- Revalidate active process IDs server-side during commit. A conflicting remap on an existing
  template is a blocking diagnostic; do not mutate the existing template implicitly.

## 9. Database and RPC compatibility

The P1B model remains suitable for the three formats:

- **System `proses_id`:** keep it; it is the correct explicit Master Process FK. Additive provenance
  is needed for original source labels and batch/cell locations.
- **Manufacturing provenance:** reuse `source_file`, `source_worksheets`, and `source_reference`;
  retain one shared bank row per canonical question. Existing snapshot columns/triggers already
  protect audit-time wording and context. Add a batch link only if needed for common receipt/history.
- **Product Template → Phase → Category → Item:** keep the current hierarchy. It naturally preserves
  PO/EVA/LA, production/handover, category guidance, item fields, and nullable phase attributes.
  Continue to clone into audit-owned records using existing snapshot behavior.
- **`checklist_bank_import_batches`:** appropriate as an immutable successful-import receipt with
  source hash, format, filename, Admin, mappings, schema version, counts, warning acknowledgements,
  and timestamps. Do not persist pre-confirmation previews or partial failure rows.
- **`checklist_bank_import_source_links`:** appropriate for sheet/row/cell-to-entity provenance,
  especially shared Manufacturing records with four source sheets. Keep it append-only and tied to
  successful batches; avoid duplicating every source datum in both JSON and normalized columns.
- **Atomic transaction RPC:** appropriate for Admin authorization, server-side mapping/duplicate
  recheck, receipt + bank hierarchy + source links, and all-or-nothing commit. It must be insert-only:
  identical retry can return the existing receipt/no-op; conflicting content blocks; existing bank
  data is never silently updated. Do not alter existing audit rows/snapshots.

Keep schema changes additive and separate from old P1B migrations. Before defining transport, choose
how backend can validate original source hash: either a tightly size-bounded upload/staging mechanism
then RPC import, or explicitly treat client hash as provenance metadata. Do not send a base64 workbook
inside an unrestricted JSON RPC. This is a design detail, not a reason to add a broad storage platform.

## 10. Dependency decision

**Recommend SheetJS CE 0.20.3, conditionally.** The exact official tarball used by the PoC had SHA-256
`8dc73fc3b00203e72d176e85b50938627c7b086e607c682e8d3c22c02bb99fe8`, Apache-2.0 licensing, and no
runtime dependencies. The official project distributes version 0.20.3 from its CDN; upstream's
advisory says the ReDoS CVE-2024-22363 is fixed in 0.20.2 and later. The prior PoC's advisory scan
reported no known advisories against the exact 0.20.3 artifact at that time. Recheck current
advisories and verify tarball integrity at implementation time; do not install the stale npm
`xlsx@0.18.5` package or substitute an unofficial repack.

References: [official SheetJS CDN and release artifacts](https://cdn.sheetjs.com/), [framework/bundler
installation instructions](https://docs.sheetjs.com/docs/getting-started/installation/frameworks/),
[Apache 2.0 license statement](https://docs.sheetjs.com/docs/miscellany/license/), and [CVE-2024-22363
advisory](https://cdn.sheetjs.com/advisories/CVE-2024-22363).

SheetJS is sufficient for reading the known layouts. `read-excel-file` has a simpler row API but
does not supply the complete cell addresses, cell types/formula metadata, and merge map required for
these adapters/provenance. A custom reader is unjustified. The SheetJS dependency decision remains
conditional on original-fixture no-access verification and normal supply-chain approval. This is
not approval to add the dependency in this planning phase.

## 11. Implementation sequence after blocker closure

1. **Focused reader gate:** direct SheetJS 0.20.3 read of each untouched fixture in a no-network,
   no-local-file-access harness; compare required cell strings/addresses, sheet order, and merges to
   the recorded baseline. Verify zero access attempts and no formula calculation. Stop if it fails.
2. **Typed import core:** add file/count limits, Worker read wrapper, shared source-coordinate types,
   diagnostics, and separate System/Manufacturing/Product adapters. No persistence in parser modules.
3. **Format validation:** known sheet signatures/order, required anchors/columns, missing values,
   formula policy, System grouping/PIC, cross-sheet Manufacturing parity, Product phases/categories,
   duplicates and execution-field exclusion. Test only the three original templates plus focused
   business boundary cases; no general OOXML fuzzing program.
4. **Mapping and preview UI:** Admin-only format selector/upload, process selectors, read-only grouped
   preview, error/warning/duplicate display, explicit warning acknowledgment, cancel/confirm.
5. **Additive schema/RPC:** import receipt/source links and one transaction that revalidates Admin,
   mapping, payload shape and duplicates; inserts the chosen bank records/provenance atomically.
   Preserve historical snapshot rows and prohibit silent overwrite.
6. **Verification:** typecheck/lint/build; parser fidelity against the original workbook hashes;
   Worker responsiveness/termination and no external access; local disposable DB tests for rollback,
   idempotency, duplicate conflict, mapping validation, RLS/Admin-only behavior, and unchanged audit
   snapshots. No hosted environment until separately authorized.

## 12. Explicitly excluded work

- Custom ZIP or XML parser; streaming XML security infrastructure; general OOXML threat framework.
- Browser memory sandbox, custom Worker watchdog framework, broad ZIP/XML fuzzing, or security review
  unrelated to demonstrated import behavior.
- Macro/drawing/formula execution or preserving Excel interactive features.
- Source workbook cleanup, rewriting, sanitization, or any original file modification.
- General-purpose Excel import/export; support for formats other than the three named templates.
- Dependency installation, application feature implementation, schema migration, or database access
  in this phase.
- Changes to nested `project/`, unrelated checklist workflows, or Calibration/Training modules.
- Staging or Production access.

## 13. Remaining blockers and risks

1. **Read-only external-reference behavior (blocking):** no recorded experiment invoked SheetJS on
   each original workbook while observing/disabling network and filesystem access. P2.2.2 rejected
   originals before SheetJS. The cell-only/zero-formula evidence makes safe extraction plausible, but
   it does not prove the reader never follows metadata.
2. **Resource/Worker boundary:** SheetJS accepts malformed inputs without its own caps. A minimal
   bounded input and Worker check is needed; proposed caps and termination behavior must be measured
   in the app's browser/build context. Do not interpret this as a requirement for a custom XML parser.
3. **Source hash trust boundary:** a browser-only SHA-256 is not server-verified. Select bounded
   transport before finalizing receipt guarantees.
4. **Product business decisions still needed:** template names/version semantics; exact duplicate
   behavior; acknowledgment policy for `()`/`@`; approved PO/EVA/LA process mappings. These are
   ordinary Admin workflow decisions and must be settled before production import.
5. **Known layout variance:** System QA-05 sheet vs QA-06 document reference; Product EVA `()`/`@`;
   Manufacturing repeated page headings and hidden blank rows. Adapters must preserve/flag these
   rather than normalize away.

**Final decision: NOT READY — SPECIFIC TECHNICAL BLOCKER.** The blocker is the unverified no-local/no-network
behavior while SheetJS reads the three untouched originals. No owner cleanup is required by current
evidence. Once that focused check passes, proceed with the bounded implementation sequence above;
if it fails, stop and report the exact access path/behavior before selecting a smaller alternative.

## 14. Review evidence and changed files

Reviewed `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`; P0 Bank Checklist Architecture Review;
P1B implementation and validation reports; P2.1 architecture; P2.2 dependency/schema design; P2.2.1
compatibility; P2.2.2 preflight; P2.2.3 external-link investigation; active root source/services;
P1B root migration; and all three original fixture files via their recorded inventories and reports.
The checked-in workbook bytes were not changed. Existing worktree edits were preserved.

This phase changed only this report and `PROJECT_STATUS.md`. No application code, package manifest,
dependency, migration, database data, nested snapshot, Staging, or Production was changed or accessed.
No application checks were run because application code was not changed.
