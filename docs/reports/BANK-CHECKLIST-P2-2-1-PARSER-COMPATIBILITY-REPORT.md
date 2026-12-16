# P2.2.1 — Excel Parser Compatibility Proof of Concept

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Decision:** `COMPATIBILITY PARTIAL — ADDITIONAL WORK REQUIRED`

## 1. Scope and isolation

Reviewed `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, P2.1 architecture report, P2.2 dependency/schema design, and current repository state. Continued on `feature/bank-checklist-foundation`. The active source fixtures were read from root `tests/fixtures/checklist-import/`; no nested `project/` files were modified.

All package tarballs, temporary package installs, generated hostile workbooks, Python golden inventories, and Vite PoC files were under `/tmp/bank-checklist-p221-poc`. Nothing was installed into the application manifest or lockfile. No app source, database, migration, audit snapshot, or hosted environment was changed. Initial sandbox registry resolution failed (`EAI_AGAIN`); pinned artifact downloads and isolated install were then approved and completed in `/tmp` only.

## 2. Exact artifacts, source, integrity, and dependency graph

| Candidate | Exact artifact and source | SHA-256 | Package integrity / license | Result |
|---|---|---|---|---|
| `read-excel-file` | `read-excel-file-9.3.28.tgz`; npm registry artifact `https://registry.npmjs.org/read-excel-file/-/read-excel-file-9.3.28.tgz` (obtained with `npm pack read-excel-file@9.3.28`) | `452b5d48a48a32c1b923f12e3c9afd4c821a5d80b1acee4d5902158e004182e8` | npm lock integrity `sha512-SfOZxaHVrOJ/CO65PYMOjigTRH9a3KKquNP5TgPcHXXrNIRNKJiUOCjG/VUXZRh0BiOb4Xk6lz++mezhZ8mSxQ==`; MIT | Exact npm version, package manifest, and registry SRI recorded; reproducible from pinned registry tarball + lock. |
| SheetJS CE `xlsx` | `xlsx-0.20.3.tgz`; official CDN `https://cdn.sheetjs.com/xlsx-0.20.3/xlsx-0.20.3.tgz` | `8dc73fc3b00203e72d176e85b50938627c7b086e607c682e8d3c22c02bb99fe8` | npm lock integrity `sha512-oLDq3jw7AcLqKWH2AhCpVTZl8mf6X2YReP+Neh0SJUzV/BdZYjth94tG5toiMB1PPrYtxOCfaoUCkvtuH+3AJA==`; Apache-2.0 | Downloaded twice from the official versioned CDN; both SHA-256 values matched. No vendor signature/checksum endpoint was found, so trust is based on HTTPS official CDN plus repeatable byte identity and embedded package metadata, not a signed attestation. |

Primary dependency tree from the isolated lockfile:

```text
read-excel-file@9.3.28
├── fflate@0.8.4
├── saxen@12.1.0
├── unzipper-esm@0.13.3
│   ├── graceful-fs@4.2.12
│   └── node-int64@0.4.0
└── worker-f@0.1.26
```

SheetJS `xlsx@0.20.3` declares no runtime dependencies. Vite 5.4.2 was used only as PoC build tooling. npm audit reported parser packages and the above parser runtime dependencies with no npm advisories at scan time. The temporary Vite/esbuild tooling did have advisories (Vite high/moderate and esbuild moderate in the returned npm audit report); these are tooling findings, not parser dependency advisories, and the PoC build did not run a development server against untrusted users.

SheetJS documents 0.20.3 as its current CE release. Its official security page lists the earlier CE advisory CVE-2023-30533; the official 0.20.3 docs say the prototype-pollution fix was in 0.19.3. CVE-2024-22363 is fixed in 0.20.2, so 0.20.3 is beyond that affected range. Do not suppress scanner findings based only on vendor wording; validate the exact artifact and advisory database again before any future pin. References: [SheetJS release/CDN](https://cdn.sheetjs.com/), [SheetJS security advisories](https://cdn.sheetjs.com/advisories/), [installation notes](https://docs.sheetjs.com/docs/getting-started/installation/frameworks/), [CVE-2024-22363](https://cdn.sheetjs.com/advisories/CVE-2024-22363).

## 3. Real fixture results

Python standard-library `zipfile`/XML inspection created deterministic raw OOXML inventories in `/tmp`; candidate outputs were compared against those inventories. The three checked-in fixtures were parsed without modification:

| Fixture | Compressed bytes | OOXML entries / expanded bytes | Sheets in order | SheetJS populated cells | SheetJS merge ranges |
|---|---:|---:|---|---:|---:|
| `CL FY 2026 - QA-06 (Manufactur Awal).xlsx` | 74,114 | 32 / 390,581 | `QA-05` | 847 | 65 |
| `Check List FY 2026 - Manufactur Fact 1 + Shift 1.xlsx` | 203,740 | 76 / 1,196,393 | `LA`, `ST`, `SMT`, `INJ` | 566, 142, 142, 142 | 143, 148, 144, 147 |
| `Check List Audit Produk (Laporan) - Factory 1.xlsx` | 84,730 | 56 / 427,271 | `PO`, `EVA`, `LA` | 80, 85, 83 | 186 each |

All 8 fixture sheets were visible. All original populated string cell values matched direct OOXML strings at identical addresses for SheetJS: **1,393 strings, 0 mismatches**. All merge-range lists matched exactly (**1,205 merge ranges**). SheetJS exposed sheet order, `!ref`, populated-cell addresses, JS cell type, formula field, and merge ranges. Fixture formulas and error cells: none observed. Product raw values were retained exactly at `EVA!S38 = "()"`, `EVA!S40 = "@"`, `PO!S19` / `EVA!S19 = "1 pcs"`, `LA!S19` / `LA!S26 = "1 pce"`, and the fixture occurrences of `5 Label` and `5 Bucket`. No actual fixture contained `1 pcs / 1 pce`; an additional disposable modified Product workbook proved both libraries retained that exact string and leading/trailing spaces when `trim:false` was used.

SheetJS returns native booleans for OOXML boolean cells and numbers for numeric cells, so lexical `<v>` text such as `0` is normalized to `false` and `46192` to `46192`. String bank content was exact, but the JS value is not a byte-for-byte XML token inventory. A raw OOXML preflight/parser remains necessary for exact cell type/lexeme, formulas, blank cell state, workbook relationship integrity, and policy checks.

`read-excel-file` returned all sheet names/order and row matrices when using its whole-workbook API, preserved source strings with `trim:false`, including `()`, `@`, and mixed sample text. It did not expose absolute cell addresses, original cell data types, merge ranges, or formula flags through its row API. System starts at `B2`; its returned 430×31 matrix loses the absolute origin unless the caller separately reconstructs it from OOXML. It therefore fails the provenance interface without an additional OOXML layer.

## 4. Candidate comparison

| Capability | `read-excel-file` 9.3.28 | SheetJS CE 0.20.3 |
|---|---|---|
| Sheet names/order | Pass; whole workbook API | Pass |
| Raw strings / Unicode / multiline | Pass on fixtures with `trim:false`; synthetic `1 pcs / 1 pce` and whitespace preserved | Pass for every populated fixture string and synthetic mixed/whitespace strings |
| Cell data type / address | Not surfaced by row API | Pass for parsed cells (`t`, address); numeric/boolean XML lexical value is normalized |
| Blank vs empty string | Not reliably distinguishable via row matrix; no source-cell structure | `sheetStubs` exposes some stub cells, but distinctions need OOXML validation; not proven for every encoding |
| Merged ranges | Not surfaced | Pass on all fixture merge lists |
| Formula / error cells | Row API does not give reliable formula/error metadata; formula cached value can be surfaced or omitted, not a strict reject | Formula field and error cell types are available when options enable them; parser accepts formulas and requires caller rejection |
| Hidden sheets / bounds | Sheet list available, hidden metadata not surfaced by row API | Workbook metadata and `!ref` available; `!ref` is not a security boundary and can be absurd |
| Strict malformed-file behavior | Some invalid inputs rejected clearly; accepts several malformed/unsafe structures | `WTF:true` improves diagnostics but many malformed or policy-forbidden inputs are accepted |
| Browser/Worker package | Browser API uses Worker support internally; built successfully | Can be imported into an app-authored Worker; built successfully |
| ZIP expansion/resource limits | No proven hard expanded-byte, entry-count, row/cell, or time budget | No proven hard expanded-byte, entry-count, row/cell, or time budget |

## 5. Malformed and hostile workbook results

Disposable variants were generated from a real fixture. The 31 MiB-expanded and 11 MiB-single-entry archives were inspected by ZIP metadata/preflight only and deliberately not inflated by either candidate. “Accepted” means the parser returned a workbook/sheets without rejecting; it does not mean content was imported. These results show both packages need a strict gate before parser invocation.

| Variant | SheetJS | read-excel-file | Finding |
|---|---|---|---|
| Invalid ZIP signature / non-XLSX bytes | Accepted as a workbook-like input | Rejected: not an `.xlsx` file | SheetJS needs independent magic-byte and OOXML-package validation. |
| Corrupt/truncated ZIP | Rejected with compressed-size error | Rejected: could not unzip | Both reject this case; messages are technical rather than product diagnostics. |
| Missing `xl/workbook.xml` | Rejected with missing-file error | Rejected with `InvalidSpreadsheetError` | Both detect essential member absence. |
| Encrypted workbook member | Rejected as unsupported ZIP encryption | Accepted | Reject before either parser; inconsistent behavior is unsafe. |
| Duplicate ZIP paths | Accepted | Accepted | Both accept ambiguous archive paths; preflight must reject duplicates. |
| Path-traversal ZIP entry | Accepted | Accepted | Both ignore/expose no rejection; preflight must reject non-canonical paths. |
| More than 2,000 ZIP entries | Accepted | Accepted | Must be counted and rejected in preflight. |
| >30 MiB expanded / >10 MiB single ZIP entry | Not parsed (preflight-only) | Not parsed (preflight-only) | Declared sizes are sufficient for early rejection; actual inflated bytes still need streaming enforcement. |
| Oversized worksheet `<dimension>` | Accepted; exposes oversized `!ref` | Accepted | Must validate dimensions and actual cell coordinates before allocation. |
| Invalid/out-of-order cell reference | Accepted | Rejected as out-of-place cell | Different strictness; SheetJS needs XML-level reference validation. |
| Formula in a bank-content cell | Accepted; formula is exposed when enabled | Accepted; formula metadata is not available in row values | A policy layer must inspect XML formula elements and block before import. |
| External-link part | Accepted | Accepted | Must reject relationships/content before parsing. |
| Macro-enabled content / `vbaProject.bin` | Accepted | Accepted | Must reject macro content types/parts before parsing. |
| Malformed merged range | Accepted; merge metadata returned without bounds validation | Accepted | Validate merge syntax and bounds against worksheet limits. |
| Excessive real rows/cells | Not fully exercised in candidate parser | Not fully exercised in candidate parser | Proposed 20,000-row/100,000-cell counter remains unverified; dimensions alone cannot prove count. |

No hostile workbook was imported or written to a database. Formula content was not evaluated. These tests do not establish that every malformed OOXML structure is safely rejected.

## 6. Vite Worker packaging and runtime limits

A minimal Vite 5.4.2 Worker module imported both packages; `vite build` succeeded and emitted a dedicated `parser.worker-*.js` chunk of 424.39 kB (uncompressed; 137.80 kB gzip). This verifies that Vite can package the candidate imports into a Worker bundle. The Worker source accepted an ArrayBuffer, built normalized SheetJS cell records, and called `read-excel-file` from its browser entry.

The environment had no Chromium/Chrome or browser automation runtime. Therefore these points were **not verified**: actual Worker startup in a browser, File transfer, message round-trip, main-thread responsiveness, timeout termination, memory cap behavior, and `read-excel-file`'s nested Worker lifecycle under the application CSP. A successful bundle is not a runtime Worker pass. No parser was timed on the browser main thread.

## 7. Performance and memory observations

Node 24.22.2, same process, local filesystem, single run per parser/file. These are rough engineering signals, not browser benchmarks. `heapDelta` is the post-GC heap difference for the call; RSS includes runtime/JIT and prior allocations.

| Fixture | SheetJS parse ms / heap delta | read-excel-file parse ms / heap delta |
|---|---:|---:|
| System, 74 KB | 176.9 ms / 5.07 MiB | 98.5 ms / 8.79 MiB |
| Product, 85 KB | 270.3 ms / 12.63 MiB | 104.1 ms / 8.71 MiB |
| Manufacturing, 204 KB | 530.0 ms / 33.88 MiB | 230.5 ms / 28.63 MiB |

Post-parse process RSS rose from ~105 MiB to ~140 MiB (SheetJS path) and ~160 MiB (read-excel-file path) over the sequential runs. This is an order-of-magnitude amplification over compressed bytes even on small files and supports conservative size limits. The synthetic 31 MiB expansion archive was only 109,289 compressed bytes (about 301:1) with 32,933,127 declared expanded bytes. It exceeds proposed limits and is easily caught by central-directory declarations, but a safe implementation must also count actual decompressed bytes while streaming; declarations are attacker-controlled.

## 8. ZIP/XML preflight and resource enforcement design

Recommended pipeline before any full workbook object is built:

1. Reject `File.size > 5 MiB` before `arrayBuffer()`. Verify ZIP local-file signature; the extension is informational only.
2. Parse the EOCD and central directory with a bounded ZIP metadata reader. Reject malformed offsets, unsupported multi-disk/ZIP64 unless deliberately supported, encryption, duplicate canonical paths, traversal/absolute paths, unsupported compression, >2,000 entries, suspicious declared ratios (>100:1), per-entry declared size >10 MiB, or total declared expanded size >30 MiB.
3. Stream-decompress each accepted entry to a counting sink, verifying actual decompressed bytes, CRC, and actual per-entry/aggregate limits. Abort immediately at 10 MiB for one entry or 30 MiB total. Do not retain all inflated entries. This stage must itself use a maintained streaming ZIP implementation and validate local headers against central-directory entries; never call an API that eagerly returns all decompressed files before the counters run.
4. Parse only required OOXML members with a namespace-aware streaming XML parser and bounded text/token sizes. Validate required package relationships/content types; reject duplicate member names, macro content, external relationships, formula elements in bank-content cells, unsupported encrypted content, invalid cell refs, dimensions outside caps, malformed merges, and hidden/unexpected sheets according to format policy.
5. Count sheet count (max 20), actual nonempty rows (max 20,000), and actual nonempty cells (max 100,000) as worksheet XML is streamed, before constructing dense arrays or large object graphs. Enforce max 256 columns and 100,000 row address as proposed. Compare declared `<dimension>` with encountered cells but do not trust it as a substitute for counting.
6. Only then pass validated bytes/XML to the selected parser inside a dedicated Worker. Start a 10-second watchdog before decompression; terminate the Worker (and decompressor workers) when exceeded. Return only normalized cell records. The main thread enforces file size and wall timeout; the Worker enforces independent counters. Browsers do not provide a portable hard heap cap for a Worker, so safe bounds depend on avoiding full decompression copies and limiting allocations.

The PoC established that a separate preflight is architecturally required, but did not implement or validate that gate. `fflate` streaming APIs exist in the `read-excel-file` dependency tree; no safe actual-byte counting harness was completed. Therefore actual expanded-byte abort, CRC/path handling, row/cell limits, and 10-second termination remain open PoC items. Do not claim the proposed limits are verified by these library tests.

## 9. Recommendation and remaining gate

**Do not approve either candidate for P2.3 yet.** `read-excel-file` 9.3.28 is rejected as a sole reader because its row model loses the cell-level address/type/merge/formula provenance required by this product. SheetJS CE 0.20.3 is the stronger technical candidate: exact fixture strings and all merge ranges matched OOXML, with address/type/formula metadata available, and its package builds into the Vite Worker chunk. However, it accepts multiple hostile/policy-forbidden inputs, has no demonstrated resource caps, and browser Worker runtime/timeout behavior was not run. Its CDN artifact also lacks a signed checksum/attestation.

Next compatibility gate: implement only a disposable, independently tested streaming OOXML/ZIP preflight in `/tmp`; prove each malformed fixture is rejected before SheetJS, prove actual expanded byte and row/cell caps abort at threshold, then run a browser Worker smoke test under the app's Vite/CSP setup with timeout termination and real fixtures. Recheck artifact provenance and advisories. P2.3 parser implementation and permanent dependency selection remain blocked until this gate passes and the exact dependency source/version is approved.

## 10. Commands and verification record

- `npm pack read-excel-file@9.3.28 --pack-destination /tmp/bank-checklist-p221-poc` — PASS; pinned package tarball produced and lockfile SRI captured.
- `curl -fL https://cdn.sheetjs.com/xlsx-0.20.3/xlsx-0.20.3.tgz` twice — PASS; identical SHA-256.
- Isolated `npm install` under `/tmp/bank-checklist-p221-poc/runtime` — PASS; parser artifacts and Vite only; app manifest/lockfile untouched.
- `npm ls --prefix /tmp/bank-checklist-p221-poc/runtime --all` — PASS; tree recorded above.
- `npm audit --prefix /tmp/bank-checklist-p221-poc/runtime --json` — parser packages had no npm advisories reported; temporary Vite/esbuild findings noted above.
- Python standard-library OOXML inventory + candidate comparison — PASS for sheet order, populated source strings, source addresses, and all fixture merged ranges; number/boolean lexical normalization is a known limitation.
- Hostile fixture probes — PARTIAL; matrix above. High-expansion archives were preflight-only and never decompressed.
- Minimal Vite Worker production bundle — PASS (Worker runtime not available).
- No application tests/build, database calls, migrations, or hosted systems were run/accessed.

### Scope record

Only `docs/reports/BANK-CHECKLIST-P2-2-1-PARSER-COMPATIBILITY-REPORT.md` and `PROJECT_STATUS.md` were changed in this phase. Existing uncommitted work was preserved. All generated PoC files remain in `/tmp/bank-checklist-p221-poc`.
