# P2.2 — Excel Import Dependency & Schema Design

**Date:** 15 Dec 2026  
**Branch:** `feature/bank-checklist-foundation`  
**Decision:** `P2.2 DESIGN READY WITH PRODUCT-OWNER DECISIONS PENDING`

This is a design and read-only investigation. No parser, UI, RPC, dependency, migration, schema, or database data was changed. No Staging or Production system was accessed.

## 1. Repository baseline

The active branch is `feature/bank-checklist-foundation`. The active implementation and migrations are root `src/` and `supabase/migrations/`; the nested `project/` snapshot was not used as current source. P1B implementation and P1B.1 / P1B.1.1 / P1B.1.2 validation reports were reviewed. P1B.1.2 supersedes the earlier incomplete validation report: its Product and RLS runtime tests passed, while its evidence remains local disposable PostgreSQL only.

Current bank write behavior is Admin-only under identity-aware policies. Manufacturing has `source_file`, `source_worksheets`, and `source_reference` JSON on its shared reusable bank. Product has `source_file`, `source_sheet`, and `source_reference` JSON on template and JSON source references on phase/category/item. These are provenance fragments, not a common batch receipt or stable normalized source-link model. System `checklist_bank_items` has no import provenance. Existing audit rows snapshot imported wording and must remain independent from future bank changes.

P2.1 records the fixture facts: System workbook document number and tab name differ; Manufacturing LA/ST/SMT/INJ content represents one shared bank; Product sheets PO/EVA/LA require explicit process selection; and Product includes literal `()` and `@`. Checked-in workbook sizes are 72,114 B, 82,730 B, and 203,740 B. They are small fixtures, not sufficient evidence to set limits solely by scaling their size.

## 2. Parser dependency evaluation

Checked against package/repository documentation and advisory sources on 15 Dec 2026. A clean advisory result does not establish safety against resource-exhaustion inputs. Browser parsing still requires a Worker boundary, input limits, and parser-specific regression fixtures.

| Candidate | Version/source, license, maintenance | Browser / Worker | Fidelity and strictness | Security and resource assessment | Decision |
|---|---|---|---|---|---|
| SheetJS CE (`xlsx`) | npm is effectively stuck at 0.18.5; upstream directs framework/bundler installs to a versioned SheetJS CDN tarball. Apache-2.0. Upstream CDN is actively published, but it is a nonstandard package source and requires a supply-chain/provenance and lockfile policy. | Browser and bundler support documented; Worker can be hosted by the app. | Merged range metadata and low-level cells are available. Rich raw cell/type/formula handling is strong. Parser often accepts/guesses formats; app must enforce OOXML signature and workbook constraints itself. | npm 0.18.5 is affected by known prototype-pollution and ReDoS advisories; upstream says fixes are available via CDN (e.g. 0.20.3), while common npm advisory pipelines cannot resolve patched versions. In-memory parsing means ZIP expansion limits must be external/preflighted. | Do not select yet: patched artifact is outside npm and needs artifact provenance, advisory scan, CSP/bundler, and reproducibility review. [Upstream install](https://docs.sheetjs.com/docs/getting-started/installation/frameworks/), [advisory summary](https://advisories.gitlab.com/pkg/npm/xlsx/), [official CDN](https://cdn.sheetjs.com/). |
| ExcelJS | npm 4.4.0, MIT, public GitHub source. Repository is not archived but has low recent release activity (npm last publish listed as roughly two years ago). | Browser build exists; it can be loaded inside an app-created Worker, but browser packaging should be verified with Vite. | Rich typed cell and merge APIs. It loads workbook objects and may normalize cell values; capture formula/type/value explicitly. It is not a strict schema validator; validate OOXML independently. | Current 2026 advisory records report multiple ExcelJS 4.4.0 issues including prototype pollution and malformed dimension/anchor resource exhaustion, with no fixed version listed during this review. | Reject 4.4.0 for untrusted browser uploads; revisit only after a maintained fixed release and malicious fixture validation. [npm package](https://www.npmjs.com/package/exceljs), [CVE-2026-128336](https://github.com/advisories/GHSA-pwgq-2cgg-6ph9), [CVE-2026-128344](https://github.com/advisories/GHSA-5cr4-rg98-rm82). |
| `read-excel-file` | npm 9.3.28 observed as current on 14 Dec 2026; MIT; source on GitHub with recent releases and changes. Small, focused reader. | Browser entry supports File/Blob/ArrayBuffer; browser API uses Web Workers in current major release. Worker/CSP and Vite compatibility still need an app-level smoke check. | Good typed row reading, but its row-oriented abstraction does not provide the required complete raw-cell records, source addresses, formula metadata, and merged-range map for this import contract. It trims strings by default (an option disables trimming), and formula results may be empty/ignored rather than represented as a strict parser error. | No direct vulnerabilities were listed for 9.3.28 by the advisory index reviewed. It does not provide the required comprehensive ZIP expansion/resource policy. ZIP and XML preflight would still be needed. | Best npm candidate for a narrow row reader, but not sufficient as the sole workbook reader for provenance and raw fidelity. [npm](https://www.npmjs.com/package/read-excel-file), [version advisory listing](https://security.snyk.io/package/npm/read-excel-file/versions), [source](https://github.com/catamphetamine/read-excel-file). |
| `@xlsx/xlsx-populate` | npm fork 0.2.2, MIT-derived package listing, recent publication; source is forked from xlsx-populate. Smaller ecosystem and provenance/maintenance history need closer vetting. | Claims browser and Node support; Worker build not independently verified. | Cell-oriented API and merged-cell capabilities; exact raw XML state/formula/error semantics and strict malformed-input behavior not established from reviewed docs. | No sufficient independent advisories/resource-limit evidence was found. A recently republished fork is not enough to establish a hardened untrusted-file parser. | Do not select on current evidence. [npm](https://www.npmjs.com/package/%40xlsx/xlsx-populate). |

**Dependency decision: defer exact selection.** No reviewed candidate simultaneously demonstrates (a) vetted current security posture for untrusted files, (b) browser Worker-compatible packaging through this repository’s build chain, (c) exact raw cell/type/formula/coordinate/merge fidelity required by P2.1, and (d) enforceable ZIP/XML limits with strict rejection behavior. `read-excel-file` 9.3.28 is the first candidate for a focused P2.3 compatibility spike; SheetJS 0.20.3 CDN is the second candidate if artifact integrity and governance are approved. Neither is approved for installation by this design. Before P2.3 implementation, the owner/maintainer must approve a candidate after a no-persistence compatibility and hostile-input PoC, or approve a narrow OOXML preflight/reader combination with documented maintenance responsibility.

## 3. Additive schema contract (design only)

Use a batch receipt plus normalized source links, while retaining existing source fields for compatibility. Do not copy workbook bytes into the database. Hash the exact compressed upload bytes in the browser and recompute/compare that digest on the server from the submitted payload or a separately approved private upload path.

### `checklist_bank_import_batches`

Proposed fields:

| Field | Contract |
|---|---|
| `id uuid primary key` | Server-generated batch ID. |
| `source_sha256 bytea` | Exactly 32 bytes; hash of original workbook bytes. |
| `format text` | Check-constrained `SYSTEM`, `MANUFACTURING_SHARED`, `PRODUCT`. |
| `original_filename text` | Display/audit metadata only; never trusted for file type. |
| `source_document_number text null` | Workbook document number, not inferred from filename or tab. |
| `admin_user_id uuid` | Authenticated `auth.uid()` mapped to the application's Admin identity; FK follows the existing identity model. |
| `process_mappings jsonb` | Canonical reviewed map of source sheet/source label to Master Process UUID, or System workbook mapping; validate shape and live rows. |
| `payload_schema_version integer` | Versioned, positive integer. |
| `status text` | `COMPLETED` or `COMPLETED_NOOP` for durable receipts. The single-transaction contract does not persist partial/failed batch rows. |
| `created_at timestamptz` | Server `now()` at successful commit. |
| `completed_at timestamptz` | Server `now()` in same successful transaction. |
| `result_summary jsonb` | Validated counts, inserted/no-op/conflict-free result, warnings acknowledged, and source-link counts; no unbounded client prose. |
| `idempotency_key bytea` | SHA-256 over canonical source hash + format + mappings + schema version + accepted normalized payload digest; unique. |

Do not persist an `IN_PROGRESS` batch separately: it creates a partially visible batch and weakens all-or-nothing semantics. Failed or abandoned browser attempts produce no committed batch. If operational requirements later demand a durable failed-attempt history, add a separate bounded `checklist_bank_import_attempts` ledger with no imported payload, explicit retention, and no false claim that it is a completed batch.

### `checklist_bank_import_source_links`

One row per source origin per imported bank entity, enabling a canonical Manufacturing row to cite all four contributing sheets. Fields: `id`, `batch_id`, `source_sha256`, `format`, `source_filename`, `source_worksheet`, `source_row`, `source_cells text[]`, `source_document_number`, `original_source_label`, `entity_kind`, entity FK(s), `created_at`. Require exactly one valid entity target (System item, Manufacturing bank item, Product template, phase, category, or item), with target-specific FKs and a check constraint. Index `batch_id`, each target FK, and `(source_worksheet, source_row)` as appropriate. Restrict delete; batch and source references are retained. A JSON cell map may preserve cell state/type/raw source value; keep the named source cell coordinates in `source_cells` for queryability.

The source link is the normalized canonical provenance. Add a nullable typed `import_batch_id` to System bank items to make batch ownership directly queryable and FK constrained. For Manufacturing, populate existing `source_file`, `source_worksheets`, and `source_reference` compatibly and add a nullable typed `import_batch_id` if future policy needs direct filtering. For Product, continue populating each existing `source_file`/`source_sheet`/`source_reference` where present and add direct batch FK(s) only where useful; never overload existing JSON with a second conflicting schema. The normalized link table covers multi-sheet origins and common source document/hash fields. No provenance is added to audit execution snapshots by the importer.

Hash and filename repetition are allowed across separately mapped imports; idempotency uniqueness applies to the canonical request key. Source links are append-only; edits to bank content do not rewrite the historical import receipt.

## 4. RPC and transaction contract

Expose one public entry point, e.g. `import_checklist_bank(p_request jsonb) returns jsonb`, with three private format handlers inside the same transaction. Format-specific parsers validate their hierarchy separately, while shared code performs identity, schema, mapping, duplicate, receipt, provenance, and error-envelope checks. A single public RPC avoids inconsistent authorization and receipt behavior; separate internal handlers avoid a permissive union parser. The import transport must make the original compressed bytes available to a trusted hashing boundary: either provide bytes to the RPC (after confirming request-size support) or use a separate private staging upload that the trusted import service can read and hash. A client-supplied SHA-256 alone is not server-verified. This transport choice is an explicit P2.3/P2.6 technical gate; do not claim verified source hash until resolved.

The RPC must:

1. Require `auth.uid()` and resolve an active Admin identity through the existing identity helper; reject anon and non-Admin before any writes.
2. Validate exact supported payload version, format, required fields, size/count declarations, SHA-256 syntax, canonical mappings, source references, and allowed field sets. Reject unknown keys that could smuggle execution-only fields.
3. Revalidate Master Process IDs as active and appropriate for the format. Do not trust labels or client `isAdmin` flags. For Product require an explicit selected mapping for every source worksheet; for System require the confirmed mapping; shared Manufacturing remains process-independent.
4. Recompute semantic duplicate keys and content hashes server-side against submitted normalized rows and current bank records. Reject conflicting duplicates; never update an existing bank row. Exact already-present content can be reported as no-op only under the approved duplicate policy.
5. Acquire a transaction-scoped advisory lock on the canonical idempotency key, then return the prior receipt for an identical completed retry. Reject reuse of a key with a different payload digest.
6. Insert the batch receipt, all hierarchy rows, all provenance source links, and result summary inside one PostgreSQL transaction. Any exception rolls back all these writes. Existing audit checklists and snapshots are never update targets.
7. Return a structured result with outcome, batch ID, counts, mappings, source references, warnings, and idempotent-replay flag. Validation errors return/raise a stable error code plus source coordinates; do not expose SQL, internal policy details, or row data beyond Admin scope.

Use `SECURITY INVOKER`. The authenticated role receives only `EXECUTE`; table grants/RLS must allow only the intended rows and ensure every write is Admin-checked. If invoker grants cannot safely perform a multi-table import, redesign grants/policies before approval. Do not elevate via `SECURITY DEFINER` in this design. If later unavoidable, document exact privilege need, fixed `search_path`, fully qualified names, explicit owner, revoked PUBLIC/anon execute, and runtime-role tests as a separate approval gate.

### Example request

```json
{
  "payload_schema_version": 1,
  "format": "PRODUCT",
  "source": {
    "sha256": "<64 lowercase hex characters>",
    "filename": "Check List Audit Produk (Laporan) - Factory 1.xlsx",
    "document_number": null,
    "bytes_base64": "<original compressed workbook bytes, or approved private staged-object reference>"
  },
  "process_mappings": {"PO": "<master-process-uuid>", "EVA": "<master-process-uuid>", "LA": "<master-process-uuid>"},
  "accepted_warning_codes": ["LITERAL_SAMPLE_TOKEN"],
  "payload_digest": "<64 lowercase hex characters>",
  "records": [{"kind": "product_item", "worksheet": "EVA", "row": 40, "cells": ["B40", "S40"], "original_label": "@", "...": "format-specific approved fields"}]
}
```

### Example success / idempotent replay

```json
{
  "outcome": "IMPORTED",
  "batch_id": "<uuid>",
  "idempotent_replay": false,
  "counts": {"templates": 3, "phases": 6, "categories": 20, "items": 184, "source_links": 213, "no_op": 0},
  "process_mappings": {"PO": "<uuid>", "EVA": "<uuid>", "LA": "<uuid>"},
  "source_references": [{"worksheet": "EVA", "row": 40, "cells": ["B40", "S40"], "entity_id": "<uuid>"}],
  "warnings": ["LITERAL_SAMPLE_TOKEN"]
}
```

An exact retry returns the same `batch_id`, counts, and references with `outcome: "ALREADY_IMPORTED"` and `idempotent_replay: true`. A changed mapping or payload digest is a distinct request and must pass duplicate policy again.

## 5. RLS and authorization

| Data/action | Authorization contract |
|---|---|
| Create/import | Authenticated active Admin only. Browser role gating is UX only; RPC checks identity again. |
| Read batch receipt/history | Admin only by default. Do not expose source filename, mapping decisions, or import history to non-Admin auditors/Team members. A separate product decision is required before broadening history visibility. |
| Read provenance | Admin only; link visibility is limited to the associated batch and its imported bank entity. Existing Team/Lead RLS for audit-owned Product snapshots remains unchanged and is not a path to reusable-bank import source metadata. |
| Mutate/delete receipts and links | No client mutation. Insert only through the Admin-validated RPC; append-only thereafter. |
| Anon | `REVOKE ALL` on receipt/link tables, no policies for anon, no RPC `EXECUTE`, and no PUBLIC execute. |
| Authenticated non-Admin | No direct insert/update/delete; no receipt/provenance select. RPC returns authorization denial before writes. |

This follows the P1B.1.2 validated principle: Admin authors reusable bank data; an auditor can access only authorized audit-row snapshots, not another Team's reusable bank data or private helper calls; anon cannot read banks or execute privileged RPCs. RLS must be tested with runtime identities, not inferred from function declarations.

Atomic failures leave no batch, hierarchy, or source-link rows. Surface the structured validation failure in the Admin UI. Abandoned browser previews expire in memory and are not database state. A successful receipt is immutable. This avoids misleading durable `FAILED` or `ABANDONED` rows whose state was outside the all-or-nothing import transaction.

## 6. Idempotency, duplicates, and overwrite policy

Use a unique server-computed idempotency key based on exact source SHA-256, format, canonical mappings, payload schema version, and canonical normalized payload digest. Lock by key before checking/inserting; database uniqueness is the final concurrency guard. Identical retries replay the stored receipt. Different content/mapping creates a different key and cannot silently inherit the old result.

Import is insert-only. Never update, deactivate, rename, or replace existing System/Manufacturing rows or Product templates automatically. Exact candidate duplicates are `NO_OP` or blocking conflicts according to the pending Product Owner policy. Different content at an existing identity key must block with both source and existing record references. No overwrite option is included in the RPC contract.

## 7. Resource and file security limits

Fixture sizes are below 0.2 MiB. Recommend these initial hard limits for the first release, subject to a bounded hostile-input/performance PoC:

| Limit | Recommended maximum | Enforcement |
|---|---:|---|
| Compressed upload | 5 MiB | Reject from `File.size` before `arrayBuffer()` or Worker transfer; repeat in RPC metadata and any server upload path. |
| Expanded ZIP entries total | 30 MiB | ZIP central-directory preflight before XML parse; count actual inflated bytes during extraction, abort immediately over cap. |
| One expanded entry | 10 MiB | Check declared uncompressed length and enforce streaming/inflater byte count. |
| ZIP entries | 2,000 | Central directory preflight; reject duplicate normalized paths, traversal paths, encrypted entries, unsupported compression, and inconsistent sizes/CRC. |
| Worksheets | 20 | Count workbook relationships and sheets before worksheet XML parsing; includes hidden sheets. |
| Nonempty rows | 20,000 total | Count parsed source rows across sheets; reject above threshold. |
| Nonempty cells | 100,000 total | Count populated cells before object materialization; stop at threshold. |
| Sheet bounds | 100,000 rows × 256 columns declared/observed per sheet | Check `<dimension>` and actual cell references; reject absurd references before allocating a grid. |
| Parse wall time | 10 seconds | Worker watchdog terminates parsing; show clear retry/correction error. |

The prior 10 MiB compressed / 50 MiB expanded proposal is too generous relative to current fixture sizes and browser-memory amplification, especially if whole workbook buffers, XML strings, and object graphs coexist. Start at 5/30 MiB and raise only from measured approved real workbook fixtures. Before decoding: check extension and ZIP signature, reject macros/embedded OLE/external links, inspect central directory and declared expansion ratios (reject >100:1 unless explicitly justified), entry names/counts/encryption, and worksheet count/dimensions. During decoding: use a Worker, bounded incremental decompression where feasible, enforce actual inflated byte/cell/row/time counters, reject formulas in bank-content cells, and terminate on any threshold. Do not assume worker isolation alone prevents memory exhaustion. Server-side RPC must independently validate payload byte/count/field limits; it cannot trust browser preflight.

## 8. `metode_verifikasi_default` service/schema mismatch

### Verified source behavior

- The historical original table definition used `metode_verifikasi_default text NOT NULL DEFAULT 'Observasi'`.
- The later root migration `20260822110000_refine_batch6b_checklist_execution_separation.sql` explicitly drops both `NOT NULL` and the default. Thus the current version-controlled intended root schema is nullable with no default. The P2.1 statement that the current schema is still NOT NULL/default is stale/incomplete.
- `ChecklistBankPage.handleSave()` constructs its object without `metode_verifikasi_default`, for both create and edit, so the Admin form can send it as `undefined`.
- `saveChecklistBankItem()` then explicitly serializes `item.metode_verifikasi_default ?? null`; Supabase receives `NULL`, not omission. A database default is bypassed by explicit NULL. Against the current root migration history, NULL is accepted and the row saves with NULL. Against an older/unreconciled hosted schema that retains NOT NULL, insert/update fails with a not-null violation. This mismatch is configuration-dependent until the deployed schema ledger is reconciled.
- `mapRow` casts the returned nullable DB value to non-null `MetodeVerifikasi`, while `ChecklistBankItem` currently types the property as nullable. The cast does not repair runtime nullability.

### Conclusion and safest correction

This is a real service/schema-contract defect and type-cast defect, not necessarily a current-schema failed CRUD path. Preserve the intended nullable semantics from the later migration: make the service omit the property when `undefined`, but preserve explicit `null` when the caller intentionally clears it; align `mapRow` with the nullable type. Do not restore a default or `NOT NULL` constraint because active checklist execution retired this field. If a hosted schema still differs, reconcile migration history first; do not silently push a corrective schema change as part of import work.

Regression coverage required when corrected (not run in this design phase): create with omitted field persists NULL on current intended schema; create with explicit allowed value preserves it; update with omitted field leaves existing value unchanged; explicit NULL clears where allowed; legacy constrained schema either fails with a clear migration mismatch or is first reconciled; mapRow preserves `null`; Product/Manufacturing/System initialization and checklist completion remain unaffected. Service must distinguish `undefined` (omit) from `null` (clear), so a single `?? null` payload expression is not sufficient.

## 9. Product Owner decisions pending

| Decision | Pending confirmation |
|---|---|
| System workbook Master Process mapping | Confirm the selected Master Process UUID for the System workbook; parser must not infer it. |
| Product sheet mappings | Confirm Master Process mapping for PO, EVA, and LA individually. |
| Product template naming/version policy | Confirm whether descriptive source-derived names are acceptable and whether `versi` remains NULL unless the workbook explicitly carries a reusable revision. |
| Literal `()` and `@` | Confirm whether Admin may import these exact raw values after warning or must correct/skip them. Preserve raw text either way. |
| Duplicate conflict policy | Confirm exact duplicate no-op vs block behavior and identity keys; conflicting content must never overwrite existing bank rows. |

## 10. Implementation sequence and gates

1. Obtain the five Product Owner decisions above and approve whether history remains Admin-only.
2. Approve a dependency candidate after compatibility/security/resource PoC; exact package artifact, version, source URL, checksum, lockfile and advisory review are recorded.
3. P2.3 parser-only work: Worker, OOXML preflight, raw cell/source-coordinate contract, limits, and adversarial fixtures. No import writes.
4. P2.4 format adapters and golden fixture comparisons; verify all mappings are explicit.
5. P2.5 Admin preview, mapping, conflict review, and warning acknowledgment.
6. Approve the schema/RLS/RPC migration contract; then implement the single transactional invoker RPC and runtime-role SQL tests.
7. Test atomic rollback, idempotent concurrent retry, duplicate conflict, provenance round-trip, anon denial, non-Admin denial, and existing audit snapshot immutability in disposable local PostgreSQL. Only then request a separate hosted rollout approval.

## 11. Risks and unresolved issues

- Exact parser selection is deferred; P2.3 must not start with a dependency install until a compatibility PoC and artifact-source approval resolve the gaps above.
- Dependency advisory databases differ; repeat checks for the exact artifact and transitive dependency graph immediately before pinning.
- OOXML declared sizes/dimensions can be malicious. Enforcement needs preflight and actual decode counters, not just `File.size`.
- Provenance link target design adds several FK paths and needs migration review for target deletion/retention behavior before schema implementation.
- Product Owner mapping and conflict policy remain unresolved; no process mapping, template revision, or replacement semantics is invented here.
- RPC payload size may approach PostgREST request limits before database-specific limits; validate actual expected workbooks and, if necessary, choose a separate private staging transport in a later approved design.
- The deployed environment's `metode_verifikasi_default` constraints are unverified; root migration history and hosted schema must be reconciled before relying on CRUD behavior across environments.

## 12. Source review and scope record

Reviewed: `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, P2.1 report, P1B implementation report, P1B.1 validation report, P1B.1.1 Manufacturing blocker report, P1B.1.2 Product/RLS validation report, current root bank service/UI/types/migrations, identity/RLS policies, Product and Manufacturing provenance definitions, fixtures, and package manifest.

Changed files: this report and `PROJECT_STATUS.md` only. No application source, dependency, migration, schema, database row, hosted system, or nested snapshot changed. No tests/checks were run because this phase changed documentation only; existing workspace edits were preserved.
