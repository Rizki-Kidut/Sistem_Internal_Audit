# P2.2.3 — External Link Policy & Source Workbook Investigation

**Date:** 15 Dec 2026
**Branch:** `feature/bank-checklist-foundation`
**Decision:** `SOURCE REMEDIATION REQUIRED`

## 1. Executive decision

Keep the mandatory external-link rejection policy. Require the document owner to provide newly
approved, cleaned source workbooks before import compatibility work can treat these three files as
accepted fixtures. Do not whitelist the current link structures and do not begin P2.3.

The visible checklist cells appear self-contained: all three workbooks have zero worksheet formula
elements, and questions, numbering, clauses, process/phase labels, and sample text are stored as
ordinary cell values. However, the workbooks also contain dozens of external-workbook defined-name
references, cached values from external workbooks, and a drawing action on the Logo picture that
points to a named macro in an external legacy `.xls` workbook. Therefore “the worksheet cells still
look the same” is not enough to call removing the links harmless. The click action in particular is
an actual workbook feature associated with one of the blocked targets.

No source-owner-cleaned workbook was available. No original bytes were changed, no target was
accessed, no formula or macro was executed, and no sanitized copy was created or presented as a
passing fixture.

## 2. Scope, current state, and evidence integrity

Required instructions and P2.1, P2.2, P2.2.1, and P2.2.2 reports were reviewed. The active branch is
`feature/bank-checklist-foundation`. The working tree contained pre-existing application, migration,
test, and documentation edits; those were preserved. Investigation used copies of the three checked-in
workbooks under `/tmp/bank-checklist-p223-poc/input/` and Python standard-library ZIP/XML reads only.
Detailed machine-readable inventories, including exact raw targets, are in
`/tmp/bank-checklist-p223-poc/results/`. Raw internal path strings are not repeated in this repository
report because they contain personal local paths and internal share names; the target aliases below
preserve their type, filename, package part, and relationship mapping. No `project/` files, application
files, manifests, database, migration, audit snapshot, Staging, or Production were modified or used.

| Original workbook | Bytes | SHA-256 | External-link parts | P2.2.2 preflight result |
|---|---:|---|---:|---|
| `CL FY 2026 - QA-06 (Manufactur Awal).xlsx` | 74,114 | `c8d805df9f345749d3489a5e171c4f3fc38b764fc9b26c94d0e430bd2571a413` | 8 | Rejected: external links |
| `Check List FY 2026 - Manufactur Fact 1 + Shift 1.xlsx` | 203,740 | `9ddbc097784282cd24b593406f601a721eb57febed7a541665e696c45bcbad77` | 11 | Rejected: external links |
| `Check List Audit Produk (Laporan) - Factory 1.xlsx` | 84,730 | `0146506f7d6acf7de9cc6531b29e8842612bd95ddd802c723ef747169a7c59b8` | 8 | Rejected: external links |

The copied source hashes match the recorded P2.2.2 hashes. The P2.2.2 decision remains partial; this
investigation does not upgrade that result or approve a parser.

## 3. External-link inventory and relationship analysis

For every row below, the workbook has an `<externalReference r:id="…"/>` in `xl/workbook.xml`, the
same ID maps to an `externalLink` relationship in `xl/_rels/workbook.xml.rels`, and that relationship
targets the listed `xl/externalLinks/externalLinkN.xml` part. Each link part contains an
`externalBook r:id="rId1"`; its sibling `.rels` file maps `rId1` to an
`externalLinkPath` relationship with `TargetMode="External"`. All are reachable OOXML relationships,
not orphan ZIP members.

Target labels are privacy-preserving aliases for the exact raw strings retained in the temporary JSON
inventory. `file:///\\…` targets are UNC paths; `file:///C:\…` targets are local Windows files;
slash-rooted legacy targets are classified as rooted filesystem references with resolution unknown.
No HTTP(S) external relationship target was found.

| Target | Target kind and displayed target | System part / relationship | Product part / relationship | Manufacturing part / relationship |
|---|---|---|---|---|
| T01 | UNC, `…/fa-1102.xls` | `externalLink1.xml` / `rId2` | `externalLink1.xml` / `rId4` | `externalLink1.xml` / `rId5` |
| T02 | UNC, `…/Deliv1.xls` (Ise PPC host) | `externalLink2.xml` / `rId3` | `externalLink2.xml` / `rId5` | — |
| T03 | UNC, `…/Deliv1.xls` (separate PPC host) | — | — | `externalLink2.xml` / `rId6` |
| T04 | Local Windows file, `C:\NEW COST\MITSUBA\STM-AC2.xls` | — | `externalLink3.xml` / `rId6` | `externalLink3.xml` / `rId7` |
| T05 | Rooted filesystem reference, `/NEW COST/MITSUBA/STM-AC2.xls` | `externalLink3.xml` / `rId4` | — | `externalLink4.xml` / `rId8` |
| T06 | Local Windows user Temp path, `…/103いわき_201504.xls` | — | `externalLink4.xml` / `rId7` | `externalLink5.xml` / `rId9` |
| T07 | Rooted user Temp reference, `/Users/…/103いわき_201504.xls` | `externalLink4.xml` / `rId5` | — | `externalLink6.xml` / `rId10` |
| T08 | UNC, `…/KGFA.KGGA/企画収益性.xls` | `externalLink5.xml` / `rId6` | `externalLink5.xml` / `rId8` | `externalLink7.xml` / `rId11` |
| T09 | UNC, `…/Data Entry for ANF.xls` | `externalLink6.xml` / `rId7` | `externalLink6.xml` / `rId9` | `externalLink8.xml` / `rId12` |
| T10 | UNC, `…/IT…BD2.xls` | `externalLink7.xml` / `rId8` | `externalLink7.xml` / `rId10` | `externalLink10.xml` / `rId14` |
| T11 | Local Outlook-cache file, `…/Logo ISE (2).xls` | — | `externalLink8.xml` / `rId11` | `externalLink11.xml` / `rId15` |
| T12 | Rooted user Outlook-cache reference, `/Users/…/Logo ISE (2).xls` | `externalLink8.xml` / `rId9` | — | — |
| T13 | UNC, `…/HONDA/HD-PART.XLS` | — | — | `externalLink9.xml` / `rId13` |

The workbooks also contain an `x15ac:absPath` SharePoint directory URL in workbook metadata. This is
not an external relationship and was not fetched; its path identifies the document location and is
intentionally not reproduced here. T12 is present in System `externalLink8.xml` / `rId9` rather than
T11; the table distinguishes the rooted legacy spelling from the `file:` local path spelling used by
Product and Manufacturing. Across the three files this is 27 external-link parts/relationships and 13 distinct raw target
strings. Targets include UNC shares, local Windows paths, and old rooted paths. None was opened,
resolved, or network-accessed.

### Link metadata, cached values, and consumers

| Workbook | Link indices with workbook defined-name references | Defined-name reference instances | `#REF!` among those instances | Non-empty cached external cells |
|---|---|---:|---:|---:|
| System | 1–7 | 14 | 6 | 465 |
| Product | 1–7 | 32 | 24 | 465 |
| Manufacturing | 1–10 | 46 | 26 | 32 |

Some names are repeated at workbook and per-sheet scopes. The cached values are stored inside the
external-link parts' `sheetDataSet`; they are cached external workbook data, not checklist sheet
cells. Many external sheet-data records carry `refreshError="1"`, consistent with stale/unavailable
sources. The investigation did not read those external targets.

The final external target in each workbook (System link 8, Product link 8, Manufacturing link 11)
also contains an external-book defined name `Picture1_Click`. Each workbook's Logo `Picture 1` drawing
has an `xdr:pic` macro attribute pointing at that name: `[8]!Picture1_Click` in System and Product,
`[11]!Picture1_Click` in Manufacturing. Product has three such picture actions; Manufacturing has
four; System has one. This associates the link with drawing interaction, not only passive metadata.
The target is a legacy `.xls` file; its contents were not accessed, so no claim is made about whether
the target contains VBA or what the action would do. The source package itself has no VBA project
part or macro-enabled content type.

Other workbook feature inventory:

- No worksheet `<f>` formula cells were found in any original workbook. External references do appear
  as formula text in `workbook.xml` `<definedName>` elements; some resolve to external ranges and
  many are already `#REF!`. They are workbook-level names, not formulas used by checklist cells.
- No chart parts were found. Drawings are present: the Product and Manufacturing books include
  checkbox/form-control-related objects and all three include logo pictures. The drawing macro
  action described above is the direct external-workbook association found there.
- No worksheet data-validation elements were found.
- External-link paths are referenced by workbook `externalReferences` and named formulas. There are
  no external HTTP hyperlinks or other external relationship types in package `.rels` files.

## 4. Checklist-content and workbook-behavior impact

| Concern | Read-only evidence | Assessment |
|---|---|---|
| Visible questions, question numbers, clauses, process/phase labels | Cell data is stored directly in worksheet/shared-string XML; no worksheet formulas | No direct cell-formula dependency on external workbooks was found. The actual imported cell values appear self-contained. |
| Merged cells | System 65; Product 558; Manufacturing 582 merge ranges | Merges are in worksheet XML, separate from external-link parts. Removing link relationships alone does not change those range records. |
| Formatting | Cell style IDs and shared styles live in worksheet/style XML | The link parts do not supply cell styles. A real Excel re-save could still rewrite formatting/layout, so source-owner output needs golden comparison. |
| Data validation | Zero worksheet validation rules | No current data-validation rule references an external name. |
| Named ranges | 49 System, 162 Product, 204 Manufacturing defined names; external references as tabulated above, with many broken `#REF!` values | These are workbook behavior and cannot be called irrelevant from sheet-cell equality alone. Some may be legacy debris; some are referenced by drawing behavior. Owner review is needed. |
| Print layout | Valid local `_xlnm.Print_Area` ranges exist (System blocks within `B1:AE430`; Product per-sheet ranges `A1:AH55`; Manufacturing per-sheet ranges `A1:AD324`). Other legacy print-name entries include `#REF!`. | Current visible print areas use local ranges; external references are not embedded in those valid print-area expressions. Still verify pagination/print output after owner cleanup. |
| Calculation metadata | `calcPr` contains only a calculation ID; workbook has no worksheet formulas and no `calcChain.xml` | No checklist-cell recalculation dependency was identified. Externally defined names remain potential workbook behavior; do not evaluate them. |
| Picture/checkbox/drawing behavior | Logo picture `macro` attributes reference external `Picture1_Click`; form-control-related objects exist in Product and Manufacturing | External references are not wholly inert. Removing/ignoring them could break or change interactions. |

The absence of worksheet formulas is strong evidence that external links are not required to render
the checklist question content from raw cells. It is not proof that the entire workbook behaves the
same after link cleanup: named ranges, drawing actions, embedded cached data, and Excel's link-update
or repair behavior remain relevant. No desktop Excel open/save or “update links” action was performed.

P2.2.2 compared worksheet raw strings, cell addresses, merges, sheet order, and references against
temporary sanitized controls. Those controls were explicitly not approved fixtures. This investigation
created no new sanitized copies and claims no source workbook passes the strict preflight.

## 5. Remediation options

| Option | Security implications | Fidelity and operations | Impact / Product Owner approval |
|---|---|---|---|
| **A. Source-owner remediation (recommended and required)** | Owner removes external workbook relationships, cached external data, stale external defined names, and the Logo picture external macro action. The import gate continues rejecting external relationships, external formula references, and drawing macro actions. No external target is followed. | Owner must determine whether checkboxes/logo action are needed, remove or replace them deliberately, save a new approved workbook, and compare cells, styles, merges, print layout, and required controls to a golden checklist. Assign a template/source revision and hash the approved bytes. | Applies to System, Product, and Manufacturing; one clean approved file per format, with Manufacturing shared-sheet consistency retained. Product Owner/document owner approval required for each replacement and its import meaning. |
| **B. Strict rejection** | Strongest and simplest untrusted-file boundary; no external data, hyperlink, named external formula, or macro action is accepted. | Current files cannot be imported; operations wait for corrected sources. | Applies to all three formats. It is the current security rule and remains in force. Product Owner may approve continued blocking, but cannot waive the mandatory policy in this phase. |
| **C. Controlled compatibility research** | A hypothetical parser could treat link parts as opaque and never resolve targets, evaluate names, or execute drawing actions. That is not demonstrated for the present parser boundary. Cached data, external defined names, the `Picture1_Click` macro reference, and library/network-resolution behavior make a broad whitelist unsafe. | Would require a separate threat model and browser tests proving zero network/file access, no formula/name evaluation, no macro/drawing execution, deterministic warnings, and exact checklist-cell fidelity. It would not preserve full workbook interaction semantics. | Affects all three formats and would need explicit Product Owner plus security/architecture approval. Not implemented or authorized; current evidence does not justify selecting it. |

## 6. Security assessment and regression evidence

- The P2.2.2 rule to reject external links was correct. Each external target is reachable from workbook
  metadata, and some link parts include cached external values. The linked paths include local files,
  network shares, and stale rooted filesystem paths.
- The macro click reference is a material additional finding. Even though the package has no embedded
  VBA project, the logo drawing delegates click action to a named macro in an external `.xls`. It
  should be rejected by future preflight rules; current preflight's check for embedded VBA/macro parts
  alone does not establish that drawing action attributes are absent.
- Workbook defined names contain external reference tokens even in P2.2.2's sanitized test controls,
  because those controls removed external parts/rels but did not remove or repair every defined name
  or the drawing macro attribute. Their pass result only tests worksheet parsing, not a fully cleaned
  workbook or complete external-link policy. A future validator must scan workbook defined names and
  drawing/action attributes as well as ZIP parts and relationship targets.
- Regression evidence: the original file sizes and SHA-256 values match P2.2.2, and that run rejected
  each original before SheetJS with `OOXML_EXTERNAL_LINK`. This phase independently re-read all three
  copied ZIP/XML packages and confirmed external relationship/part counts 8/8/11 and the same source
  hashes. No synthetic or sanitized workbook was counted as an accepted fixture.

## 7. Product Owner decisions required

1. Provide one owner-approved, externally cleaned source workbook for each format. Confirm whether
   the Logo picture action and checklist checkboxes are needed and define an approved replacement if
   needed.
2. Approve the cleaned workbook's exact source revision/template name and the expected visible and
   printable checklist behavior.
3. Reconfirm the P2.2 product mappings, Product template naming/version policy, handling of `()` and
   `@`, and duplicate conflict policy; this investigation does not resolve those prior decisions.
4. Decide whether the cleansed official fixture bytes may replace the current files in parser golden
   testing. The current source files remain preserved until that approval.

## 8. Remaining risks and recommended next action

The current files contain stale legacy paths, external cached content, externally scoped names, and
external picture macro actions. Removing only the `externalLinks` directory or relationship entries
would leave dangling workbook names and drawing macro attributes; doing so is not source remediation.
Opening/saving through Excel can change unrelated OOXML, formatting, print layout, or controls, so the
owner-produced workbook must be re-inventoried and compared against approved checklist content.

**Next action:** request source-owner remediation and Product Owner sign-off. Keep strict external-link
rejection in place. Once clean approved originals exist, rerun structural/fidelity regression and
extend preflight to reject external formula tokens in defined names and external macro/action
attributes in drawings. P2.2.2's XML streaming and hard Worker timeout gaps remain separate gates.
P2.3 is not authorized.

## 9. Scope and verification

Files changed in the repository: this report and `PROJECT_STATUS.md` only. All copies and machine
inventories are under `/tmp/bank-checklist-p223-poc/`. No application source, package manifest,
database, migration, audit snapshot, nested `project/`, Staging, or Production was changed or accessed.
No formulas or macros were executed and no external target was accessed.
