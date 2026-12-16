# P0 — Bank Checklist Import Architecture Review

**Repository:** `Rizki-Kidut/Sistem_Internal_Audit`
**Review date:** 11 December 2026
**Scope:** Architecture review and implementation design only. No app code, migration, live database, package, or `PROJECT_STATUS.md` changes were made. The workbook files under `tests/fixtures/checklist-import/` were inspected directly as OpenXML packages using Python's standard-library ZIP/XML readers. The report records actual worksheet cell values and stored formula/merge/visibility metadata; no spreadsheet package was installed.

## Executive summary

The active application already has three distinct checklist execution paths, but only System and Manufacturing have reusable banks, and neither currently has an Excel import flow. The Bank Checklist page's Import/Export controls are disabled placeholders. Product phases and items are currently created directly under each audit checklist; there is no Product Bank template.

System bank rows are matched to an instruction's process by looking up `audit_instruction_rows.proses_id`, reading `proses.nama_proses`, then comparing that name to `checklist_bank_items.proses`. This loses referential integrity and can fail or mis-match after process renames. Manufacturing uses a separate bank, and its audit items reference bank records but read question text through that live relation; changing a bank row can therefore alter what an old audit appears to have asked. System audit items already copy their question fields, while Product audit items are audit-owned. Fixture inspection verified the source columns and layout specifics in Section 2; it also found that Product chart/version fields are not populated values in these samples and that sample guidance exists at both category and item level.

Recommended architecture: retain three type-specific templates and parsers; add a nullable `proses_id` FK to the System bank and Product template; add explicit import provenance and staged preview/validation; preserve audit-time question snapshots on all audit item tables, including Manufacturing; and initialize only the template matching `AuditInstructionRow.tipe_baris`. Use exact unique name matching only for safe legacy backfill, and queue ambiguous/unmatched names for Admin mapping.

## Actual Workbook Fixture Verification

### Inspection method and workbook-wide facts

All three supplied `.xlsx` files were opened as ZIP/OpenXML packages. The inspection resolved workbook sheet relationships and shared strings, enumerated stored non-empty cell values and formulas, recorded worksheet visibility, hidden row/column metadata, merged ranges, and dimensions. Formula counts were zero in every worksheet. No worksheet or column was hidden. No formula values need recalculation. The observed file names are:

- `CL FY 2026 - QA-06 (Manufactur Awal).xlsx`
- `Check List FY 2026 - Manufactur Fact 1 + Shift 1.xlsx`
- `Check List Audit Produk (Laporan) - Factory 1.xlsx`

There are many merged areas and blank continuation rows, so parsers must use cell coordinates and merged-range semantics. Reading only the top-left populated cell of each visual block is required; merged followers are not new records. Relevant formatting was inspected: System stage headers are bold and group headings underlined; Manufacturing section headings are bold and question blocks are top-aligned/wrapped; Product phase and column headings are bold/centered/wrapped and item cells use bordered merged blocks. Formatting supports block detection but must not override content-based validation. No hidden content or formulas were found to reveal additional data.

### System workbook — verified values and layout

- One visible worksheet named **`QA-05`**, dimension `B2:AH430`, 65 merged ranges, no hidden rows/columns, no formulas.
- The worksheet content cell **E7 is `QA-06`**. Thus the `QA-05` worksheet vs `QA-06` document reference mismatch is real. The filename also says QA-06. These identifiers must be shown separately in preview; `kode_audit` must not be inferred from the worksheet name.
- Header/metadata includes B2 “Checklist internal audit”, B4 title/subject, B7 “No. audit” with E7 value, B8 “Seksi auditee” with E8 value, Z2/AC2 creation date, and approval labels in Z3/AC3. These are document/session metadata, not reusable questions.
- General questions are actual content in **B11:B19**, before the first process stage, without an IPO heading. B11 and B14/B17 are top-level questions; B12:B13, B15:B16 and B18:B19 are supporting/answer prompts. Preserve this as a distinct `Pertanyaan Umum` group and preserve its child/prompt ordering.
- Stage headings are in column B at rows **22, 76, 170, 273**. Each heading embeds stage name and PIC in one string: `TAHAP PERENCANAAN DAN PERTIMBANGAN (PIC: Sales)`, `TAHAP DESIGN PRODUK BARU (PIC: Design)`, `TAHAP DESIGN PROSES (PIC:PP, dan PE)`, and `TAHAP PERSIAPAN PRODUKSI MASSAL (PIC:PP, SMR TEAM)`. There is no separate PIC column.
- Process element/group headings are in **column H**: stage 1 rows 23/30/37/63/71; stage 2 rows 77/98/105/157/165; stage 3 rows 171/199/205/255/263; stage 4 rows 274/292/298/387/395. Text is `I. INPUT PROSES`, `II. METHOD PROSES`, `III. OUTPUT PROSES`, `IV. RESOURCE`, and `V. RISK AND OPPORTUNITY`. Map the last value to the repository's `Analisa Risiko` category without changing the source label in provenance.
- For question records, **clause text starts in column B**, question number is in **column H**, and main question / supporting text is in **column I**. Example: B24:B28 contains two clause references for H24=`1.`; I24:I25 is a wrapped main question; I26:I28 contain dash-prefixed supporting checks. Some clause references and questions continue over multiple physical rows. Repeated clause values within a question are not separate questions.
- Dash-prefixed lines (`- Cek...`) in I are explicit supporting/bullet questions. Lines without a dash may be wrapped continuations of a main question; preserve line breaks/source row coordinates and do not split every populated row into a separate record.
- Columns Y/Z carry “Sesuai/Tidak” evaluation cells, and AA/AB are audit evaluation/comment fields. Stored values include zeros in those evaluation cells. These are audit-time result fields and must be excluded from bank questions.
- No separate process master value is present in a dedicated field. The workbook subject is “Manajemen Manufactur Awal”; mapping to `proses.id` requires an Admin process mapping, not guessing from filename or sheet name.

### Manufacturing / Shift workbook — verified comparison

- Four visible worksheets, **LA, ST, SMT, INJ**, each dimension `A1:AN324`; merge counts are LA 143, ST 148, SMT 144, INJ 147. No formulas or hidden columns. Each has the same six hidden rows: **177, 294, 299, 305, 313, 321**; those rows contain no values in the inspected workbook data.
- Audit/session-specific header fields differ among sheets (e.g. names/customer/control plan/process values), and must not be imported into the reusable bank. The question/source hierarchy in the question column does not differ.
- The verified question hierarchy and physical cells are:
  - **B11:** `A. Laporan audit proses manufaktur`.
  - **B14:B116:** numbered questions 1–20 for Section A. Each question starts in column B and is visually merged over rows (e.g. B14:G18); blank rows inside these blocks are continuations/formatting, not missing question records. The adjacent columns H:Q are the process item/“No. proses yang dicek/nama proses” area; R:AC are observation/result fields.
  - **B121:** `B. Laporan audit shift`.
  - **B122:** respondent group `1. Pertanyaan ke penanggungjawab proses`; **B191:** respondent group `2. Pertanyaan ke operator/inspector`.
  - Repeated table headers identify different audit columns: B13 “Item cek”, H13 “No. proses yang dicek/nama proses”, R13 “Hasil pengamatan”; B56/H56/R56 and later page rows use “Item obyek audit” in H; B124/H124/R124 use “Hasil audit (evaluasi)” and “Catatan auditor”. These H/R fields are execution/context, not bank question text. The question itself remains in B.
  - IATF clause headings occur as separate rows in column B: **123, 140, 179, 192, 209, 236, 249, 268, 281**. They scope the following numbered question blocks until the next clause/group; B140 and B179 repeat the same clause at a page boundary, so repeated clause heading text is not by itself a duplicate question.
  - Numbered question text (e.g. B125, B142, B194) embeds its number and text in the same cell. The source has no separate question-number or clause columns. Several questions contain line breaks, parenthetical sub-prompts, numbered sub-points, or bullet text inside the same merged cell; these must remain part of the same question hierarchy.
  - Numbering restarts in different report/respondent/clause contexts (Section A begins at 1; Section B's respondent groups and clause blocks also begin at 1). Question number is not a globally unique key.
  - At page breaks, column labels such as “Item cek”, “Item obyek audit”, “Hasil pengamatan”, and “Catatan auditor” repeat. A minor header difference exists at row 217: LA has B217 “Item cek” but the H/R header labels populated in the other sheets are absent; this is a layout/header discrepancy, not a question-content conflict.
- Comparison of all populated **B-column values by row** found **80 identical non-empty B cells per worksheet**, including **49 rows whose text begins with a numbered question**. The 80 include section/group/clause/header rows; the 49 include both report sections and respondent groups and are not a global unique-question count. The exact B-column value sequence is identical across LA/ST/SMT/INJ. No question number, clause, section, respondent group, text, or ordering conflict was found in the question column.
- Other audit header cells do differ across worksheets, as expected. Preserve worksheet applicability/provenance as LA/ST/SMT/INJ if required, but store one canonical bank question set rather than four copies. Do not use sheet name as the process label without explicit business mapping.

### Product workbook — verified comparison

- Three visible worksheets **PO, EVA, LA**, each dimension `A1:AP55`, each with 186 merged ranges. No formulas, hidden rows, or hidden columns.
- Process is populated at **A9**: PO=`Injection`, EVA=`Surface Treatment`, LA=`Assembling`. Other header cells contain session-specific values (e.g. U4 audit number, AE4 date, F5 part name, U5 control plan, AA5 note/auditor names) and are explicitly excluded from reusable template data.
- Production phase header is **A7** `【Tahap Produksi】`; its process label/value is A8/A9, chart label is L8, standard/version label is S8, and the attachment instruction (not a version value) is S9. The common item headers are at row 11: **B** Item pemeriksaan, **K** Alat pemeriksaan, **O** Standar/kriteria, **S** Jumlah sampel, **W** Hasil pemeriksaan (pengukuran), **AC** Judgment (OK/NG).
- Handover phase is **A32** `【Fase penyerahan】`; A33 is a packing-process label with no populated process value; chart label is L33; standard/number label is S33 and S34 contains only an attachment instruction. Row 36 repeats the item/result headers. Therefore chart and standard-version values are blank in these fixtures; the importer must not turn the attachment prompt into a version or assume a chart exists. Template chart/version fields should be nullable/unspecified until supplied.
- Category/sample guidance is embedded in cells **B12** `[Appearance] n=5p atau lebih`, **B18** `[Dimensi] n=1p atau lebih`, **B24** `[Karakteristik elektrik] n=1p atau lebih`, and handover **B37** `[Packing/label] n=1p atau lebih`. These rows are not uniformly just headings: B12 and B37 also have meaningful tool/criteria/sample values in K/O/S, while B24 often has only `-` placeholders. Preserve category guidance and any K/O/S values attached to the same category row; do not drop them or invent an item name. Separate named items also follow below (e.g. B19 `Berat part`, B19 `Test Thickness`, B21 `Berat Cat`, B19 `Dimensi yang ada pada IRD`, B26 `Pemeriksaan fungsi/lighting`, B39 `Bucket`).
- Item sample values are in **S** on item rows and are raw text with units: examples `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`; category rows may have values like `5 pcs`. Preserve raw source string and parse numeric quantity/unit separately only when the semantics are clear. A category's `n=...` guidance and an item's S-column value are distinct source fields.
- Tools are in **K**; criteria in **O**. Both can continue across blank physical rows: e.g. PO criteria for `Berat part` runs O19:O22; EVA tool for `Berat Cat` spans K21:K22; Assembling criteria for the dimension and electrical items run O19:O21 and O26:O29. Blank continuation cells within merged visual blocks must be associated with the owning item, not treated as new records.
- Result columns W and AC are execution-only and must not be imported. Fixtures have no populated actual measurement/judgment values in the rows reviewed, but these columns are still excluded by schema.

Verified Product row examples (cells shown are the actual stored values, with blank continuation rows joined visually):

| Sheet | Phase/category and row | Item / tool / criteria / sample evidence |
|---|---|---|
| PO | Production, Appearance B12 | Category guidance `n=5p atau lebih`; K12 `Visual (Mata)`; O12:O16 criteria text; S12 `5 pcs` on the category row. |
| PO | Production, Dimensi B18; item B19 | `Berat part`; `Timbangan`; O19:O22 contains R1/R2/L1/L2 weight criteria; `1 pcs`. |
| PO | Production, Karakteristik elektrik B24 | Category guidance `n=1p atau lebih`; K/O/S are `-`; no named inspection item in this row. |
| PO | Handover, Packing/label B37; item B39 | B37 carries category text plus Visual/criteria/`5 Label`; B39 `Bucket`, Visual, `Sesuai standard packing`, `5 Bucket`. |
| EVA | Production, Appearance B12 | Same Appearance category row with Visual, multi-line standard/customer criteria, `5 pcs`. |
| EVA | Production, Dimensi B18; items B19/B21 | `Test Thickness` / `Thickness Meter` / `1.0 - 4.0 μm` / `1 pcs`; `Berat Cat` / tool split K21:K22 (`Timbangan dan` + `StopWatch`) / criteria `0.8 ± 0.2 gram / detik`; sample cell blank. |
| EVA | Production, Karakteristik elektrik B24 | Category row with dash placeholders; no named item. |
| EVA | Handover, Packing/label B37; item B39 | Same category-row Visual/criteria/`5 Label`; B39 Bucket row has tool/criteria/sample and also contains literal `()` in S38 and `@` in S40 continuation cells, which must be surfaced as unexpected source values, not silently absorbed as sample text. |
| LA | Production, Appearance B12 | Same Appearance category row with Visual, multi-line standard/customer criteria, `5 pcs`. |
| LA | Production, Dimensi B18; item B19 | `Dimensi yang ada pada IRD`; `Caliper`; O19:O21 `Terlampir sesuai dengan IRD`; `1 pce`. |
| LA | Production, Karakteristik elektrik B25; item B26 | `Pemeriksaan fungsi/lighting`; `Mesin Checker`; O26:O29 `Lampu menyala sesuai dengan standard`; `1 pce`. |
| LA | Handover, Packing/label B37; item B39 | Same category-row Visual/criteria/`5 Label`; B39 Bucket row has Visual, criteria, and `5 Bucket`. |

The literals `()` and `@` in EVA's handover continuation cells are actual stored values; their meaning is unresolved and the import preview should flag their coordinates for review.

### Verified source-to-target mapping

| Workbook/type | Actual source cell(s) | Target field / treatment |
|---|---|---|
| System | B22/B76/B170/B273 | `sub_proses` / stage label; parse embedded PIC separately from same cell into `pic_sub_proses`; retain raw stage text/provenance. |
| System | B11:B19 | Distinct `kelompok_ipo = Pertanyaan Umum`; preserve parent prompts and child prompts in order. |
| System | H23/H30/H37/H63/H71 and corresponding group headings | Map I–V headings to the five existing process elements; “V. Risk and Opportunity”→`Analisa Risiko`. |
| System | B question rows, potentially several rows | `klausul`; combine all clause lines belonging to one question without losing raw text/order. |
| System | H24/H31/... question rows | `nomor` as text; preserve punctuation/leading formatting. |
| System | I24 onward | First non-bullet question line→`pertanyaan_utama`; dash-prefixed lines→ordered `sub_pertanyaan`; wrapped continuation lines remain with the current main/bullet item. |
| System | E7 / sheet `QA-05` | Import metadata `document_reference=QA-06`, `source_sheet=QA-05`; show mismatch. Never persist this as the audit's QA identity by default. |
| Manufacturing | B11/B121 | `bagian`/report section A or B. |
| Manufacturing | B122/B191 | `target_audience` / respondent group (process owner vs operator/inspector). |
| Manufacturing | B123, B140 etc. | `klausul` context, carried to subsequent question rows until a new clause; retain source clause heading and avoid duplicate clause-header records across pagination. |
| Manufacturing | Number prefix inside B question cell | Parse into `nomor` (scoped by section + respondent group + clause context); retain original full cell in `item_pemeriksaan` or source text. |
| Manufacturing | B question cell and its merged continuation range | `item_pemeriksaan`; retain internal line breaks/sub-prompts as a single ordered question, or explicitly preserve child prompts without losing raw source text. |
| Manufacturing | Sheet names LA/ST/SMT/INJ | Source applicability/provenance only. Exact question rows are identical; audit header data is not bank data. |
| Product | A9 | Map process label to selected `proses_id`; preserve source label and require explicit Admin confirmation. |
| Product | A7/A32 | Separate template phase names `Tahap Produksi` and `Fase penyerahan`. |
| Product | B12/B18/B24/B37 | Category + category-level `n=...` guidance; separate category guidance from inspection item records. |
| Product | Category/check rows and named item rows in B, paired with K / O / S | Preserve category guidance and same-row check content; map tools/criteria/raw sample text and join continuation rows by merged range/visual group. |
| Product | L8/L33 and S9/S34 | Chart/version fields are unspecified/blank in these fixtures; attachment text is instruction only. Do not import as a true chart flag or standard version. |
| Product | W / AC | Audit execution/result fields; ignore for bank import. |

### Revised parser requirements from evidence

- Parse OpenXML worksheet coordinates, shared strings, merged-cell ranges, row/column visibility, and cell styles/line breaks. Preserve source file hash and every output row's sheet/cell range so the preview can explain where it came from.
- System parser must be coordinate/layout-aware: stage labels in B, group headers in H, clauses in B, question number in H, question text in I, general prompts B11:B19, and result fields Y:AB excluded. Parse inline PIC from stage heading, multiple clause lines, and dash-prefixed subquestions. Treat wrapped lines and blank rows/merged continuations as continuation data.
- Manufacturing parser must model row state (report section → respondent group → clause → numbered question), because clause and group are context rows rather than columns. Parse leading number from B text, preserve embedded newlines/numbered prompts, ignore repeated print headers and hidden blank rows, and scope duplicate identity by section/audience/clause/number/text. Exact B-column parity across sheets permits deduplication; audit header differences do not.
- Product parser must recognize category headers separately from item rows; carry category scope down; join item tool/criteria/sample across blank continuation rows; parse category `n=...` separately from item S values; set chart/standard metadata to unspecified when cells only contain labels or attachment instructions; exclude all header/result cells. Process mapping must be reviewed for each sheet.
- For all formats, report unexpected populated cells/structures rather than silently dropping them. Do not use number-only duplicate keys. Keep the raw source cell text because normalization can otherwise erase significant punctuation, units, bullets or clause formatting.

### Remaining unresolved questions after fixture inspection

- Which active `proses.id` is the intended System master process for “Manajemen Manufactur Awal”? The workbook has no structured process code.
- Should the Manufacturing bank retain worksheet applicability LA/ST/SMT/INJ on each canonical row even though all question-column content is identical? The workbook question text does not state that the rows apply to all four processes.
- How should System General Questions be rendered and ordered within the existing `checklist_items` table, whose current `sub_proses`/`kelompok_ipo` shape has no distinct general group today?
- Should the System several clause references be one ordered text field or normalized many-to-many clause records? Current bank only has one nullable `klausul` text field; import must preserve multiple references either way.
- For Manufacturing, should newline sub-prompts remain inside `item_pemeriksaan` or be split into explicit child question rows? Source cells contain a mix of parenthetical notes, numbered subprompts and bullets; semantics vary.
- Are Product chart and inspection-standard/version values intentionally blank in these sample forms, or should users select/upload them during template setup? No actual values are stored in these fixtures.
- Should category-level sample guidance (`n=5p atau lebih`, etc.) become a separate category-guidance field/table or be repeated on every category item? The former avoids duplication and better matches source hierarchy.
- Are category-level sample strings normative minimums or explanatory guidance? Item sample strings include units and mixed concepts (`5 pcs`, `5 Label`, `1 pce`), so numeric parsing must remain conservative.
- Product phase “Fase penyerahan” has no populated packing-process value in A33; should it inherit the template's A9 process or remain phase-specific null?
- Workbooks have no formulas and no hidden data. If production workbooks later use formulas, should import use cached values or reject formula cells when cached results are missing?

## 1. Evidence and current architecture

### Verified repository behavior

| Area | Existing behavior |
|---|---|
| Bank Checklist UI | `src/components/pages/BankChecklistPage.tsx` shows a generic System bank hierarchy and disabled Import/Export buttons. It is a manual CRUD screen, not a three-format import center. |
| System bank | `checklist_bank_items` stores process and sub-process as text, PIC, `kelompok_ipo`, question number, clause, main question, sub-questions JSON, verification default, status. The service reads/writes this table. |
| System matching | `createChecklistFromRow()` in `checklistService.ts` uses `row.proses_id` to load `proses.nama_proses`, then filters active bank rows with exact text equality (`b.proses === prosesName`). It does not match by process ID. |
| System copy | Matching active rows are copied into `checklist_items`, including sub-process, group, number, clause, main question, and sub-question text. `bank_item_id` is retained but nullable (`ON DELETE SET NULL`). Existing copied text remains as a snapshot. |
| System groups | Current enum/migration support five process elements: Input Proses, Method Proses, Output Proses, Resource, Analisa Risiko. There is no distinct General Questions group. The supplied Workbook A's general questions cannot be represented faithfully without adding one. |
| Instruction process | `audit_instruction_rows.proses_id` is already a UUID FK to `proses.id` (`ON DELETE SET NULL`). `AuditInstructionRow` carries nullable `proses_id` and `tipe_baris` values Reguler, AuditProduk, AuditManufaktur, AuditShift. |
| Manufacturing bank | `checklist_manufaktur_bank_items` is separate, keyed uniquely by `(bagian, nomor)`, and stores clause, one question text, display order, and status. It has no process FK, sheet/source provenance, respondent grouping, or import support. |
| Manufacturing copy | `create_manufacturing_checklist_from_row()` creates header and inserts one `checklist_manufaktur_items` row per active bank item. The UI also exposes an explicit “add bank items” synchronization. Item rows keep `bank_item_id`, order and process number, but not a question-text snapshot. Rendering/findings use a live join to the bank. |
| Product checklist | `checklist_produk` → `checklist_produk_fase` → `checklist_produk_items` are audit-owned. A phase holds `nama_fase`, `nama_proses`, chart flag and inspection-standard/version; an item holds category, minimum sample, inspection item, tool, criteria, plus execution fields. There is no product bank/template table or bank reference. |
| Correct Product row | `ProductChecklistPanel` is selected only for `tipe_baris === AuditProduk`; `createProductChecklistFromRow()` rejects other types. The phase and item CRUD then operates on the audit's own tables. |
| Correct Manufacturing rows | `ManufacturingChecklistPanel` is selected for AuditManufaktur and AuditShift. Creation rejects other types. |
| Correct System row | `ChecklistTab` selects System for Reguler. Its creation helper is the System copy flow. |
| Excel dependency | `package.json` has no Excel/`.xlsx` parser dependency (`xlsx`, SheetJS, ExcelJS, etc.). There is no current import parser. No package change is proposed in P0. |
| RLS | Existing bank policies are hardened by later identity-scoped migrations. New template/import tables and import RPCs must follow those identity policies; do not copy the historical permissive policy pattern from the first Batch 1 migration. |

### Current three data flows

1. **System:** `checklist_bank_items` → process-name match → explicit System checklist creation → copied snapshot rows in `checklist_items` → System execution/Findings.
2. **Manufacturing / Shift:** `checklist_manufaktur_bank_items` → active-bank snapshot row creation → `checklist_manufaktur_items` references bank ID → UI/report joins current bank text → execution/Findings. Manufacturing and Shift share one checklist data structure; audit row type differentiates the workflow context.
3. **Product:** no bank → create `checklist_produk` from an AuditProduk row → users create phase and inspection items directly → execution/Findings. Workbook data cannot currently be reused as a template.

The known live Manufacturing text consumers found in the active root are `ManufacturingChecklistPanel.tsx`, `findingService.ts`, and SQL projections/functions in `20260821150000_create_batch6a_findings_plor.sql`, `20260822090000_create_batch6b_audit_execution.sql`, and `20260822110000_refine_batch6b_checklist_execution_separation.sql`. Initialization SQL also exists in `20260820130000_create_batch5c_manufacturing_shift_checklist.sql` and was replaced/extended in `20260820160000_scope_team_master_by_annual_plan.sql`. These are the minimum identified consumers; later migrations and SQL functions still require a full search before P1 is finalized.

### Current limitations

- The generic bank menu cannot import or distinguish type-specific templates and has no preview, mapping, validation, duplicate report, or import history.
- System process text is mutable and can be duplicated; exact comparison is brittle. Workbook stage/PIC/group data fits existing text fields except the General group and the need to explicitly preserve all five elements.
- Manufacturing `bagian/nomor/klausul/item_pemeriksaan` preserves basic question identity but not all source hierarchy/target audience/provenance or which source worksheets contained the shared question. If `bagian` encodes only A/B, the respondent categories become ambiguous or are lost.
- Manufacturing active bank item insertion currently copies identity only. Historical text remains dependent on mutable bank rows; soft deactivation avoids deleting the source but does not prevent editing it.
- Product cannot distribute one template to PO/EVA/LA by process. Recreating phases/questions per audit is manual and risks inconsistent criteria.
- `checklist_manufaktur_bank_items` source key `(bagian, nomor)` cannot represent the fixture's respondent group and clause scope, and question numbers reset in the source. Import duplicate keys must include report section + respondent group + clause scope + number/text, not just `(bagian, nomor)`.

## 2. Source Excel to database mapping

The mappings are proposed for import/template records. Audit header and execution observations are deliberately excluded from reusable bank records.

### A. Checklist Sistem workbook

| Source concept | Proposed destination | Import rule |
|---|---|---|
| Document audit number (`QA-06`) | Import-batch metadata only (`source_document_ref`), not process/question identity | Do not infer from sheet name. Supplied workbook has worksheet `QA-05` but content says `QA-06`; show mismatch in preview and require Admin confirmation/correction. |
| Worksheet name | Import source metadata (`source_sheet`) | Keep for provenance; do not use as QA number. |
| Main process/stage, e.g. “Tahap Design Produk Baru” | `checklist_bank_items.sub_proses` (or future normalized stage table) | Preserve order and exact label; map the top-level master process to `proses_id`. |
| PIC | `pic_sub_proses` | Preserve text as the workbook's PIC snapshot; future normalized PIC lookup is out of scope. |
| Five groups | `kelompok_ipo` | Map Input/Method/Output/Resource/Analisa Risiko to existing values; add distinct `Pertanyaan Umum` value. Never map general rows to Input by default. |
| Standard clause | `klausul` | Preserve source string; don't parse into numeric form. |
| Question number | `nomor` | Preserve text/leading zeros and within-group ordering. |
| Main question | `pertanyaan_utama` | One question record per main question. |
| Supporting/bullet questions | `sub_pertanyaan` JSON | Preserve order as `{teks}` entries; do not flatten into the main question. |
| Source row/order | new `source_order` and `source_sheet` provenance (or import detail table) | Retain deterministic workbook ordering. |

Four named stages and PICs from supplied description:

| Stage | PIC | Group values retained |
|---|---|---|
| Tahap Perencanaan dan Pertimbangan | Sales | Pertanyaan Umum plus any of the five process elements actually present |
| Tahap Design Produk Baru | Design | Pertanyaan Umum plus any of the five process elements actually present |
| Tahap Design Proses | PP dan PE | Pertanyaan Umum plus any of the five process elements actually present |
| Tahap Persiapan Produksi Massal | PP dan SMR Team | Pertanyaan Umum plus any of the five process elements actually present |

The importer must represent General Questions as group rows even if the current questionnaire's five-element enum does not permit them. A DB constraint, TypeScript union, UI grouping, copy logic, and ordering must be updated together in the implementation phase.

### B. Checklist Manufaktur / Shift workbook

| Source concept | Proposed destination | Import rule |
|---|---|---|
| Main question text, identical in B-column sequence on LA/ST/SMT/INJ | One canonical `checklist_manufaktur_bank_items` row | Fixture comparison found exact B-cell parity. Deduplicate across sheets using hierarchy + clause + text; keep source sheet list as provenance if applicability needs retention. |
| Worksheets LA, ST, SMT, INJ | `source_sheets` provenance | Store one canonical question set, not four copies. Applicability semantics remain for business confirmation; audit header values differ and must be excluded. |
| Section A: Laporan audit proses manufaktur / B: Laporan audit shift | `bagian` (or normalized `template_section`) | Keep A and B distinct. |
| Pertanyaan ke penanggungjawab proses / operator/inspector | New `target_audience` / `kelompok_pertanyaan` column | Do not overload `bagian`; respondents are a separate hierarchy dimension. |
| IATF clause reference | `klausul` | Preserve original text and multi-clause delimiters. |
| Numbered audit question | `nomor` | Preserve as text and scoped order. |
| B question cell (number and wording are embedded together) | `nomor` + `item_pemeriksaan` | Split leading number for indexing but preserve full raw cell; actual fixture includes line breaks/parentheses/bullets within the question block. |
| Workbook row order | `urutan_tampil` plus source order | Preserve order within section/audience; do not sort lexical question numbers as the only ordering. |

Current fields alone (`bagian`, `nomor`, `klausul`, `item_pemeriksaan`, `urutan_tampil`, `status`) are not sufficient to represent the verified respondent group and clause context. The fixture's question-cell sequence is identical across all four sheets; future versions still need preview comparison, source versioning, and conflict reporting. Whether the canonical question applies to every named worksheet remains a business decision.

### C. Checklist Produk workbook

| Source concept | Proposed destination | Import rule |
|---|---|---|
| Process shown on sheet: Injection / Surface Treatment / Assembling | `proses_id` on product template, with retained imported process label for review | Map only to a uniquely selected `proses.id`; show unmatched/ambiguous processes. PO/EVA/LA are source sheet labels, not process IDs. |
| Sheet PO / EVA / LA | `source_sheet` provenance | Map PO→Injection, EVA→Surface Treatment, LA→Assembling as supplied, subject to process mapping confirmation. |
| Tahap Produksi / Fase Penyerahan | Product template phase `nama_fase` and stable `urutan_tampil` | Preserve the two phase names as separate phases; don't conflate with source worksheets or process. |
| Inspection result/process chart | Nullable phase template `inspection_result_chart` | L8/L33 are labels; chart value cells are blank in these fixtures. Leave unspecified, not false/true. |
| Inspection standard/version | Nullable phase template `no_inspection_standard` | S9/S34 contain attachment instructions, not values. Do not treat them as version strings. |
| Category (Appearance, Dimensi, Karakteristik elektrik, Packing/label) and `n=...` | Product template category guidance structure | Preserve category and category-level sample guidance separately from item rows. |
| Item pemeriksaan | Product template item `item_pemeriksaan` | Reusable question/inspection item. |
| Alat pemeriksaan | Product template item `alat_pemeriksaan` | Reusable expected tool. |
| Standar/kriteria | Product template item `standar_kriteria` | Reusable acceptance criteria. |
| Jumlah sampel | Product item raw sample requirement text plus optional parsed count/unit | Preserve mixed values/units (`5 pcs`, `1 pce`, `5 Label`, `5 Bucket`); current numeric field is insufficient. Keep actual `jumlah_sampel` exclusively on audit item. |
| Audit number/date, part number, inspector, actual measurement/result/judgment | No bank destination | These belong to the audit header/execution or are source-only metadata; never import as reusable question/template fields. |

Product template proposal: `checklist_produk_bank_templates` (process FK, name/version/status/source metadata) → `checklist_produk_bank_fases` (phase name/order, optional phase process, nullable chart flag, optional standard/version) → category guidance records plus `checklist_produk_bank_items` (category, raw item sample requirement, optional parsed count/unit, inspection item, tool, criteria, order, status). Audit phase/item rows gain nullable source-template IDs and immutable copied snapshot fields; add snapshot storage for raw item sample text and category-level sample guidance. This keeps the product model separate from System and Manufacturing. The fixture chart/version values are missing, so do not seed false or fabricate values from attachment prompts.

## 3. Process-linking design

### Proposed relationship

- Add nullable `checklist_bank_items.proses_id uuid REFERENCES public.proses(id) ON DELETE RESTRICT` (or equivalent soft-retirement protection) and index it.
- Retain current `proses text` during compatibility/backfill. Treat `proses_id` as authoritative for new imports and audit checklist selection. Keep the text as a legacy label until all consumers are migrated; later removal is a separate reviewed migration, not part of import rollout.
- Change System bank retrieval to use the selected `row.proses_id` directly. Filter active items by exact UUID and continue enforcing `tipe_baris = Reguler` at the entry point.
- Add process FK to the Product template header; the same authoritative `proses.id` maps each process-specific product template to the correct Product audit row.
- Do not add one global process FK to Manufacturing bank items unless business confirms that workbook questions vary by process. The supplied workbook is shared across four plant worksheets and the current Bank is intended for both Manufacturing and Shift. If process specificity is later required, model it explicitly as template applicability rather than duplicating question rows.
- Avoid deleting referenced `proses` records; use active/inactive semantics and `ON DELETE RESTRICT`. The existing Instruction FK currently uses `ON DELETE SET NULL`, so changing it is a separate compatibility decision.

### Safe legacy backfill

1. Add nullable FK column and index first; do not block existing rows.
2. Build a review query mapping normalized `checklist_bank_items.proses` to `proses.nama_proses` (trim, collapse whitespace, case-fold only). Do not apply fuzzy/substring matching.
3. Backfill only where exactly one process matches. Where there are zero matches, duplicate process names, or multiple normalized matches, leave `proses_id` NULL and produce an Admin reconciliation list.
4. Compare counts and inspect all unmatched/ambiguous bank rows before making the field required for new import operations. Preserve original text to support auditability.
5. Once import and legacy UI paths write `proses_id`, enforce it at the service/domain boundary for newly created System records. A global `NOT NULL` may be deferred until all legacy data and rows are reconciled.
6. Ensure newly generated audit checklists select only from `proses_id`, so renamed process labels cannot silently change applicability.

`audit_instruction_rows.proses_id` is the authoritative upstream link. It already refers to `proses.id`; no new free-text process field should be added to that row.

## 4. Separate parsers and import preview

Create three pure parsing/validation modules, selected by explicit import type. Do not try to infer schema from arbitrary worksheet column positions or use one universal parser with silent fallbacks.

1. **System parser:** one worksheet expected; detect header/merged-cell layouts; reconstruct stage, PIC, group, clause, question number, main question and ordered bullets; preserve general group. Flag worksheet/document QA mismatch, blank hierarchy, duplicate numbers within a group, and ambiguous split rows.
2. **Manufacturing parser:** parse all selected sheets; produce one canonical question set plus sheet applicability; compare duplicate candidates by normalized full hierarchy, clause, and question text. Identical rows merge source-sheet metadata; conflicting rows remain separate preview conflicts for a human resolution. Keep A/B and respondent group dimensions distinct.
3. **Product parser:** parse PO/EVA/LA independently into process-specific templates; reconstruct phase metadata and item rows. Explicitly exclude audit/session header and all actual inspection-result fields. Require a process mapping for each sheet and flag missing phase/item criteria or invalid sample values.

### Proposed UI flow

- Add three explicit import actions under Bank Checklist: **Checklist Sistem**, **Checklist Manufaktur/Shift**, **Checklist Produk**. Each opens a type-specific wizard and accepts `.xlsx` only after parser/dependency selection is implemented.
- Step 1: choose file and confirm intended template/version; show file name and worksheet names. Reject wrong/unknown format without database writes.
- Step 2: parse locally and show row-level preview including ignored/retained rows, resolved hierarchy, process mapping, source sheet and warnings/errors. Allow column/header mapping only for recognized variants; never silently drop unknown content.
- Step 3: show duplicate classification: exact existing match, within-file identical duplicate, conflicting candidate, or new row. Require explicit choices for conflicts. Existing bank rows are not overwritten by default.
- Step 4: show counts and generated diff (insert/update/skip/deactivate). Import is one atomic server-side operation per confirmed batch; use staging/batch records or an RPC so partial data cannot be left behind.
- Step 5: commit, show import batch ID, inserted/updated/skipped/conflict counts and downloadable error report. Preserve original filename, template type/version, actor, timestamp and content hash/provenance.
- Keep imported bank data editable through type-specific bank screens, but changing/deactivating a template never mutates existing audit snapshots.

### Multi-sheet and duplicate behavior

- **Manufacturing:** verified B-column content is identical across LA/ST/SMT/INJ, so import one canonical question set; retain the sheet list as source/applicability metadata if confirmed. A changed wording/clause in future revisions creates a conflict or distinct version; never choose the first sheet silently.
- **Product:** PO/EVA/LA are distinct process-specific templates and must not deduplicate across different `proses_id`, even when item labels match. Within one process/template, deduplicate only exact same phase + category + item + criteria and report any conflicting duplicates.
- **System:** worksheet name is provenance, not process or audit identity. Duplicate identity should use process/stage/group/clause/question number plus normalized text; conflicting same-number questions require resolution.
- Normalize Unicode, whitespace and line endings for duplicate comparison, but store source text unchanged. Case-fold comparison may assist candidate detection; it must not rewrite the imported text.

## 5. Type routing and audit checklist creation

Current `ChecklistTab` already routes by `AuditInstructionRow.tipe_baris`: Reguler→System; AuditProduk→Product; AuditManufaktur/AuditShift→Manufacturing. Preserve this routing and add service-level guards at template initialization:

| `tipe_baris` | Template source | Audit-owned copy |
|---|---|---|
| `Reguler` | Active System bank records where `proses_id = row.proses_id` | `checklist_items` snapshot rows, including General and all five elements |
| `AuditProduk` | Active Product template where `proses_id = row.proses_id` | Checklist header plus copied phase and item snapshots |
| `AuditManufaktur` | Active Manufacturing shared bank/template | `checklist_manufaktur_items` snapshot rows |
| `AuditShift` | Active Manufacturing shared bank/template | `checklist_manufaktur_items` snapshot rows |

Importing a bank never creates or mutates an audit checklist. New template items are picked up only when an audit checklist is initialized or when an explicit Draft-only “sync missing items” action is run. Existing audit rows remain immutable snapshots. Ensure generated copy is atomic (header + all children together) and idempotent; a retry must not duplicate a bank item under the same audit checklist.

## 6. Historical data protection

### Manufacturing (high risk)

Current Manufacturing items retain `bank_item_id` but do not snapshot `item_pemeriksaan` or `klausul`. The UI loads `bank_item:checklist_manufaktur_bank_items(*)`, and report/finding SQL uses live bank text. Updating a bank item can rewrite the apparent historical question even though the checklist status is completed. A completed-checklist trigger protects checklist-owned rows, not the bank row.

Required protection before importing/updating the Manufacturing bank:

- Add snapshot columns on `checklist_manufaktur_items`: at minimum `bagian_snapshot`, `nomor_snapshot`, `klausul_snapshot`, `item_pemeriksaan_snapshot`, and optionally source template version/ID.
- At copy time populate every snapshot field atomically from the bank. Existing manual rows may have no bank source; leave snapshots null and use their existing manual fields (`no_proses_dicek`) without fabricating content.
- Backfill snapshots from the current joined bank row for existing bank-linked audit items before enabling bank edits/import. This preserves the best currently available historical representation; it cannot restore text that was overwritten before the migration.
- Update all checklist UI, finding creation, report, completion/read-model SQL to prefer snapshots for historical audit items. The bank relationship becomes provenance/navigation only.
- Keep `bank_item_id ON DELETE SET NULL` if desired after snapshot exists; do not use live bank text as the audit's source of truth. Prefer soft-deactivate and prevent physical deletion.
- Verify trigger/function/report consumers with repository-wide search before rollout; migration must cover every live-join dependency, not only the panel.

### System and Product

- System `checklist_items` already copies the question content. Maintain those columns as the authoritative audit snapshot; do not refresh them from bank on bank updates.
- Product template must copy phase/item fields into audit-owned `checklist_produk_fase` and `checklist_produk_items` at initialization. Add source-template IDs only for provenance; reports/findings read audit snapshots.
- On completed checklists, existing database protections already block changes to audit-owned content. Keep draft-only mutation behavior; bank imports must never update audit rows.
- Deactivation/removal from a bank affects future checklists only. No cascading delete from template rows into audit rows.

## 7. Proposed additive database changes

All changes below are proposals, not present in the repository today.

1. **System:** nullable `checklist_bank_items.proses_id` FK (`proses`, delete restricted) and index; add `Pertanyaan Umum` to allowed `kelompok_ipo` values and TypeScript domain constant; retain legacy `proses` text during migration. Add source provenance (`source_sheet`, `source_order`, optional `import_batch_id`) or normalized import detail relation.
2. **Manufacturing:** add explicit report section/respondent group/clause context and provenance (`source_sheets`, source order/version, optional import batch); revise unique key to include stable hierarchy. Do not blindly replace existing uniqueness until current data has been audited. Add snapshot columns to audit items as above.
3. **Product bank:** new template header, phase, category-guidance, and item tables, each with UUID PKs, stable order, status/version, timestamps, appropriate cascade only within template-owned children, process FK with delete restriction, and source/import provenance. Use nullable chart/version fields, raw item sample requirement text plus optional count/unit, and separate category-level `n=...` guidance. Add nullable template phase/item IDs and snapshot fields to corresponding audit tables while keeping copied values authoritative.
4. **Import bookkeeping:** import batch table with type, filename, file/content hash, template version, actor, status, counts and timestamps; optional row/source table to preserve worksheet/row provenance and duplicate resolution. Avoid storing workbook binaries unless retention policy requires it.
5. **Indexes:** System bank `(proses_id,status,sub_proses,kelompok_ipo,nomor)`; Manufacturing active/order plus identity index matching the confirmed full hierarchy; Product template `(proses_id,status)` and child `(template_id,urutan_tampil)`; import batch/type/time and source hash as needed. Add indexes to all new FKs.
6. **Constraints:** enum/check constraints for template types/status and nonnegative sample/order values; stable uniqueness scoped to template and all question hierarchy fields. Resolve existing duplicates before adding constraints.
7. **RLS/grants:** enable RLS on all new tables. Match current hardened identity model: Admin full CRUD; authorized auditor read only where needed to access a linked audit/template; import batch/staging writes via Admin-only guarded RPC/service boundary. No anon writes and no broad `USING (true)` policies. Snapshot columns inherit audit-item table policies.
8. **Atomicity:** use a transaction-backed Postgres RPC for final import commit and template-to-audit cloning; validate expected type/process/status, lock or version-check target template, write header/children, return counts. Do not emulate rollback in the browser.

Reconcile root migrations with the hosted schema before implementation, since `AGENTS.md` documents missing root migration history for several checklist and instruction tables. P0 does not inspect or mutate the live database.

## 8. Migration sequence

1. **Preflight:** reconcile actual hosted schema/migration ledger and current data; inventory all joins to Manufacturing bank fields; count duplicate process names, unmatched System bank process strings, duplicate source keys, and template/QA references. Back up/query counts before any backfill.
2. **Additive schema:** nullable System process FK + index; General group check update; Manufacturing hierarchy/provenance and snapshot columns; Product template tables/IDs; import batch/provenance tables; RLS and narrow grants. No destructive rename or table replacement.
3. **Safe backfills:** exact unique System process-name mappings only; preserve ambiguous rows as NULL and an explicit reconciliation report. Snapshot existing bank-linked Manufacturing items from current bank values. Seed Product templates only from reviewed workbook import, not guessed data.
4. **Service/read migration:** make imports and new item creation write structured process IDs and immutable snapshots; update every Manufacturing consumer to read snapshots. Keep legacy text fallback for pre-migration rows only where snapshot is null.
5. **Constraint tightening:** after mismatch review and adoption, add `NOT NULL`/validated constraints only where data proves it safe; retain legacy columns until all callers are retired.
6. **Post-migration verification:** run rollback-only SQL contract tests in non-Production, verify RLS with Admin/Auditor/unauthorized identities, and compare pre/post audit question text counts/hashes. Deploy/apply to Production only through the repository's normal approval/release process.

## 9. Risks and edge cases

- QA mismatch between worksheet `QA-05` and content `QA-06`; both values must be surfaced and neither silently treated as the other.
- Merged cells, blank continuation rows, line breaks and bullet glyphs alter parser row boundaries. These fixtures contain no formulas or hidden columns; Manufacturing has six hidden blank rows per sheet. Preserve coordinates, merge ranges and source order in preview/error output; diagnose formulas or hidden nonblank cells if future workbooks contain them.
- General System questions are not an IPO element and cannot be coerced into the existing five values.
- The four Manufacturing question-column sequences were verified identical. Audit header data differs; one repeated header row also differs in LA. Future workbook versions still require comparison.
- Duplicate manufacturing numbers may be valid under different section/respondent hierarchies; do not key by `nomor` alone.
- Product worksheet labels and process names are not guaranteed to equal `proses.nama_proses`; mapping must be explicit and reviewable.
- Product item sample text and category `n=...` are distinct; whether they are normative minimums remains unresolved. Preserve raw text and avoid numeric-only coercion.
- Import re-run/idempotency needs source identity and version semantics; otherwise repeated imports create duplicated records or overwrite approved bank content.
- Importing a revised workbook must not reactivate intentionally disabled questions or replace a locally corrected question without a visible diff and explicit selection.
- Existing manufacturing live joins mean a migration must update SQL triggers/views/findings/reports in addition to React rendering.
- Existing System checklist `metode_verifikasi` is required historically while current target execution has retired active method behavior; import should not assign an assumed verification method.
- Fixture facts are verified, but only these representative workbooks have been inspected; future workbook revisions may change layouts and need schema-version detection/preview diagnostics.
- No Excel parser is installed. P1 must compare browser-compatible parsing options and bundle/security implications, then obtain package approval through normal dependency review; do not assume Node-only ExcelJS works in Vite browser code.

## 10. Implementation phases P1–P4

### P1 — Schema and historical protection

**Goal:** establish safe structures and protect existing audit history before import writes.

Files to modify:

- `supabase/migrations/<new additive migration>` — System process FK/group, Manufacturing snapshot/provenance, Product template schema, import metadata, indexes, RLS.
- `src/lib/types.ts`
- `src/lib/enums.ts`
- `src/services/checklistManufakturService.ts`
- `src/services/checklistProdukService.ts`
- `src/services/checklistService.ts`
- `src/services/findingService.ts`
- `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx`
- Corrective migration functions replacing live bank joins from the identified Batch 6a/6b migrations `20260821150000_create_batch6a_findings_plor.sql`, `20260822090000_create_batch6b_audit_execution.sql`, and `20260822110000_refine_batch6b_checklist_execution_separation.sql`; do not rewrite these historical migrations if applied.
- Re-run a full active-root search for every `checklist_manufaktur_bank_items` join before finalizing P1 scope, including later report/read-model SQL.
- `PROJECT_STATUS.md` after this implementation task, per repository instructions.

Deliverable: exact unique process backfill report and snapshots; existing audit visible text remains unchanged in regression fixtures.

### P2 — Parser and import domain layer

**Goal:** parse three formats without database writes, preserving hierarchy and explainable duplicate outcomes.

Files to modify:

- `src/lib/checklistImport/types.ts` (or equivalent pure domain schema)
- `src/lib/checklistImport/systemParser.ts`
- `src/lib/checklistImport/manufacturingParser.ts`
- `src/lib/checklistImport/productParser.ts`
- `src/lib/checklistImport/normalize.ts` and `duplicateDetection.ts`
- `src/services/checklistImportService.ts` for preview persistence/validation APIs (if preview is server staged)
- `package.json` and lockfile only after selecting/approving a browser-compatible parser; no dependency change is part of P0.
- `tests/checklist-import-*.test.*` and fixture workbooks or sanitized fixture data.

Deliverable: parser outputs are deterministic and source-cell traceable; tests cover workbook variants before UI commit exists.

### P3 — Three-type preview and Admin import UI

**Goal:** provide explicit type-specific wizard, mappings, duplicate review, diff and atomic commit.

Files to modify:

- `src/components/pages/BankChecklistPage.tsx` (navigation/type selection; retain existing CRUD where appropriate)
- New `src/components/pages/bank-checklist/ChecklistImportWizard.tsx`
- New type preview components for System, Manufacturing/Shift, Product
- `src/services/checklistImportService.ts`
- `supabase/migrations/<new additive RPC/policy migration>` if commit uses guarded atomic RPC
- `src/lib/types.ts` for persisted batch response types if needed
- `PROJECT_STATUS.md`

Deliverable: dry-run preview, explicit unresolved/conflict states, confirmation diff, atomic import result and batch provenance. No direct Supabase access from UI components.

### P4 — Template-to-audit integration and release hardening

**Goal:** apply the correct type-specific templates to future audit checklists and verify end-to-end snapshots.

Files to modify:

- `src/services/checklistService.ts` (System FK selection and General group copy)
- `src/services/checklistManufakturService.ts` (snapshot initializer/idempotent sync)
- `src/services/checklistProdukService.ts` (clone selected process template into audit phases/items)
- `src/components/pages/instruksi-audit/ChecklistTab.tsx`
- `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx`
- `src/components/pages/instruksi-audit/ProductChecklistPanel.tsx`
- `src/components/pages/BankChecklistPage.tsx` or new type-specific bank/template panels
- `supabase/migrations/<new additive migration>` for atomic clone function/constraints if required
- `tests/` covering routing, idempotency, snapshots, RLS and workflow completion
- `PROJECT_STATUS.md`

Deliverable: Reguler uses only System bank, AuditProduk uses only Product templates, AuditManufaktur/AuditShift use only Manufacturing bank, and each copy is isolated from later template edits.

## 11. Test and acceptance criteria

### Parser and preview

- System fixture verifies all four stages, inline PIC values, multiple clause references, question numbers, main questions, ordered dash sub-questions, all five group headings and a separate General Questions group; Y/Z/AA/AB are excluded.
- System QA sheet/document mismatch is a blocking or explicit-confirmation warning; parser does not substitute one value for another.
- Manufacturing fixture reads LA/ST/SMT/INJ, verifies the identical 80-cell B sequence and 49 question-prefix rows, imports the canonical set once, retains sheet provenance as configured, and reports any future clause/hierarchy/text conflict. Audit header values are excluded.
- Manufacturing tests prove duplicate numbering in different section/respondent groups does not collide.
- Product fixture maps PO/EVA/LA to Injection/Surface Treatment/Assembling; preserves both phases, category rows including same-row tool/criteria/sample values, named items and merged continuations; leaves blank chart/version unspecified; preserves raw mixed-unit sample text; reports EVA `()`/`@`; and excludes audit headers/results/judgements.
- Blank rows, merged-cell continuation, duplicate rows, malformed values, unsupported sheets, formulas, and empty workbook produce row/cell-specific diagnostics with no database writes.
- Preview totals reconcile to inserted/updated/skipped/conflict counts; rerunning identical source/version is idempotent.

### Process linking and database

- Exact unique legacy process names backfill; zero-match and multi-match rows remain NULL and appear in reconciliation output. No fuzzy assignment occurs.
- New System imports require a valid `proses_id`; process delete is restricted when referenced by bank/templates.
- System checklist matching works by UUID after a process rename and never matches another process sharing the same label.
- General Questions survive DB constraint, API, display, copy, grouping, and ordering without being counted as one of the five process elements.
- FKs, uniqueness, indexes and RLS are exercised by migration tests. Non-Admin cannot import/edit banks; authorized auditor read scope follows existing identity controls; anon writes are denied.

### Workflow routing and historical protection

- Reguler only initializes System items; AuditProduk only clones Product template; AuditManufaktur/AuditShift only initializes Manufacturing items; mismatched service calls fail before writing.
- Header + child template copy is atomic and retry-safe. A failure leaves no partial checklist or children.
- Manufacturing audit rows snapshot all bank-visible labels/clause/question fields. Updating or deactivating the source bank item leaves old Draft and completed checklist display/report/finding text unchanged.
- Product template edits after checklist creation leave audit phases/items unchanged; System behavior remains snapshot-based.
- Existing completion/observation/Finding safeguards continue to pass; imports cannot alter checklist execution values, findings, evidence, or completed audits.
- Migration comparison verifies counts and visible text for existing checklist rows before/after applying snapshot fallback.

### Acceptance gate

P0 report is complete when reviewers approve the schema/mapping design, reconcile the hosted schema, and confirm Product sample-size semantics/category-row treatment and Manufacturing worksheet applicability. The supplied fixtures have been directly inspected. P1–P4 completion requires the applicable migration, parser, UI, RLS, routing and historical snapshot criteria above. No implementation or database claim is made by this report.

## 12. Exact implementation file scope summary

| Phase | Exact intended files |
|---|---|
| P1 | New additive `supabase/migrations/*.sql`; `src/lib/types.ts`; `src/lib/enums.ts`; `src/services/checklistBankService.ts`; `src/services/checklistManufakturService.ts`; `src/services/checklistProdukService.ts`; `src/services/checklistService.ts`; `src/services/findingService.ts`; `src/components/pages/instruksi-audit/ManufacturingChecklistPanel.tsx`; corrective SQL function definitions replacing live joins in the identified Batch 6a/6b migrations; `PROJECT_STATUS.md`. |
| P2 | New `src/lib/checklistImport/{types,normalize,duplicateDetection,systemParser,manufacturingParser,productParser}.ts`; new `src/services/checklistImportService.ts`; parser fixtures/tests; `package.json` and lockfile only if approved parser dependency is selected. |
| P3 | `src/components/pages/BankChecklistPage.tsx`; new `src/components/pages/bank-checklist/ChecklistImportWizard.tsx` and type preview components; `src/services/checklistImportService.ts`; new additive migration for guarded import RPC/RLS if used; `src/lib/types.ts`; `PROJECT_STATUS.md`. |
| P4 | `src/services/checklistService.ts`; `src/services/checklistManufakturService.ts`; `src/services/checklistProdukService.ts`; `src/components/pages/instruksi-audit/ChecklistTab.tsx`; `ManufacturingChecklistPanel.tsx`; `ProductChecklistPanel.tsx`; Bank Checklist/template UI; new additive clone/constraint migration if required; routing/snapshot tests; `PROJECT_STATUS.md`. |

Actual source files in each phase must be narrowed after P1's complete dependency search and confirmation of which migrations are already applied. This report itself is the only file changed in P0.

## Differences from the original P0 assumptions

1. **Fixture availability:** Original P0 said the workbooks were absent and exact layout/duplicates were unverified. They are now present under `tests/fixtures/checklist-import/`; all worksheets and stored cell values were inspected. Formula count is zero in every sheet. No worksheet/column is hidden; six blank rows are hidden on each Manufacturing worksheet.
2. **System identifier mismatch:** Original P0 repeated the supplied description. Direct inspection confirms sheet `QA-05` and E7 document number `QA-06`; the mismatch is verified, not inferred from filename alone.
3. **System column mapping:** Original P0 did not know exact coordinates. Actual mapping is stage/PIC embedded in B22/B76/B170/B273, group headers in H, clause references in B, question number in H, and question text/bullets in I. General questions are B11:B19 with no IPO heading. PIC is embedded in stage strings, and clause/question text spans physical continuation rows.
4. **System groups/clauses:** The workbook spells group V “RISK AND OPPORTUNITY”, not “Analisa Risiko”. Some question numbers have multiple standard clauses. Evaluation columns Y/Z and auditor notes AA/AB contain audit-time data and must be excluded.
5. **Manufacturing duplicate statement:** Original P0 treated identical main-question contents as supplied information awaiting comparison. Comparison now verifies identical populated B-column sequences across LA/ST/SMT/INJ: 80 B cells and 49 rows beginning with question numbers. No question/clause/order conflict was found in those cells. Sheet audit headers differ and are excluded. LA has a page-header omission at H/R row 217.
6. **Manufacturing hierarchy/numbering:** Original P0 did not know physical structure. Section, respondent group and IATF clause are context rows in B; question number is embedded in the same B cell as question text. Numbering is scoped/restarted, clauses repeat at page breaks, and question cells contain internal line breaks/sub-prompts. The existing `(bagian, nomor)` uniqueness is therefore not an adequate natural key.
7. **Product process/phase values:** Original P0 used the supplied process mapping. The actual cells verify PO→Injection, EVA→Surface Treatment, LA→Assembling at A9; production is A7/A9, handover A32/A33. Handover process value is blank, not inherited from A9.
8. **Product chart/version:** Original P0 proposed preserving chart/version fields but did not know if values existed. The fixtures only contain chart/version labels and attachment instructions; actual values are blank. These fields must remain unspecified, not be imported as false or as instruction text.
9. **Product category rows:** Original P0 treated bracketed categories chiefly as group headings. Actual B12/B37 category rows also carry meaningful tool/criteria/sample values in K/O/S; other category rows can have only `-` placeholders. Parser/model must preserve same-row category-level check data and distinguish it from category-only guidance without fabricating item names.
10. **Product sample values and continuations:** Original P0 proposed a numeric minimum sample. Actual values are mixed raw text/units (`5 pcs`, `1 pcs`, `1 pce`, `5 Label`, `5 Bucket`), some category-level and some item-level; EVA's `Berat Cat` sample is blank. Tool and criteria values span continuation rows. EVA handover also contains literal `()` and `@` cells that need preview diagnostics.
11. **Parser edge cases:** Original P0 listed merged cells/formulas/hidden rows as possible risks. Merged ranges and continuation rows are confirmed and abundant (System 65 merges; each Product sheet 186; Manufacturing 143–148). Formulas are absent, and hidden Manufacturing rows are blank in these fixtures, so those specific risks are not present in this fixture version; parsers should still diagnose them in future files.
