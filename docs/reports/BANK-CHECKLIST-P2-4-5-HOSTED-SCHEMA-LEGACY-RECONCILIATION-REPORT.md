# P2.4.5 — Hosted Schema & Legacy Data Reconciliation

**Review type:** Read-only repository, hosted metadata, and security-contract review  
**Repository:** `Rizki-Kidut/Sistem_Internal_Audit`  
**Branch / HEAD:** `feature/bank-checklist-excel-import` / `c02724f9754c18b3c6344d95dbdf3897bc494a7e`  
**Review date:** 2026-12-17  
**Environment inspected:** Supabase project named `CertiTrack-Staging`, status `ACTIVE_HEALTHY`; no Production project was selected or inspected.  
**Safety:** No DDL/DML, migrations, config changes, data row reads, or file changes except creation of this report. The SQL calls used SELECT only for PostgreSQL catalog metadata and one execution-role check. No service-role credential was used.

## 1. Executive Summary

The available Supabase connection identifies a project explicitly named **CertiTrack-Staging**. The hosted migration list and schema metadata were reachable. A `SELECT current_user` check showed that the SQL tool executes as `postgres`, with `rolbypassrls=true`. In keeping with the restriction against using an elevated role to bypass RLS for audit data, no checklist, Finding, or report row aggregates were run. Therefore all live legacy record counts, orphan checks, text comparisons, and source classifications remain **NOT VERIFIED**. The table browser’s `rows: 0` field was not treated as a database count because its semantics were not established and it is not an authorized RLS-scoped reconciliation query.

Hosted metadata confirms that the Staging schema is behind the checked-in root migration set. Important differences include:

- `checklist_bank_items.proses_id` is absent, although the current repository migration and service expect it.
- `checklist_items.urutan_tampil` is absent, although the current System service orders and copies by it.
- All five Manufacturing local snapshot columns are absent. `create_manufacturing_checklist_from_row(uuid)` still inserts from the mutable bank without snapshots; the completion blocker and `finding_source_context` still join the mutable Manufacturing bank.
- All four Product bank hierarchy tables and the `checklist_produk_categories` local snapshot table are absent. Product template/snapshot columns are also missing, and `create_product_checklist_from_template(uuid,uuid)` is absent.
- Three December 2026 P1B migrations are absent from hosted migration history. The repository’s `20261211090000_bank_checklist_foundation.sql` is the migration that adds Manufacturing snapshot support and Product bank/hierarchy support.

Hosted metadata also confirms that all 10 existing family/runtime tables inspected have RLS enabled, `anon` has no table privileges, and `authenticated` has SELECT/INSERT/UPDATE/DELETE SQL privileges subject to RLS policies and triggers. Policies are Admin-all for structural tables and generally assigned-audit SELECT plus Auditor execution UPDATE. The actual policies/triggers prevent direct team structural editing; policy presence alone does not satisfy the approved future Team Editing model. `service_role` has broad table privileges and `rolbypassrls=true`; it was not used.

**Final result:** hosted evidence supports the additive integration concept, but the target Staging database is not aligned with the current application/migration source. This phase cannot reconcile data or certify audit execution/report compatibility. Master Bank integration is **BLOCKED** pending migration drift resolution and an authorized RLS-scoped or otherwise explicitly approved read-only data reconciliation path.

## 2. Repository and Environment Baseline

### Repository facts

| Item | Verified value |
|---|---|
| Repository root | `/workspaces/Sistem_Internal_Audit` |
| Active branch | `feature/bank-checklist-excel-import` |
| HEAD | `c02724f9754c18b3c6344d95dbdf3897bc494a7e` |
| Previous P2.4.4 report baseline | Same HEAD, `c02724f9754c18b3c6344d95dbdf3897bc494a7e` |
| Earlier GitHub main SHA cited by P2.4.1 | `e0e53967d65f8b663aec114a22f3f6d53d98852b` |
| Working tree at start | Pre-existing untracked P2.4.1, P2.4.2, P2.4.3, P2.4.4 reports and `supabase/.temp/`; no tracked modifications reported |

The local current branch/HEAD matches the P2.4.1/P2.4.4 feature-branch baseline. The GitHub `main` SHA from the earlier report was not re-fetched; this task did not perform any fetch, checkout, reset, merge, rebase, commit, or branch switch. The pre-existing untracked files were preserved.

### Documents read

`AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, the P2.4.4 report, P0 Bank Checklist Import Architecture Review, P1B implementation report, P2.3 Practical Import Plan, and P2.4.1, P2.4.2, P2.4.3 reports. The reports’ claims were checked against current migration inventory, hosted ledger and metadata where possible. P0’s report notes that older P0 filename variants are absent; the available report is `BANK-CHECKLIST-IMPORT-P0-REPORT.md`.

### Local migration inventory

The root `supabase/migrations/` contains 68 `.sql` files at this HEAD, matching the inventory reported in P2.4.1. No local PostgreSQL database history was queried, so the “Local history” column below is `UNKNOWN` for all entries. The repository migration files are **not** treated as proof of application to a database.

## 3. Database Connectivity and Environment Identification

| Evidence | Result | Verification |
|---|---|---|
| Supabase connected-project listing | `CertiTrack-Staging`, status `ACTIVE_HEALTHY`; a separate `CertiTrack-Upgrade-Test` project was `INACTIVE` and not queried | VERIFIED FACT — control-plane metadata |
| Selected project | Project name identifies environment as Staging; not inferred from a secret/config value | VERIFIED FACT |
| SQL execution identity | `current_user=postgres`, `session_user=postgres`; role has `rolbypassrls=true` | VERIFIED FACT — SELECT of current role/database |
| Data queries | Not run because SQL tool executes with RLS-bypassing `postgres`; no lower-privilege read-only connection was available through the inspected tools | NOT TESTED by design |
| Production | Not inspected | NOT VERIFIED |
| Local database | No local DB history/schema connection was queried | NOT VERIFIED |
| Credentials | No environment file or credential contents were read or printed | VERIFIED FACT |

The project list and schema/migration metadata endpoints were used only for read-only project metadata. SQL calls after the role check were restricted to PostgreSQL catalog, `information_schema`, role, policy, grant, trigger, constraint, index, and function metadata. No business table rows were selected.

## 4. Migration Ledger Reconciliation

**Methods:** `rg --files supabase/migrations` counted local files and extracted migration filename/version/name; Supabase `list_migrations` returned Staging’s hosted version/name ledger. Comparison was performed by exact version and normalized migration name. No migration command was run.

| Migration set | Repository | Local history | Hosted Staging history | Status |
|---|---:|---|---|---|
| Exact version entries | 68 files total; 14 repository files have exact version IDs in hosted ledger | UNKNOWN — no local DB ledger inspected | 14 exact version matches | `VERIFIED_APPLIED` for those exact IDs |
| Same name, different version | 51 repository files | UNKNOWN | Hosted has a same-name entry under a different version ID | `DIVERGED` — name similarity does not prove identical SQL or ledger provenance |
| P1B-only December files | 3 repository files | UNKNOWN | No corresponding hosted name/version entry | `VERIFIED_NOT_APPLIED` in the reported hosted migration history |
| Hosted-only migration name | Not present by name in repository | UNKNOWN | `20260918111158 fix_batch9b_form014_final_trigger_dispatch_v2` | `DIVERGED` |
| Whole migration history | 68 local files vs 66 hosted entries | UNKNOWN | Different IDs, 3 missing local entries and 1 unmatched hosted entry | `DIVERGED` |

Exact version matches (14): `20260825155950`, `20260825160109`, `20260825170649`, `20260825181042`, `20260825182444`, `20260826033534`, `20260826064707`, `20260826134353`, `20260826140536`, `20260827031020`, `20260827090527`, `20260828004515`, `20260828005908`, and `20260828055425`.

The following repository migrations have no matching hosted entry:

| Repository migration | Local history | Hosted history | Status |
|---|---|---|---|
| `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` | UNKNOWN | No matching entry | `VERIFIED_NOT_APPLIED` |
| `20261211090000_bank_checklist_foundation.sql` | UNKNOWN | No matching entry | `VERIFIED_NOT_APPLIED` |
| `20261215100000_fix_team_responsibilities_trigger_record_access.sql` | UNKNOWN | No matching entry | `VERIFIED_NOT_APPLIED` |

The 51 same-name/different-version rows are not called applied by repository ID. Hosted version IDs for many historical rows were renumbered relative to the repository filename. One duplicate normalized repository name (`fix_batch9b_form014_final_trigger_dispatch`) maps to one hosted name/version but two local files; name alone cannot prove which body the hosted migration represents. This is ledger drift requiring separate migration provenance reconciliation. No assumption is made that a migration absent from the ledger could not have been partly or manually applied out of band; schema metadata is assessed separately.

## 5. System Schema and Data Findings

**Environment:** CertiTrack-Staging. **Method:** Supabase verbose table metadata and SELECT catalog inspection of columns, constraints, indexes, RLS and triggers; no business rows read.

| Object / finding | Hosted result | Status / integration impact |
|---|---|---|
| `checklists` | Present; UUID PK; `row_id` FK to `audit_instruction_rows` with `ON DELETE CASCADE`; nullable legacy header fields `pic_proses`, `item_monitoring_jelas`, `kondisi_pencapaian_target`; no uniqueness on `row_id`; RLS enabled | VERIFIED FACT — multiple System headers per instruction row are structurally possible; counts NOT VERIFIED |
| `checklist_items` | Present; local UUID PK; `checklist_id` FK cascade; nullable `bank_item_id` FK to mutable bank with `ON DELETE SET NULL`; `finding_id` FK to `findings` with `ON DELETE RESTRICT`; no `urutan_tampil` column in hosted schema; RLS enabled | VERIFIED FACT — direct schema mismatch with current client service ordering/copy code; high runtime risk |
| `checklist_bank_items` | Present; `kelompok_ipo` CHECK only allows five process categories; no General category; no `proses_id`; navigation index is `(proses, sub_proses, kelompok_ipo)`; RLS enabled | VERIFIED FACT — cannot implement shared General/process-stream linkage on current hosted bank schema |
| `audit_instruction_rows.proses_id` | Nullable UUID FK to `proses(id)` with `ON DELETE SET NULL`; `proses` exists | VERIFIED FACT — row-level process ID exists; its association to exactly one of 21 approved streams and legacy counts NOT VERIFIED |
| System General candidates and duplicate/ambiguous rows | No General bank category is allowed by current CHECK; cannot read row content | NOT VERIFIED for records; no official General source can be inferred from this schema |
| Header field vs General-like bank comparison | Header fields exist; process group bank has no General allowed by constraint | NOT VERIFIED as content comparison; fields require historical business review |
| Checklists without items, duplicate headers, orphan items, bank links, process distribution | No business table query executed | NOT VERIFIED; counts and percentages unavailable |

System local UUID/Finding compatibility is structurally promising: item IDs remain their own PKs and Finding FK deletion is restricted. `findings.source_item_id` has no FK to a typed local checklist table (it is polymorphic), so referential integrity depends on the Finding source type and source rows. Actual orphan references remain NOT VERIFIED.

## 6. Manufacturing Schema and Data Findings

**Environment:** CertiTrack-Staging. **Method:** verbose hosted metadata plus catalog constraints, indexes, policies, triggers and function bodies; no business rows read.

| Object / finding | Hosted result | Status / integration impact |
|---|---|---|
| `checklist_manufaktur_shift` | Present; UUID PK; `row_id` FK to instruction row with `ON DELETE CASCADE`; JSON array checks for `jenis_checklist` and `auditor`; status Draft/Selesai; no unique row constraint; RLS enabled | VERIFIED FACT — header and Plant/Shift hierarchy retained; duplicate header counts NOT VERIFIED |
| `checklist_manufaktur_items` | Present; local UUID PK; header FK cascade; nullable bank FK `ON DELETE SET NULL`; Finding FK `ON DELETE RESTRICT`; unique `(checklist_id, bank_item_id)`; RLS enabled | VERIFIED FACT — local IDs and Finding protection exist |
| Snapshot columns | None of `bagian_snapshot`, `target_audience_snapshot`, `nomor_snapshot`, `klausul_snapshot`, `item_pemeriksaan_snapshot` exists in hosted Staging | VERIFIED FACT — P1B snapshot migration absent; local snapshot nullability/completeness cannot be counted because fields do not exist |
| `checklist_manufaktur_bank_items` | Present; unique `(bagian, nomor)`; shared mutable bank with status; RLS enabled | VERIFIED FACT — stream revision absent |
| Clone RPC `create_manufacturing_checklist_from_row(uuid)` | Present; SECURITY INVOKER, owner `postgres`, fixed `search_path=pg_catalog, public`; execute for `authenticated` and `service_role`, not `anon`; takes advisory transaction lock and inserts local rows from `checklist_manufaktur_bank_items WHERE status='Aktif'`; no published-revision dependency | VERIFIED FACT — atomic under the SQL function transaction, but still copies mutable bank; query output showed no snapshot columns or snapshot insert |
| Trigger paths | Identity execution insert/update guards, Finding sync/delete protection, completion source lock, Draft/status protections, row/team validation, and updated-at triggers present; no snapshot capture trigger present | VERIFIED FACT — runtime protections exist, but desired local snapshot semantics are absent in this Staging schema |
| Finding/completion source context | `audit_execution_blockers(uuid)` joins mutable Manufacturing bank for item labels; `finding_source_context(text,uuid)` joins `checklist_manufaktur_bank_items` to obtain Klausul. Both depend on current mutable Master content | VERIFIED FACT — historical Finding/completion descriptions can vary when bank text changes; high compatibility risk |
| Active bank count, plant/shift distribution, checklist-without-items, duplicate bank numbers, snapshots vs current bank | No business rows read | NOT VERIFIED; counts and MATCH/DIFFERENT/NULL_SNAPSHOT/MISSING_SOURCE/UNKNOWN classifications unavailable |

The revision-aware migration must not be applied based solely on this report. First establish which Staging content is already persisted and resolve ledger version drift. The current hosted clone/consumer behavior is a demonstrated mismatch with the snapshot expectations in the repository’s December migration.

## 7. Product Schema and Data Findings

**Environment:** CertiTrack-Staging. **Method:** verbose table metadata and PostgreSQL catalogs; no business data read.

| Object / finding | Hosted result | Status / integration impact |
|---|---|---|
| `checklist_produk` | Present; UUID PK; instruction row FK cascade; Draft/Selesai CHECK; no template ID/name/version columns; no unique row constraint; RLS enabled | VERIFIED FACT — current repository template provenance is absent from hosted header |
| `checklist_produk_fase` | Present; FK to Product header cascade; no bank phase ID or snapshot columns | VERIFIED FACT — local phase content exists, but current revision/source lineage does not |
| `checklist_produk_items` | Present; FK to phase cascade; Finding FK `ON DELETE RESTRICT`; execution/result/category checks; no bank item/category/category-snapshot IDs | VERIFIED FACT — local IDs and Finding protection exist, current repo’s bank lineage fields do not |
| `checklist_produk_categories` | Absent | VERIFIED FACT — expected local category snapshot table is missing |
| `checklist_produk_bank_templates`, `_phases`, `_categories`, `_items` | All absent | VERIFIED FACT — Product Master hierarchy is not deployed to this Staging schema |
| `create_product_checklist_from_template(uuid,uuid)` | No function with this signature/name found in hosted `public` catalog | VERIFIED FACT — current repository UI/service RPC cannot work against this schema as written |
| Empty Product checklist path | Repository source inserts a header when no template chosen; hosted header table supports this at column level, and team-required trigger is present. No runtime call was made. | Source path verified; hosted runtime behavior NOT TESTED |
| Process/template mapping, active/inactive templates, versions, hierarchy completeness/orphans/duplicate mapping | Product bank tables absent; no data reads | NOT VERIFIED; no PO/EVA/LA/Assembling mapping can be established |

The checked-in `20261211090000_bank_checklist_foundation.sql` creates the Product bank hierarchy, local category snapshot structure, lineage columns, and template clone function. Its absence in hosted migration history and schema is a direct deployment drift finding, not evidence that the target architecture itself is invalid.

## 8. Finding and Reporting Integrity

**Verified hosted schema facts:**

- `findings.source_item_id` exists, is UUID and NOT NULL. `source_type` is constrained to System, Product, or Manufacturing/Shift.
- `findings` has uniqueness on `(source_type, source_item_id)`, and Finding IDs are UUID primary keys.
- Each of the three local item tables has nullable `finding_id` with an FK to `findings(id) ON DELETE RESTRICT`.
- Finding deletion is also guarded by per-family `guard_source_finding_delete` triggers on local item tables.
- `findings.source_item_id` has no FK to a checklist item table because it is polymorphic. Its referential integrity is not enforced by a relational FK.
- `finding_source_context(text,uuid)` is SECURITY DEFINER, owned by `postgres`, fixed search path, and executable by `service_role` but not `anon` or `authenticated` in inspected ACL. It currently joins mutable Manufacturing bank content. Do not call it for this review.
- Report-family tables retain Finding FKs with restrictive integrity; read-model content is downstream of Finding/local source references.

| Reconciliation item | Result |
|---|---|
| Finding source rows with no local match | NOT VERIFIED — would require a business-data query |
| Local items pointing to missing Finding | FK definition is present; actual orphan status NOT VERIFIED |
| Finding UUIDs, item UUIDs and report references | Schema guarantees UUID PK/FK shape; existing values and counts NOT VERIFIED |
| Source context vs snapshot consistency | System local text is present, but Mfg snapshots are absent and Product snapshot/category tables are absent on Staging; row-by-row comparison NOT VERIFIED |

**Impact:** keep every existing local primary key and `findings.source_item_id` unchanged. Do not delete/recreate checklist rows. The typed revision IDs must remain provenance references, never replace the local item IDs.

## 9. RLS, Grants, Triggers and RPC Audit

### Table access matrix

`SQL privileges` below are `has_table_privilege` results on Staging metadata. RLS remains an additional row filter. The role privilege bit for `service_role` is reported from catalogs; no request was made as that role. `postgres` is the SQL inspection identity and bypasses RLS, so it was not used to read business rows.

| Table | anon SELECT/INSERT/UPDATE/DELETE | authenticated SELECT/INSERT/UPDATE/DELETE privileges | RLS | Policy summary |
|---|---|---|---|---|
| `checklists` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; auditor scoped SELECT |
| `checklist_items` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; assigned auditor SELECT and UPDATE execution path; trigger prevents structural edits |
| `checklist_bank_items` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL only |
| `checklist_manufaktur_shift` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; audit team scoped SELECT |
| `checklist_manufaktur_items` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; assigned auditor SELECT/UPDATE when checklist status permits; trigger limits fields |
| `checklist_manufaktur_bank_items` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; auditor SELECT scoped by role/related audit rows |
| `checklist_produk` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; audit team scoped SELECT |
| `checklist_produk_fase` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; audit team scoped SELECT |
| `checklist_produk_categories` | Object absent | N/A | N/A | N/A |
| `checklist_produk_items` | No / No / No / No | Yes / Yes / Yes / Yes | On | Admin ALL; assigned auditor SELECT/UPDATE execution path; trigger limits fields |
| Product bank hierarchy tables | Objects absent | N/A | N/A | N/A |
| `findings` | No / No / No / No | Yes / No / Yes / No | On | Admin and assigned auditor SELECT/UPDATE; insert via controlled workflow/function paths |

Role determination is through the live policy helper functions such as `is_admin_identity()`, `current_identity_type()`, `current_auditor_is_lead_auditor()`, and `auditor_can_access_instruction_row()`. Anonymous access is denied at SQL privilege level for inspected tables. Unassigned authenticated users have no positive checklist policy path apart from any Admin helper identity; exact user-level policy outcomes were NOT tested with impersonated credentials. Service-role project behavior was not exercised.

### Trigger inventory and effect

Hosted catalog inspection found updated-at triggers; identity execution insert/update guards; System, Product, and Manufacturing Finding sync and Finding-linked delete guards; completed-audit source locks; Product/Manufacturing Draft/status guards; team-required and row-validation triggers. No structural edit event trigger/table or deactivation reason enforcement exists in the inspected schema. No Manufacturing snapshot trigger exists because the snapshot columns/migration are absent.

### Function/RPC audit

| Function | Hosted definition | Auth/execute/locking | Dependency/result |
|---|---|---|---|
| `create_manufacturing_checklist_from_row(uuid)` | Present, SECURITY INVOKER, owner postgres, `search_path=pg_catalog,public` | Authenticated and service_role EXECUTE, anon denied; uses `pg_advisory_xact_lock` and returns existing header if found | Copies active mutable Mfg bank rows; no revision pin or text snapshots |
| `create_product_checklist_from_template(uuid,uuid)` | Absent | No signature/ACL/body to inspect | Product template clone path unavailable on hosted schema |
| `audit_execution_blockers(uuid)` | Present, SECURITY INVOKER, owner postgres, fixed search path | Authenticated/service_role EXECUTE; anon denied | Checks all current local rows; Mfg label reads mutable bank; no deactivation or General dual-pin contract |
| `complete_audit_execution(uuid)` | Present, SECURITY INVOKER, owner postgres, fixed search path | Authenticated/service_role EXECUTE; anon denied; locks instruction row `FOR UPDATE`, calls blocker | Transactional completion gate exists, but it is the current old contract |
| `reopen_audit_execution(uuid)` | Present, SECURITY INVOKER, owner postgres, fixed search path | Authenticated/service_role EXECUTE; anon denied; locks instruction row `FOR UPDATE` | No reason argument; no explicit Admin test in function body; no reopen event in observed contract |
| `finding_source_context(text,uuid)` | Present, SECURITY DEFINER, owner postgres, fixed search path | service_role EXECUTE; anon/authenticated denied | Reads local source but joins mutable Mfg bank; do not invoke as part of audit |

No RPC was executed. SQL source definitions and grants were inspected only through `pg_proc`/catalog SELECTs.

## 10. Legacy Source Classification

Required classifications:

- `VERIFIED_LEGACY_SOURCE`: requires direct exact historical source evidence.
- `INFERRED_SOURCE`: current bank ID/text/process/template/snapshot match only; does not prove historical revision.
- `UNKNOWN_SOURCE`: no sufficient or unambiguous evidence.

| Family | VERIFIED_LEGACY_SOURCE | INFERRED_SOURCE | UNKNOWN_SOURCE | Status |
|---|---:|---:|---:|---|
| System | Not countable | Not countable | Not countable | NOT VERIFIED — no item rows queried; General source cannot be determined from schema |
| Manufacturing | Not countable | Not countable | Not countable | NOT VERIFIED — snapshot fields absent on Staging and no item rows queried |
| Product | Not countable | Not countable | Not countable | NOT VERIFIED — bank hierarchy absent and no item rows queried |

For this review, **zero records were classified**. This is not a claim that there are zero checklist records. The full record totals and percentages are unavailable because reading them through the only SQL tool would run as a role with `BYPASSRLS`. No revision IDs, historical revisions, backfills, or row updates were created.

Before an approved future data inspection, counts should be run with a genuinely RLS-scoped read-only identity or another explicitly authorized safe mechanism. Candidate matches must be labeled `INFERRED_SOURCE`; exact historical revision provenance is unavailable unless separately evidenced.

## 11. Master Bank Readiness

### System

- Target 21 independent process streams and one shared General stream with exactly three questions: **NOT VERIFIED / unsupported by current hosted bank schema**.
- Staging bank has no `proses_id` and the `kelompok_ipo` check excludes General. Current app and checked-in foundation expect `proses_id`; this mismatch blocks stream setup.
- No revision tables or System dual revision pins exist in inspected schema.
- General duplicate counts and the approved three-question content cannot be established without row reconciliation.

### Manufacturing

- A single shared mutable bank is present and the existing RPC uses it for both Manufacturing/Shift families.
- Snapshot independence is **not ready**: snapshot fields/backfill migration and snapshot trigger are missing from Staging; clone and Finding/completion contexts still read mutable bank rows.
- Mapping across Injection/LA/SMT/Surface Treatment is not encoded as a published revision stream and cannot be validated without a mapping/data decision.

### Product

- Approved three streams and no Product SMT mapping: **NOT VERIFIED**.
- Hosted Product bank hierarchy tables and category snapshot table are absent, so no template mapping, version, status, hierarchy completeness or stream cardinality can be inspected.
- No Product revision pin or clone RPC exists on Staging.

## 12. Deployment Drift

| Source comparison | Verified result | Severity |
|---|---|---|
| Repository vs hosted migration ledger | 68 repo files / 66 hosted entries; 14 exact versions, 51 name matches with different version IDs, 3 repo-only P1B entries, 1 hosted-only name | HIGH — migration provenance not one-to-one |
| Repository vs hosted System schema | Missing `proses_id` from System bank and `urutan_tampil` from local System items; General disallowed by CHECK | CRITICAL — current app expectations cannot be assumed available in hosted target |
| Repository vs hosted Manufacturing schema | Five snapshot columns and snapshot migration/backfill are absent | CRITICAL — current local snapshot and legacy-independent context assumptions fail |
| Repository vs hosted Product schema | All Product bank hierarchy and category snapshot tables absent; lineage columns and clone RPC absent | CRITICAL — current template path is unavailable against Staging |
| Hosted function drift | Blocker and Finding context reference mutable Mfg bank; Product clone missing | HIGH — Master changes can affect old Mfg descriptions and Product runtime cannot use current clone path |
| Hosted policy/grant posture | RLS enabled; anon SQL privileges absent; authenticated table DML privileges broad but policies/guards narrow; service_role bypasses RLS | MEDIUM/HIGH — safe only if all app paths remain scoped and server RPCs stay guarded; no service-role use in this review |
| Out-of-band database changes | Cannot fully determine from ledger/schema snapshot; unexpected/older schema objects observed relative to root migrations | HIGH — reconcile before any new migration; this report cannot tell whether changes were manual, unapplied, or from reordered history |
| Data/backfill completeness | No business rows read | NOT VERIFIED — cannot establish actual counts or whether a backfill partially occurred |
| Production drift | No Production project inspected | NOT VERIFIED |

The staged project’s current schema is substantially behind the December P1B source. The version/name ledger irregularities are also independent drift, so implementation sequencing cannot use filename order alone.

## 13. Risk Register

| Risk | Severity | Evidence | Effect |
|---|---|---|---|
| Applying revision FKs/clones before resolving ledger drift | CRITICAL | 51 version mismatches, 3 absent P1B migrations, schema missing expected objects | Migration may fail or create duplicate/contradictory structures |
| App/source expects System columns absent on Staging | CRITICAL | `proses_id` absent on bank; `urutan_tampil` absent on local items | Checklist reads/writes/order can fail or return malformed data |
| Manufacturing historical local copy not independent | CRITICAL | No snapshot fields; clone/blocker/Finding context joins mutable bank | Master edits can change historical audit/Finding interpretation |
| Product template workflow absent from Staging | CRITICAL | Bank/hierarchy tables and clone RPC absent | Product template selection/clone unavailable on this schema |
| Finding polymorphic source cannot be FK-verified | HIGH | `source_item_id` has no typed FK; only local item `finding_id` FKs are restrictive | Orphaned Finding source references cannot be excluded without data reconciliation |
| Audit row counts/legacy source unknown | HIGH | No data aggregates permitted with available postgres/BYPASSRLS SQL execution role | Cannot estimate backfill scope, General duplicates, or safe source mapping |
| Existing structural editing policy differs from approved model | HIGH | Admin ALL; Auditor execution UPDATE only; structural guards | Lead/Assigned Auditor equal editing, deactivation reasons, and event logging need a new contract |
| Reopen role/reason/history mismatch | HIGH | `reopen_audit_execution(uuid)` takes only row UUID and lacks Admin/reason validation | Unauthorized or unaudited reopen risk persists under current function contract |
| Report/source context mutability | HIGH | Mfg `finding_source_context` reads mutable bank; reports use Finding/local checklist relationships | Existing Finding/report labels may drift with Master changes |
| Product mapping inferred from historical data | HIGH | Master tables absent and no mapping inspected | Incorrect stream assignment could clone wrong checklist family |
| Elevated SQL inspection identity | INFORMATIONAL | `postgres` is BYPASSRLS; data reads deliberately stopped | Hosted data deliverables remain incomplete; no policy bypass occurred for business rows |

## 14. Integration Readiness Matrix

| Area | Status | Evidence-based conclusion |
|---|---|---|
| System schema readiness | **BLOCKED** | Hosted System bank and item columns do not match root source; General stream unsupported |
| Manufacturing schema readiness | **BLOCKED** | Snapshot fields absent; mutable bank remains in clone/context paths |
| Product schema readiness | **BLOCKED** | Product bank hierarchy, local category snapshots and clone RPC absent |
| Finding compatibility | **READY_WITH_CONDITIONS** | UUID PK/FK and restrictive local Finding links exist; actual source-ID integrity/counts unverified |
| RLS and authorization readiness | **READY_WITH_CONDITIONS** | RLS enabled and anon table grants absent; team structural edit requirements unmet; service_role bypasses RLS and was not used |
| Legacy source reconciliation | **BLOCKED** | No approved RLS-scoped query connection; zero records classified |
| Migration history consistency | **BLOCKED** | Version/name drift and missing/unmatched entries |
| Master Bank revision readiness | **BLOCKED** | No revision tables/pins in hosted schema; Mfg still mutable source |
| Audit execution compatibility | **BLOCKED** | Current blocker uses old mutable Mfg bank, current repo schema mismatch and no active/deactivated contract |
| Reporting compatibility | **NOT_VERIFIED** | Metadata confirms local Finding links, but no report/data reads; source context has mutable Mfg join |

No area is marked READY based solely on repository SQL or metadata presence.

## 15. Recommended Implementation Sequence

1. Keep current Staging/Production data untouched. Do not run any P1B or revision migration from this report.
2. Reconcile migration identity first: compare each hosted version entry to actual SQL provenance/repository blob and resolve the duplicate `fix_batch9b_form014_final_trigger_dispatch` mapping plus hosted-only v2 entry.
3. Obtain an approved, genuinely read-only, RLS-scoped connection for the target Staging environment. Repeat counts, orphan checks and source classification without elevated BYPASSRLS access. Use aggregates and technical IDs only.
4. Reconcile the three absent P1B migrations against the actual Staging schema and migration workflow; determine whether to apply normally, add corrective migration(s), or record an approved equivalent out-of-band implementation. Do not mark merely same-name migrations as content-equivalent.
5. Resolve legacy System General candidates/header semantics, Product process/template stream mapping, Manufacturing snapshot comparisons, and local-ID/Finding/report integrity.
6. Finalize schema contract only after the actual Staging schema/data map is signed off; preserve existing local audit tables and IDs.
7. Implement revision schema and family-specific atomic clone paths additively, with staged validation on isolated/non-production environment first. Remove mutable Mfg sync/context dependencies only after local snapshot and report regressions pass.
8. Implement scoped structural edit/history and Admin reopen contracts in a separately authorized change, then verify current application and reports against Staging.
9. Inspect Production separately before any deployment; Staging cannot stand in for Production.

The sequence is conditional on the observed staging schema. It does not prescribe or execute a migration order against the mismatched ledger.

## 16. Unverified Items and Limitations

- No checklist, instruction, process, bank, Finding, report, or Storage business rows were read.
- No aggregate counts or data percentages are available for any checklist family.
- No General candidate duplicates/ambiguity, process distribution, header-field comparison, Manufacturing snapshot matching, Product template mapping, hierarchy completeness, Finding orphan, or report-reference check was run.
- `VERIFIED_LEGACY_SOURCE`, `INFERRED_SOURCE`, and `UNKNOWN_SOURCE` record counts are all uncountable; zero records were classified.
- No role impersonation or actual API request was made, so row-level outcomes for Admin/Lead/Assigned/Unassigned identities were not behavior-tested.
- No RPC or trigger was executed; function definitions and trigger metadata were inspected only.
- No function or migration was modified or executed.
- Local Supabase migration history was not inspected; local history remains `UNKNOWN`.
- Production and local database state remain `NOT_VERIFIED`.
- The repository’s pre-existing untracked reports and `supabase/.temp/` remain unchanged.

## 17. Final Conclusion

The target Staging database was identified and its catalog metadata and hosted migration ledger were inspected. This is a **partial hosted reconciliation**, not a complete legacy data reconciliation. The database connection available to the task runs with `postgres`/`BYPASSRLS`, so business-row inspection was intentionally stopped to honor the no-service-role/RLS-bypass rule.

The actual Staging schema is not aligned with the current repository baseline: it lacks System fields, all Manufacturing snapshots, and the Product Master hierarchy/revision foundation. The ledger has material version/name divergence. Finding UUID/FK protections exist structurally, but polymorphic Finding source integrity and existing record counts remain unknown. There is no basis to claim all legacy records are verified, inferred, or unknown by count.

**Master Bank integration is not ready for final contract or migration.** Remaining blockers are migration provenance reconciliation, an authorized RLS-scoped read-only data reconciliation, legacy source classification, and Product Owner mapping decisions. No implementation is authorized or performed here.

### Requested final summary

1. **Database access:** Yes, Staging metadata/catalog access; no business data access.
2. **Environment inspected:** `CertiTrack-Staging` only; Production not inspected.
3. **Migration ledger:** Does not match repository versions one-to-one; 14 exact, 51 same-name/different-version, 3 repository-only, 1 hosted-only.
4. **Critical System/Mfg/Product findings:** System expected columns absent; Manufacturing snapshots absent with mutable-bank clone/read joins; Product bank/hierarchy and clone RPC absent.
5. **Legacy counts:** No records classified; VERIFIED/INFERRED/UNKNOWN counts are NOT VERIFIED and cannot be enumerated.
6. **Finding/local UUID safety:** Existing local UUID PKs and restrictive Finding FKs are structurally present; `source_item_id` is polymorphic with no FK, so actual data integrity is unverified. Preserve IDs.
7. **Deployment drift:** Yes, schema and ledger drift are verified on Staging.
8. **Final contract readiness:** No.
9. **Blockers:** safe RLS-scoped read-only data connection, migration provenance reconciliation, legacy row reconciliation, PO stream mapping, and separate Production inspection before deployment.
10. **Report:** `docs/reports/BANK-CHECKLIST-P2-4-5-HOSTED-SCHEMA-LEGACY-RECONCILIATION-REPORT.md`.

**Files created:** this report only. **Files modified:** none.
