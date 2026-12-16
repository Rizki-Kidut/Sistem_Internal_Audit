# P2.2.2 — Hardened OOXML / ZIP Preflight Proof of Concept

**Date:** 15 Dec 2026
**Branch:** `feature/bank-checklist-foundation`
**Decision:** `PREFLIGHT PARTIAL — ADDITIONAL SECURITY WORK REQUIRED`

## 1. Result

A disposable Python standard-library preflight prototype was built under `/tmp/bank-checklist-p222-poc`. It validates the ZIP central directory/local headers, streams DEFLATE output in bounded chunks to temporary files, verifies actual byte counts and CRCs, and performs strict OOXML structure checks before the SheetJS call boundary. Synthetic expansion fixtures with lying size declarations were rejected by actual streaming counters. The isolated SheetJS integration invoked the parser only after preflight passed; all 36 rejected hostile matrix cases had `sheetjsInvoked: false`. The three original fixtures were separately rejected at the preflight boundary.

**The architecture is not approved for browser implementation yet.** All three original unmodified workbooks contain external-link parts and external relationship targets. They must be rejected under the required policy, so they cannot also pass the required original-fixture gate. In addition, the PoC uses Python `ElementTree.fromstring()` for individual XML members, which materializes each XML tree before counting worksheet cells, and its 10-second deadline is cooperative rather than a verified hard browser watchdog. Browser Worker runtime, memory limits, and kill-on-timeout were not tested. These gaps preclude a safety claim.

## 2. Isolation, artifacts, and provenance

Required repository documents and the P2.2.1 PoC were reviewed. Work remained on `feature/bank-checklist-foundation`. Original workbook bytes were copied to `/tmp/bank-checklist-p222-poc/fixtures/original/`; all code, package artifacts, generated controls, hostile cases, and outputs are under that temporary directory. The application tree, nested `project/`, database, migrations, audit snapshots, Staging, and Production were not modified or accessed.

| Component | Exact version/source | SHA-256 / license | Dependency facts |
|---|---|---|---|
| ZIP/XML preflight prototype | Python standard library, Python 3.14.2; zlib runtime 1.3 | Prototype `preflight.py`: `376b331ead50c81d002bddd702d5ad250396aa63e09b426275f1990af4751d0f`; Python PSF-2.0, zlib permissive license | No added Python packages. Uses `struct`, `zlib.decompressobj`, `xml.etree.ElementTree`, temporary files, and standard filesystem APIs. |
| SheetJS integration candidate | `xlsx` 0.20.3 from official `https://cdn.sheetjs.com/xlsx-0.20.3/xlsx-0.20.3.tgz` | `8dc73fc3b00203e72d176e85b50938627c7b086e607c682e8d3c22c02bb99fe8`; Apache-2.0 | The tarball was copied from the previously verified P2.2.1 artifact into this PoC and locally installed under `/tmp/bank-checklist-p222-poc/runtime`; its package declares no runtime dependencies. No application manifest/lockfile was changed. |

No third-party ZIP or XML dependency was added. The P2.2.1 npm advisory scan and SheetJS security review remain applicable to the exact same SheetJS artifact; this phase does not replace a fresh advisory review before any production pin.

## 3. ZIP preflight design implemented

The prototype performs these checks before inflating an entry:

- Checks filesystem size against 5 MiB **before reading the archive bytes**.
- Locates EOCD in the bounded ZIP comment window; checks exact comment/archive end, disk fields, entry counts, central-directory offset/size, ZIP64 sentinels/locator/extra fields, and central record bounds.
- Enforces at most 2,000 entries; methods 0 (stored) and 8 (DEFLATE) only; rejects encryption and unsupported general-purpose flags.
- Normalizes decoded UTF-8/CP437 paths with percent decoding and Unicode NFC; rejects NUL, absolute/drive paths, backslashes, dot/traversal segments, and duplicate normalized names.
- Compares local and central names, flags, methods, CRC/sizes (except supported data-descriptor form); validates descriptors and ensures local entry extents do not overlap each other or the central directory.
- Rejects per-entry declared expansion over 10 MiB, declared total expansion over 30 MiB, and declared compression ratios above 100:1.

Each entry is then streamed from the in-memory compressed archive through `zlib.decompressobj(-15)` in at most 64 KiB output chunks into a temporary file. The prototype increments actual per-entry and aggregate expanded-byte counts, actual compression ratio, CRC-32, and wall-clock deadline checks for each chunk. It aborts when a counter exceeds its limit. It does not call `zipfile.extractall()` or another eager full-archive inflater and does not retain all decompressed members in memory. Actual sizes/CRCs are compared with declarations after streaming; aggregate actual expansion can therefore trigger before a lying per-entry size is reported. Temporary extracted members are removed at function exit.

This is a PoC ZIP reader, not a reviewed or fuzz-tested production ZIP implementation. It intentionally rejects unsupported ZIP64. Decompression uses DEFLATE and stored methods only. Browser memory behavior is not inferred from this Python prototype.

## 4. OOXML validation implemented

The prototype requires `[Content_Types].xml`, `_rels/.rels`, `xl/workbook.xml`, `xl/_rels/workbook.xml.rels`, and every referenced worksheet file. It parses content types, package/workbook relationships, workbook sheets, optional styles/shared strings, and worksheets; validates the root workbook relationship, duplicate relationship IDs, worksheet relationship targets, sheet names/order, hidden/veryHidden state, shared-string indices, and cell style indices.

It rejects external relationship targets and `xl/externalLinks` parts, macro-enabled/VBA/ActiveX/OLE/embedded executable content, DTD/entity declarations, XML members above the entry limit, text nodes above 1 MiB, excessive attribute counts, formulas anywhere in worksheet XML, error cells, invalid/out-of-order cell references, unsupported row/column addresses, inconsistent worksheet dimensions, invalid/overlapping/out-of-bounds merges, more than 20 sheets, more than 20,000 actual nonempty rows, and more than 100,000 actual nonempty cells. Counts come from encountered cell XML and actual shared-string values, not the worksheet `<dimension>` claim. Hidden state is recorded rather than silently discarded.

The XML implementation still materializes each XML member with `ElementTree.fromstring()` before walking it. Entry bytes and text nodes are capped, but element-count/object amplification can exceed the input byte size. Worksheet cell limits are checked after the tree is built, so this is a material unresolved memory risk. The implementation also checks the 10-second budget between ZIP chunks and at phase boundaries; an in-progress XML parse is not preempted. Browser implementation must use streaming XML processing and an externally controlled Worker watchdog that can terminate the entire preflight promptly.

## 5. Real workbook regression

Original fixture bytes and SHA-256 values in the isolated workspace:

| Workbook | Compressed bytes | ZIP entries | Declared expanded bytes | SHA-256 | Preflight |
|---|---:|---:|---:|---|---|
| `CL FY 2026 - QA-06 (Manufactur Awal).xlsx` | 74,114 | 32 | 390,581 | `c8d805df9f345749d3489a5e171c4f3fc38b764fc9b26c94d0e430bd2571a413` | Reject: external-link package parts |
| `Check List FY 2026 - Manufactur Fact 1 + Shift 1.xlsx` | 203,740 | 76 | 1,196,393 | `9ddbc097784282cd24b593406f601a721eb57febed7a541665e696c45bcbad77` | Reject: external-link package parts |
| `Check List Audit Produk (Laporan) - Factory 1.xlsx` | 84,730 | 56 | 427,271 | `0146506f7d6acf7de9cc6531b29e8842612bd95ddd802c723ef747169a7c59b8` | Reject: external-link package parts |

The source has **8, 11, and 8 `xl/externalLinks` parts**, respectively, each associated with external relationship targets. The files contain legacy file/UNC external references. These are actual workbook links and are reachable package relationships; the gate correctly refuses them. The originals were not rewritten or “cleaned.” This conflicts directly with “reject external links” and “all original fixtures pass.” A product-owner/source-workbook remediation decision is required; this report does not weaken the external-link rejection rule.

To exercise the rest of OOXML/SheetJS processing independently of this blocker, isolated sanitized controls were generated by removing only external-link parts, their content-type declarations, and workbook references. Every worksheet, shared-string, and style member was byte-identical to its original counterpart. These are **test controls**, not substitutes claimed as original fixture passes.

| Sanitized control | Preflight totals | SheetJS comparison |
|---|---|---|
| System | 847 cells, 336 nonempty rows, 65 merges; sheet `QA-05` | Same sheet order, `!ref B2:AH430`, 65 merge ranges |
| Manufacturing shared | 566 cells, 372 nonempty rows, 582 merges across `LA`, `ST`, `SMT`, `INJ` | Same sheet order, worksheet references, and per-sheet merge counts |
| Product | 248 cells, 119 nonempty rows, 558 merges across `PO`, `EVA`, `LA` | Same sheet order, worksheet references, and per-sheet merge counts |

The Python standard-library XML inventories and SheetJS output were compared across the copied originals/reference inventories: 1,393 populated string values matched at exact cell addresses; all 1,205 merge ranges matched; 1,661 nonempty XML value-cell addresses were represented; sheet order and source row/column bounds matched; no original formulas or error cells were present. The preflight itself never rewrites or normalizes workbook parts. Synthetic hidden-sheet metadata was correctly reported as `veryHidden`.

## 6. Hostile-input regression matrix

All rejected matrix entries were gated before SheetJS; integration output recorded `sheetjsInvoked: false` for every rejection. The matrix includes 36 rejected inputs and five valid controls (three sanitized fixture copies, one Product control, and one hidden-sheet metadata control). Including the three original fixture runs, the integration harness processed 44 workbooks: 39 rejected and five passed; SheetJS invocation was false on every rejection.

| Input | Preflight result |
|---|---|
| Invalid signature; corrupt/truncated archive; missing OOXML member | Reject: missing/invalid EOCD or required member |
| Encrypted entry; unsupported compression method; multi-disk marker; ZIP64 sentinel | Reject: encrypted, unsupported method, multi-disk, or unsupported ZIP64 |
| Duplicate path; NUL path; absolute path; `..` traversal; backslash path | Reject before decompression |
| Duplicate local/central metadata; actual overlapping local-entry regions | Reject: mismatch / overlap |
| More than 2,000 entries; 31 MiB declared aggregate; 11 MiB declared entry; >100:1 declared ratio | Reject from metadata before inflation |
| Lying single-entry size | Archive 164,729 B; entry declared 7 MiB but actually expands to 10.25 MiB; actual ratio <100:1. Rejected at `LIMIT_ENTRY_ACTUAL` during streaming. |
| Lying aggregate size | Archive 423,536 B; four entries each declared 7 MiB and actually inflate to 8 MiB; declared total <30 MiB, actual aggregate >30 MiB, each actual ratio <100:1. Rejected at `LIMIT_EXPANDED` during streaming. |
| CRC mismatch | Rejected after actual decompression at CRC verification |
| Worksheet dimension beyond 100,000 rows / 256 columns; invalid cell reference; out-of-order cells | Rejected before SheetJS (out-of-order fixture: `OOXML_CELL_ORDER_OR_DUPLICATE`) |
| Formula cell; error cell; external relationship; macro/VBA content | Rejected before SheetJS; formulas are not evaluated |
| Duplicate relationship IDs; DTD/entity attempt; >1 MiB XML text node | Rejected during OOXML validation |
| Overlapping/malformed/out-of-bounds merge; 21 worksheets | Rejected before SheetJS |
| 20,001 nonempty rows; 100,020 nonempty cells | Rejected from encountered worksheet cells, not declared dimension |

The P2.2.1 `entries_over_2000.xlsx` artifact itself contained 1,986 entries, so it did not exceed the stated cap. A corrected >2,000-entry fixture was generated in this phase and rejected. P2.2.1 external-link-based hostile cases were also rerun; where the source Product base already included external links, they were reconstructed from a sanitized control so the specific formula/dimension/reference check was exercised rather than masked by the real external-link policy.

## 7. Limits, performance, and memory

| Measure | Observation |
|---|---|
| Compressed upload | 5 MiB checked from file metadata before reading into memory. |
| Entry count / expanded bytes / entry bytes / ratio | 2,000 / 30 MiB / 10 MiB / 100:1 declared and actual enforcement paths exercised. |
| Sheets / rows / cells / addresses | 20 / 20,000 / 100,000 / row 100,000 / column 256 exercised; worksheets count actual nonempty content. |
| ZIP streaming | DEFLATE output limited to 64 KiB per call and written to temporary files; no all-entry in-memory extraction. |
| Timeout | Monotonic checks during chunk processing and between parsing phases; no hard timeout test. Python XML parsing cannot be interrupted by this implementation. |
| Sanitized control preflight internal time | System ~52 ms; Product ~44 ms; Manufacturing ~261 ms. |
| Sanitized total process wall time | ~126 ms / 125 ms / 347 ms respectively, including Python process startup. |
| Expansion abort total wall time | ~203 ms single-entry limit; ~187 ms aggregate limit, including process startup. |
| Peak memory | Python child processes observed a maximum RSS of 27,904 KiB across these small fixtures and synthetic expansion tests. This is not a browser heap or memory-bound guarantee. |

Real source files remain below proposed compressed/expanded limits but are rejected for external links. High-expansion tests prove that actual decompressed bytes are counted and abort before a completed parse, even when declared sizes fit under the limits. Browser Worker memory pressure and hard deadline termination remain unmeasured.

## 8. SheetJS integration boundary

The temporary integration harness invokes preflight first. Only on `{ok:true}` does it pass the same original file bytes to `xlsx@0.20.3` with `WTF:true`, `cellFormula:true`, and `sheetStubs:true`. For sanitized controls, SheetJS and preflight agreed on worksheet order/references, source bounds, and all per-sheet merge counts. For all rejected malformed/hostile inputs, the parser invocation flag remained false. The three actual original workbooks were rejected by preflight and were not passed to SheetJS in this integration harness.

## 9. Unresolved security issues and decision

- Real checked-in workbooks conflict with the mandatory no-external-links policy; original-fixture acceptance is therefore blocked.
- XML parsing still builds an in-memory ElementTree before applying worksheet row/cell counts. A malicious dense XML document can amplify memory before those counters run. Replace with bounded streaming XML event processing and token/attribute budgets before browser use.
- The 10-second limit is not a hard limit in the PoC. Browser implementation requires a parent-controlled Worker timer that terminates the entire Worker and reports a stable timeout result; test it in a real browser.
- This run is Python/Node only. Vite Worker startup, File/ArrayBuffer transfer, main-thread responsiveness, CSP behavior, Worker termination, and browser peak memory were not tested.
- ZIP64, encrypted ZIP, unsupported compression, and non-UTF8 edge cases are deliberately rejected or incompletely interoperable; maintain a reviewed format-support matrix and fuzz the parser before production.
- ZIP/XML handling has only deterministic regression fixtures, not independent fuzzing, property-based testing, differential testing over malformed archives, or an external security review.

**Final decision: `PREFLIGHT PARTIAL — ADDITIONAL SECURITY WORK REQUIRED`.** The bounded ZIP-streaming concept is feasible, and this prototype demonstrates actual-size/CRC enforcement. The current preflight implementation is not approved for browser implementation or production. Resolve the fixture external-link policy, replace tree-building XML parsing with streaming, then run hostile fuzzing and browser Worker memory/timeout tests before P2.3 proceeds.

## 10. Scope and verification

Files changed in the repository: this report and `PROJECT_STATUS.md` only. All PoC code, packages, copied fixture bytes, controls, and test outputs are under `/tmp/bank-checklist-p222-poc`. No application code, permanent dependency, schema, migration, database, audit snapshot, or hosted environment was changed. No Staging/Production access occurred.
