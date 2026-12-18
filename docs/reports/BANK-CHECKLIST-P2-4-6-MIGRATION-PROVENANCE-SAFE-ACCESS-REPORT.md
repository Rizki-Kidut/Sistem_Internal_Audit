# P2.4.6 — Migration Provenance & Safe Data Access Investigation

**Review date:** 2026-12-17  
**Repository:** `Rizki-Kidut/Sistem_Internal_Audit`  
**Environment examined:** Supabase `CertiTrack-Staging` (`wlsmqufirefmscjwaoka`)  
**Scope:** Strictly read-only. No migration, DDL/DML, application change, config change, business-row query, or RLS bypass for business data was performed.

## 1. Executive Summary

**VERIFIED FACT:** Current branch and HEAD match the P2.4.5 baseline. The repository has 68 migration files; Staging has 66 ledger entries. The ledger is accessible and, unlike the list-migrations endpoint, the underlying `supabase_migrations.schema_migrations` table contains `statements` arrays. This materially improves provenance investigation: stored migration SQL is available for comparison. It does not establish that the SQL body stored is the complete deployment history in the presence of out-of-band changes.

**VERIFIED FACT:** Fourteen local migration version IDs match hosted version IDs exactly; 51 local files have a same-name hosted entry at a different version; three P1B files have no hosted ledger entry; Staging has one unmatched hosted v2 entry. For the Form-014 duplicate, hosted ledger bodies identify the first hosted migration as the first local body and hosted v2 as behaviorally aligned with the second local body. The two local files differ materially; the later local body removes explicit unknown-table exceptions and removes function privilege revocation. This duplicate is therefore resolved as a *content lineage candidate*, but the authoritative effective state still requires inspection of current hosted function definitions/triggers (metadata-only) and deployment ordering evidence.

**VERIFIED FACT:** The SQL connector runs as `postgres` (P2.4.5 recorded `rolbypassrls=true`). It is not an acceptable identity for business-row reconciliation. No authenticated, minimum-privilege, select-only session was available or established. No business rows were queried. Consequently P2.4.7 is **BLOCKED** until a compliant RLS-scoped access path is independently provided and verified.

**STRONG EVIDENCE:** The P2.4.5 hosted schema fingerprint is inconsistent with the expected post-P1B schema: P1B System, Manufacturing and Product objects/columns are absent in Staging metadata. Missing ledger entries alone would not prove non-application; the independent schema evidence supports that the central P1B checklist foundation is not present in the inspected Staging schema. It does not rule out partial/out-of-band application of individual effects.

## 2. Repository and Environment Baseline

| Item | P2.4.5 baseline | Current observation | Status |
|---|---|---|---|
| Repository root | `/workspaces/Sistem_Internal_Audit` | Same | MATCH |
| Branch | `feature/bank-checklist-excel-import` | Same | MATCH |
| HEAD | `c02724f9754c18b3c6344d95dbdf3897bc494a7e` | Same | MATCH |
| Tracked working tree | No tracked changes; pre-existing untracked reports and `supabase/.temp/` | Same visible untracked set; preserved | MATCH |
| Root migration files | 68 | 68 | MATCH |
| Hosted project | CertiTrack-Staging | Same selected project and ref | MATCH |
| Hosted ledger | 66 entries | 66 entries by baseline endpoint; ledger table independently reachable | MATCH |
| Production | Not inspected | Not inspected | UNKNOWN |
| Local database migration history | Not inspected | Not inspected | UNKNOWN |

The comparison was read-only (`git status`, branch/HEAD queries, file listing, hashes, Supabase project metadata and SELECT-only catalog/ledger reads). Existing untracked user/review artifacts were not changed. `project/` remains a protected snapshot.

### Documents reviewed

`AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, P2.4.4, P2.4.5, P1B reports and the relevant P0, P2.3 and P2.4.1–P2.4.3 reports available in the repository. Migration source review covered all 68 root migration files. P1B test reports describe disposable local database verification; they do not evidence Staging application.

## 3. Migration Inventory

The full 68-file inventory is included in Appendix A with repository filename, version, normalized name, SHA-256, byte size, SQL operation tokens, and detected object names. Hashes are SHA-256 of exact checked-in file bytes. The SQL token/object scan is a static inventory aid, not a SQL parser and not a claim that every detected token is an executed statement. No migration was executed.

**Local history:** `UNKNOWN`. No local database migration ledger was inspected. A disposable local test/replay described in P1B reports is not the current local migration ledger.

## 4. Hosted Migration Ledger

**Environment:** CertiTrack-Staging. **Inspection:** Supabase `list_migrations` plus read-only `SELECT` from `supabase_migrations.schema_migrations`; catalog inspection confirmed columns `version`, `statements`, `name`, `created_by`, `idempotency_key`, `rollback`. The current SQL session identity was `postgres`; only migration metadata/system catalog was read, never business tables.

| Reconciliation | Count | Assessment |
|---|---:|---|
| Repository files | 68 | VERIFIED FACT |
| Hosted ledger entries | 66 | VERIFIED FACT |
| Exact version IDs | 14 | VERIFIED FACT; exact ID proves ledger entry at that ID, not current object state |
| Same normalized name / differing ID | 51 local files | DIVERGED at identifier level; see limitations on body mapping below |
| Repository-only P1B files | 3 | No corresponding P1B entry in hosted ledger |
| Hosted-only name | 1 | `20260918111158_fix_batch9b_form014_final_trigger_dispatch_v2` |

The 51 mismatch set was revalidated at the aggregate level against the P2.4.5 ledger comparison. A partial body comparison used direct filename normalization plus line-comment stripping and whitespace collapse. It found 60 hosted ledger rows with a direct normalized basename candidate: 55 bodies compare equal under that normalization; five do not. This pass did not normalize legacy filenames embedding a second timestamp or repeated `.sql` suffixes, and it did not produce a full one-to-one map of all 51 local mismatch files. The 55 matches are `STRONG EVIDENCE` of equivalent stored SQL text after formatting/comment normalization, not exact file-hash matches or proof of runtime state. The five mismatches are `NAME_MATCH_CONTENT_DIFFERENT` pending semantic analysis. Remaining rows and dependency/order implications remain `AMBIGUOUS_MAPPING`. This is explicitly incomplete; do not treat the 51 as resolved.

Fourteen exact hosted IDs (from P2.4.5 and current comparison): `20260825155950`, `20260825160109`, `20260825170649`, `20260825181042`, `20260825182444`, `20260826033534`, `20260826064707`, `20260826134353`, `20260826140536`, `20260827031020`, `20260827090527`, `20260828004515`, `20260828005908`, `20260828055425`.

The hosted ledger has SQL statements for the inspected rows, but no recorded SHA-256 of the original migration file. Exact file SHA comparison cannot be derived from the ledger schema alone. SQL body comparison is required to establish content mapping; schema state alone is not proof of migration provenance.

## 5. Migration Provenance Matching

### 5.1 Same-name version mismatches

**VERIFIED FACT:** 51 repository migration files map by normalized name to a hosted ledger entry with another version ID. **NOT VERIFIED:** exhaustive SQL-body comparison, semantic equivalence, and parent/dependency equivalence for each of the 51. The hosted ledger stores statement text, so the remaining work is a reproducible per-entry comparison against local files that accounts for statement splitting, comments, and formatting. Until then, status is `AMBIGUOUS_MAPPING`; version/name coincidence is insufficient.

### 5.2 Hosted-only and out-of-ledger application

The hosted-only v2 ledger entry is direct evidence that a migration was recorded at Staging under a body/name absent from the local file inventory. It does not by itself prove whether any local migration body was manually applied first, whether the v2 was applied after another version, or whether current schema has later out-of-band edits. A ledger entry is evidence of a recorded migration, not a full audit log of every manual change.

### 5.3 Classification summary

| Class | Count / evidence |
|---|---|
| Exact version entry | 14 local IDs have exact hosted IDs |
| Same-name/different-ID | 51 local files; body mapping not exhaustively verified |
| P1B repository-only | 3 files; none present in hosted ledger |
| Hosted-only | 1 Form-014 v2 entry |
| Body normalization comparison | 55 normalized body matches across 60 directly normalized hosted-name candidates; 5 body differences; filename alias normalization incomplete |
| Content lineage established in the special duplicate investigation | First hosted body aligns with local `174500`; hosted v2 aligns in dispatch behavior with local `175500`, subject to wording in §6 |

## 6. Duplicate Migration Investigation

Files:

| File | SHA-256 | Size |
|---|---|---:|
| `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | `9da882ffd6c176f181ff3fe01cae2f8e78740c29161482af415d184ee0916a65` | 2,408 bytes |
| `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | `01c2918d07685d24cc8083027113f096166e85f78d09a12735b2ab2ec1d1808f` | 2,026 bytes |

These are **not identical**. First uses `CASE TG_TABLE_NAME`, explicitly raises on unknown tables and returns OLD on DELETE; it also revokes execution on two functions from PUBLIC/anon/authenticated. Second uses `IF/ELSIF`, returns `COALESCE(NEW, OLD)`, has no unknown-table `ELSE` exception, and has no revoke statement. Whitespace-only differences exist but are not the important difference.

Hosted Staging ledger entries inspected:

| Hosted version/name | Body evidence |
|---|---|
| `20260918104838` / `fix_batch9b_form014_final_trigger_dispatch` | Stored body matches the first local migration’s dispatch structure, explicit unknown-table failures, DELETE return behavior, and privilege revocation. |
| `20260918111158` / `fix_batch9b_form014_final_trigger_dispatch_v2` | Stored body uses second-body dispatch structure and COALESCE return; unknown-table exception and function revocation are absent. |

**Conclusion:** the first local body is stored at hosted version `20260918104838`; the comparison is equal after formatting/comment normalization. Hosted v2 aligns with the second local file's dispatch behavior, but is a distinct hosted SQL body and is not identical to the first. The behavior differs in edge handling and privilege state. Hosted ledger order records the first entry before v2, supporting sequential application order. **Current effective behavior remains NOT VERIFIED** because this review did not capture current `pg_get_functiondef`, attached trigger inventory and effective ACLs for these Form-014 functions as a focused fingerprint. Do not choose one local file as canonical or rewrite history from name alone.

## 7. P1B Migration Investigation

Hashes are exact local file SHA-256 values. Hosted ledger has no matching P1B name/version. The P2.4.5 hosted schema catalog independently lacks core P1B effects. This supports non-presence of those effects in the observed schema, but does not exclude partial, manual, or differently named application.

| Migration | Expected objects/effects from SQL | Hosted evidence | Assessment |
|---|---|---|---|
| `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` (`7e0a5215…a30cf`) | Replaces `guard_identity_execution_mutation()` with a narrowly scoped migration-role exception for changes limited to new Manufacturing snapshot fields; revokes browser RPC execution. No table creation. | No ledger entry. P2.4.5 found all five snapshot columns absent and no snapshot capture trigger. Current definition comparison not rerun independently here. | `NOT_VERIFIABLE` for historical/out-of-band use; expected target effect not evidenced. |
| `20261211090000_bank_checklist_foundation.sql` (`67406004…be225`) | Adds System `proses_id`/ordering and constraints/policies; Manufacturing snapshot columns, capture trigger and copy/read context changes; Product bank template→phase→category→item tables, local category snapshots, Product source snapshot columns, clone RPC and RLS/grants; data-transforming snapshot backfills. | No ledger entry. P2.4.5 catalog showed missing System `proses_id`/`urutan_tampil`, missing 5 Mfg snapshots, absent Product bank hierarchy/category table and clone RPC. | `PARTIALLY_PRESENT` is **not supported** for the central objects; overall `SCHEMA_MISMATCH` against expected post-migration fingerprint, with out-of-band subset still possible. |
| `20261215100000_fix_team_responsibilities_trigger_record_access.sql` (`1372778c…477b5`) | Replaces `validate_team_responsibilities()` trigger function to branch safely by triggering table / record fields; no table DDL or backfill. | No ledger entry. No focused current function definition comparison in this review. | `NOT_VERIFIABLE`; absence from ledger cannot establish function was never replaced manually. |

The first P1B backfill-enablement migration is an authorization-sensitive exception but does not itself grant browser users the exception. The second migration contains data updates/backfills; applying it later requires reconciliation of current row state and exact function/trigger dependencies. These facts are not deployment authorization.

## 8. Hosted Schema Fingerprint

**Environment:** CertiTrack-Staging. **Evidence source:** P2.4.5 read-only `information_schema`, PostgreSQL catalog, verbose table metadata, and function/policy/grant inspections. No business rows were read. The schema fingerprint is a presence/absence and definition-level comparison for this checklist scope, not a byte-for-byte full-database dump.

| Family/object fingerprint | Hosted Staging finding | Expected P1B/source difference |
|---|---|---|
| System `checklist_bank_items` | Present; `proses_id` absent; `kelompok_ipo` excludes General | New process mapping absent; no stream/revision model |
| System `checklist_items` | Present; `urutan_tampil` absent | Expected stable order field absent |
| Manufacturing local items | Present; five snapshot columns absent | Snapshot/backfill/capture effects absent |
| Manufacturing clone/read paths | Existing clone and blocker/context functions consume mutable bank content | Expected snapshot-consuming behavior absent |
| Product local hierarchy | Header/phase/items exist; `checklist_produk_categories` absent | Category snapshot layer absent |
| Product bank hierarchy | Four bank tables absent; Product clone RPC absent | Product bank/template implementation absent |
| Finding IDs and local item FKs | P2.4.5 found local item PKs and restrictive `finding_id` FKs; polymorphic `findings.source_item_id` has no typed FK | Structural local-ID preservation possible; row-level integrity counts not inspected |
| RLS and policies | RLS enabled for inspected existing runtime tables; catalog metadata available | Does not imply desired Team Editing policy contract |

The complete function/policy/trigger/grant schema fingerprint across all objects requested by P2.4.6 was not re-collected in this task. P2.4.5 metadata remains the evidence basis for the summarized findings. Focused current-body/ACL checks for all relevant functions, including Form-014, are **NOT VERIFIED** in this phase.

## 9. Safe Data Access Options

| Access mechanism | RLS enforcement | Write capability | Credential risk | Assessment |
|---|---|---|---|---|
| Supabase project/migration metadata tools | Not business-row access | Metadata-only endpoints | No credential exposed in review | Acceptable for project identity, ledger and schema metadata only |
| SQL inspection connector | `current_user=postgres`; P2.4.5 verified `rolbypassrls=true` | Broad SQL power | Connector-managed; no secret displayed | Not acceptable for business data; used only for catalogs and migration ledger metadata |
| `service_role` / service-role API | Bypasses RLS by design | Broad | High | Prohibited and not used |
| Authenticated application client | RLS should apply to user JWT; existing policy scope | Existing authenticated DB grants include DML subject to RLS (per P2.4.5) | No authorized session/token exposed for this review | Not available as a verified read-only identity; do not obtain tokens from env |
| Anonymous API | RLS applies to anon role | Usually restricted by grants/policies | No identity available | Not suitable for all-audit reconciliation and could produce incomplete/empty results |
| Dedicated read-only non-bypass connection | Could enforce RLS and SELECT-only grants | Select-only if provisioned | Would require authorized provisioned identity | Desired minimum-privilege option, but no such connection exists in inspected tools; do not provision during this task |

**Assessment:** No safe, identifiable, minimum-privilege business-data access path is presently available. An Admin application identity could see broader rows under existing policies, but this session is unavailable and P2.4.5 indicates authenticated SQL grants include DML; it therefore does not meet the “read-only, least privilege” criterion without a separately reviewed access mechanism. No attempt was made to change role, test writes, or bypass RLS.

## 10. RLS and Privilege Assessment

| Item | Verified result | Meaning |
|---|---|---|
| SQL connector identity | `postgres` | Elevated inspection identity, unsuitable for business rows |
| `rolbypassrls` | `true` per P2.4.5 role inspection | Reading application rows through this path would violate the task’s security restriction |
| Authenticated table grants | P2.4.5 reports SELECT/INSERT/UPDATE/DELETE grants on inspected checklist/finding tables, policy-scoped | Authenticated session is not a select-only DB principal, even where RLS limits rows |
| Anon grants | P2.4.5 reports no SQL table privileges on inspected tables | Anonymous access cannot provide comprehensive reconciliation |
| Service role | Broad privileges and bypass; unused | Explicitly excluded |
| Business queries | None executed | No data counts/source classifications are claimed |

RLS-scoped access is not proven merely by an HTTP GET. It requires a verified non-bypass identity, effective grants, policy evaluation, and a scope complete enough for the intended aggregate. P2.4.7 must account for assigned-audit row filtering: assignment-scoped auditors cannot establish global counts. Any incomplete visible subset must be labelled as such.

## 11. P2.4.7 Query Feasibility

The queries below are a plan only. None was run. Use a separately authorized, verified non-bypass identity; prefer SELECT-only privileges. For organization-wide totals, verify whether the authorized identity has an approved all-row policy. If policies filter by assignment, report scoped counts only and do not extrapolate.

| Domain / measures | Tables read and planned aggregate | Minimum identity/scope | RLS feasibility |
|---|---|---|---|
| System headers/items | `checklists`, `checklist_items`, `audit_instruction_rows`: counts, zero-item headers, duplicate `row_id`, orphan headers/items | Authorized read-only identity permitted to see target audit scope | Potentially, but assigned-auditor visibility may omit audits; global totals unproven |
| System bank/process | `checklist_bank_items`, `proses`, instruction rows: category distribution, General-like labels, `proses_id` mapping, missing bank references | Admin-approved bank read plus audit row visibility | Current Staging schema lacks `proses_id` and excludes General in category CHECK; some planned measures not currently representable |
| Manufacturing | `checklist_manufaktur_shift`, `_items`, `_bank_items`: header/item/active bank counts, snapshot nulls, duplicate keys, snapshot-vs-bank text status, finding references | Read-only audit-scope access plus bank read | Snapshot comparison is not executable against current hosted schema because snapshot columns are absent |
| Product | `checklist_produk`, `_fase`, `_categories`, `_items`, bank hierarchy tables: counts, template mappings/status, hierarchy orphans, version distribution | Read-only audit scope plus bank table read | Bank tables/category table absent from current Staging fingerprint; planned analysis blocked pending schema verification |
| Finding cross-check | `findings`, all three local item tables, report references: source type counts, missing typed source, item `finding_id` consistency | Broad enough non-bypass read scope over Findings and all checklist families | Polymorphic `source_item_id` needs source_type-specific left joins; assignment filtering may hide orphan counterparts |

Do not export raw checklist bodies or personal data. Retain only aggregate counts, technical IDs when diagnosing a specific mismatch, and minimized evidence.

## 12. Migration Recovery Options

| Option | Preconditions | Risks / rollback | Audit data impact | History / feasibility now |
|---|---|---|---|---|
| A. Apply repository migrations through official workflow | Per-file body provenance reconciled; ledger ordering/dependencies resolved; hosted schema and legacy rows reconciled; reviewed migration plan and backup/rollback approach | Partial application or non-idempotent backfill risk; rollback may require a separate forward fix | Additive objects intended, but P1B includes backfill and function/policy changes | Preserves official ledger if run normally; **not currently feasible** |
| B. New corrective migration | Verified actual state differs from intended and additive correction is defined; dependency/ACL review | Can compound unknown manual changes; broad function replacement may alter execution/report behavior | Must preserve local UUIDs, Finding references and snapshots; no destructive rewrite | Preserves ledger chronology; **not currently feasible before provenance/reconciliation** |
| C. Approved equivalent-state reconciliation | Object-by-object fingerprint proves complete intended state and policy/ACL/function equivalence; Product Owner/DB owner approves explicit ledger strategy | Incorrect equivalence can create future migration ordering failures; ledger treatment is governance-sensitive | No source audit data should be rewritten | May preserve future workflow but does not prove historical provenance. **Not feasible yet** |

No baseline, force push, migration repair, or ledger edit is recommended on current evidence. Such operations could misrepresent history and create destructive deployment assumptions.

## 13. Risk Register

| Severity | Risk | Evidence / impact |
|---|---|---|
| CRITICAL | Business reconciliation attempted using current SQL connector | Connector identity is RLS-bypass `postgres`; would violate explicit boundary and make row-level policy conclusions invalid. Do not do this. |
| HIGH | Migration provenance is ambiguous for 51 same-name version mismatches | Identifier/name matching does not prove body equivalence; ordering/dependency risk for any migration deployment |
| HIGH | P1B expected schema is absent in key Staging objects | System process/order fields, Mfg snapshots and Product hierarchy/clone absent per P2.4.5 metadata; code/schema runtime mismatch and unsafe assumptions about migration readiness |
| HIGH | P1B data-transforming statements could affect historical snapshots | Migration includes Mfg snapshot and Product phase backfills; run only after read-only reconciliation and approved plan |
| HIGH | Form-014 duplicate histories have different effective edge semantics | Hosted bodies show two variants; access revoke/unknown-table behavior differs; current function ACL/body/trigger attachments not re-fingerprinted here |
| MEDIUM | No current local database history evidence | Cannot compare repository vs local ledger or use local tests as current state |
| MEDIUM | RLS-scoped auditor access can produce partial aggregates | Assignment-filtered row visibility can misstate organization-wide totals |
| MEDIUM | Hosted ledger cannot encode out-of-band edits as migration provenance | A matching ledger row does not exclude later manual schema changes |
| LOW | Static inventory parser may over-report SQL operations/object names | Appendix operation/object tokenization is heuristic; hashes and sizes remain exact |

## 14. P2.4.7 Readiness Matrix

| Requirement | Status | Basis |
|---|---|---|
| Repository migration inventory | READY | 68 files hashed and inventoried in Appendix A |
| Hosted migration ledger provenance | READY_WITH_CONDITIONS | 66 entries; SQL statement bodies exist; all mismatch bodies not exhaustively compared |
| Duplicate migration resolution | READY_WITH_CONDITIONS | Body lineage and differing behavior identified; current effective function/ACL/trigger state remains unverified |
| P1B migration provenance | READY_WITH_CONDITIONS | Hashes and expected effects inspected; absent ledger and schema effects noted; out-of-band subsets not excluded |
| Hosted schema fingerprint | READY_WITH_CONDITIONS | Checklist P2.4.5 metadata identifies key drift; not a full re-collected fingerprint for every requested function/policy/ACL |
| Safe read-only identity | BLOCKED | Only SQL identity available is `postgres` with BypassRLS; no verified least-privilege session |
| RLS-scoped query feasibility | BLOCKED | No authorized session; authenticated grants include DML; global scope under policies not proven |
| System reconciliation readiness | BLOCKED | No safe row access; current schema is missing P1B-required System fields |
| Manufacturing reconciliation readiness | BLOCKED | No safe row access; snapshot columns absent |
| Product reconciliation readiness | BLOCKED | No safe row access; bank hierarchy/category/clone absent |
| Finding reconciliation readiness | BLOCKED | No safe row access; polymorphic references require cross-family joins |

**Decision: P2.4.7 is BLOCKED.** A partial audit based on app tables visible to an assignment-scoped user is possible only if explicitly scoped and labelled; it would not satisfy the requested global legacy reconciliation and could be misleading. Do not proceed with global P2.4.7 data conclusions until safe identity/access is established.

## 15. Unverified Items and Limitations

- The 51 mismatch bodies were not exhaustively mapped, despite hosted ledger `statements` availability. A partial normalization pass produced 55 direct body matches and five body differences among 60 direct name candidates; alias normalization and the full one-to-one comparison remain outstanding.
- Current Form-014 function definitions, attached triggers and ACLs were not queried in a focused follow-up; effective runtime behavior is unknown.
- P1B functions were not all compared against current hosted function bodies. P2.4.5 column/table/RPC absence is strong schema evidence, not a complete object fingerprint.
- No business table rows, even aggregate counts, were read. All legacy record classifications and counts remain `NOT VERIFIED`.
- No local database ledger/schema was inspected; local P1B test replay is not a current local environment fingerprint.
- Production was not inspected.
- Out-of-band database changes cannot be ruled out by hosted migration history.
- Appendixed operation/object scans are static heuristics, not parser-derived deployment plans.

## 16. Final Recommendation

1. Do not start P2.4.7 global data reconciliation until a compliant, identified, non-bypass, read-only access path with adequate approved row scope is available. Do not provide or request service-role credentials.
2. Complete a deterministic per-entry comparison of all 51 hosted statement arrays against the matching repository migration SQL. Preserve the hosted and repository bodies/hashes as evidence and include dependencies/order in the mapping.
3. Capture a focused metadata fingerprint for the Form-014 functions, trigger attachments, ownership, search path and ACLs; do not execute those functions.
4. Reconcile the full checklist/P1B schema fingerprint and migration ledger in a controlled read-only review before proposing any migration sequence.
5. Only then prepare a reviewed migration recovery plan. No migration application, ledger repair or equivalent-state assertion is authorized by this report.

## Appendix A — Complete Repository Migration Inventory

`Ops` and `Objects` are heuristic token/object scans over each SQL file; `SHA-256` is exact file-byte digest. `Action` indicates a broad source-level category inferred from detected DDL/DML tokens and filename; it is not an execution safety certification.


| File | Version | Normalized name | SHA-256 | Bytes | Ops | Detected objects (truncated) | Static class |
|---|---|---|---|---:|---|---|---|
| `20260804133335_create_audit_module_batch1_tables.sql` | `20260804133335` | `create_audit_module_batch1_tables` | `15efc940bcaa73f1cc67946db9998a63917dad1503929660789e37218d8e80ba` | 14097 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | seksi, audit_plans, idx_audit_plans_tahun, audit_plan_process, idx_audit_plan_process_plan, audit_plan_seksi_link, idx_audit_plan_seksi_link_process, audit_plan | data-transforming |
| `20260805004742_create_audit_module_batch2_tables.sql` | `20260805004742` | `create_audit_module_batch2_tables` | `2286f5e212b6da3416cd35d8bde6cd3a84697bf9d690990656929cfac5bbeece` | 13074 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | audit_programs, idx_audit_programs_plan, idx_audit_programs_tahun, audit_program_distribusi, idx_audit_program_distribusi_program, audit_program_risiko, idx_aud | data-transforming |
| `20260805020305_create_proses_master_tables.sql` | `20260805020305` | `create_proses_master_tables` | `1be83cbff089c7a8bcf54bde92647a15bdb2961040e78632a4b8de3829d07e45` | 3899 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | proses, idx_proses_diaudit, proses_seksi, idx_proses_seksi_proses, idx_proses_seksi_seksi, trg_proses_updated | data-transforming |
| `20260805021212_add_peran_and_proses_master_link.sql` | `20260805021212` | `add_peran_and_proses_master_link` | `7512269d3ffec6d6753a2e171d186f456f2ece76c5770d50ef7e02b69604fd00` | 868 | ALTER, CREATE, DELETE, UPDATE | idx_audit_plan_process_proses_master, audit_plan_process, audit_plan_seksi_link | data-transforming |
| `20260806064832_20260806090000_fix_duplicate_audit_plan_process.sql` | `20260806064832` | `20260806090000_fix_duplicate_audit_plan_process` | `8ad2fc84a748874fa030dd6e18f5b1645a7edd7b5298b3f6afedb6da59439a21` | 2073 | CREATE, DELETE, INSERT | idx_audit_plan_process_plan_master | data-transforming |
| `20260807021908_20260807120000_add_matrix_audit_flags.sql` | `20260807021908` | `20260807120000_add_matrix_audit_flags` | `6bf8e937d8e15d3409c0b0ea57d7112ccdfcc64c81fe9c10119f00389cd18380` | 986 | ALTER | audit_plan_seksi_link | additive/definition |
| `20260807031800_20260807030000_create_audit_schedule_scope_tables.sql.sql` | `20260807031800` | `20260807030000_create_audit_schedule_scope_tables.sql` | `d25c974bbe0e2aea5907790b37e84452e4ec5ed4158f5b567a9b4e7ff59bb890` | 6231 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | audit_schedules, idx_audit_schedules_plan, idx_audit_schedules_program, idx_audit_schedules_status, audit_scopes, idx_audit_scopes_schedule, idx_audit_scopes_se | data-transforming |
| `20260811012716_20260811000000_create_auditor_and_audit_team_tables.sql.sql` | `20260811012716` | `20260811000000_create_auditor_and_audit_team_tables.sql` | `361dd266643817162a3c32eac61e244cfff058a0c4c45736af95e57a69aae7f5` | 5575 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | auditors, idx_auditors_status, idx_auditors_departemen, audit_teams, idx_audit_teams_schedule, idx_audit_teams_lead, update_updated_at, trg_auditors_updated, tr | data-transforming |
| `20260813021007_20260813000000_fix_partial_unique_index_audit_plan_process.sql.sql` | `20260813021007` | `20260813000000_fix_partial_unique_index_audit_plan_process.sql` | `c9446eb18accd1464954efb4006b1cb50b4aa27c24371e8a2105c518947925a8` | 1641 | CREATE, DROP, INSERT | Not detected | data-transforming |
| `20260819090000_stabilize_batch4_batch5a.sql` | `20260819090000` | `stabilize_batch4_batch5a` | `08aaa6f567c5e6b0b8dfa22d95cde28209d08acd5f4949a7976b1fc02ffcf1f9` | 13657 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, UPDATE | plants, target_models, shifts, audit_instructions, audit_instruction_rows, checklists, checklist_items, idx_instruction_program, idx_instruction_rows_instructio | data-transforming |
| `20260819090100_fix_proses_seksi_select_policy.sql` | `20260819090100` | `fix_proses_seksi_select_policy` | `ea8158bc6637bc75eb448d7bca52bd5c18967f98c7d232c85b0fade6f3c5e178` | 307 | CREATE, DROP | Not detected | corrective |
| `20260819211000_harden_functions_and_index_foreign_keys.sql` | `20260819211000` | `harden_functions_and_index_foreign_keys` | `09204bea9206f2773c90fdaf006021683d38b6ca64e8cbad3e8ab00d5f3f0d33` | 998 | ALTER, CREATE | idx_audit_instruction_rows_proses_id, idx_audit_plan_seksi_link_seksi_id, idx_audit_program_distribusi_seksi_id, idx_checklist_items_bank_item_id | additive/definition |
| `20260820110000_create_batch5b_product_checklist.sql` | `20260820110000` | `create_batch5b_product_checklist` | `8a4d0d0ad78ccf21431e49749e16fbee3f131b00425a61a3e695dc600e4123c4` | 7642 | ALTER, CREATE, DELETE, INSERT, UPDATE | checklist_produk, checklist_produk_fase, checklist_produk_items, idx_checklist_produk_row_id, idx_checklist_produk_kode_audit, idx_checklist_produk_fase_checkli | data-transforming |
| `20260820120000_add_program_step_date_range.sql` | `20260820120000` | `add_program_step_date_range` | `8b998d37a864d5c94d044d7b28a97d3ba8f288df2d0cb1d17c4001bf352aba63` | 727 | ALTER | audit_program_steps | additive/definition |
| `20260820130000_create_batch5c_manufacturing_shift_checklist.sql` | `20260820130000` | `create_batch5c_manufacturing_shift_checklist` | `86d30cfc704fe1b734e8949ae2ee7e44ba0aa6a4f0200d2d7d9768de0ac91189` | 9314 | ALTER, CREATE, DELETE, GRANT, INSERT, UPDATE | checklist_manufaktur_shift, checklist_manufaktur_bank_items, checklist_manufaktur_items, idx_checklist_manufaktur_shift_row_id, idx_checklist_manufaktur_shift_k | data-transforming |
| `20260820140000_centralize_checklist_and_team_master.sql` | `20260820140000` | `centralize_checklist_and_team_master` | `b1f6b0fd8c65a99388c401a9e004e6396788991ba8d1574e9ad0d84c4aab688a` | 16791 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, UPDATE | audit_team_masters, audit_team_master_members, idx_audit_team_master_members_team_id, idx_audit_team_master_members_auditor_id, idx_audit_instruction_rows_team_ | data-transforming |
| `20260820160000_scope_team_master_by_annual_plan.sql` | `20260820160000` | `scope_team_master_by_annual_plan` | `148d4920e93688f360828f4bc03b4df83c3a357c12fd3b169d5c0d25c5dd7fbd` | 25344 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | idx_audit_team_masters_plan_id, resolve_instruction_plan_id, validate_live_instruction_team, trg_validate_instruction_team_assignment, protect_audit_team_identi | data-transforming |
| `20260820170000_allow_unlocked_team_planning_updates.sql` | `20260820170000` | `allow_unlocked_team_planning_updates` | `594c13935c00cb8e401d60fbd76dd291689eaebe84a9d9fc5c54254317184db3` | 4812 | CREATE, GRANT, INSERT, REVOKE, UPDATE | validate_live_instruction_team | data-transforming |
| `20260821010000_create_batch5d_agenda_internal_audit.sql` | `20260821010000` | `create_batch5d_agenda_internal_audit` | `911fa7afba20feb729e54c65a4f642b56837900804e8674e232fe3ec8958308c` | 16145 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_agendas, audit_agenda_items, idx_audit_agenda_items_agenda_date_time, set_audit_agendas_updated_at, set_audit_agenda_items_updated_at, validate_audit_agen | data-transforming |
| `20260821130000_add_atomic_agenda_draft_save.sql` | `20260821130000` | `add_atomic_agenda_draft_save` | `1528abea1e122a905c3707d2e8eddb4ab09c874bc612481093e5a80f0e8d9a96` | 3315 | CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | save_audit_agenda_draft | data-transforming |
| `20260821150000_create_batch6a_findings_plor.sql` | `20260821150000` | `create_batch6a_findings_plor` | `f93dd2bfcccd6721ec0bc96410f057f01ff7d4fc3b8c3a838cd53801b285cd3b` | 15953 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | findings, idx_findings_instruction_row, idx_findings_kode_audit, idx_findings_auditor, idx_checklist_produk_items_finding, clause_keyword_map, finding_source_co | data-transforming |
| `20260821160000_harden_batch6a_findings_permissions.sql` | `20260821160000` | `harden_batch6a_findings_permissions` | `e1d0c255d2df99225d12b557359d54a0bdb37f2a1a27a792f2bb977f208f9ecd` | 1219 | GRANT, REVOKE, UPDATE | Not detected | data-transforming |
| `20260822090000_create_batch6b_audit_execution.sql` | `20260822090000` | `create_batch6b_audit_execution` | `21ffad3f8119eb8aafde746d2c6141a8e0df093736b085d8892d032253d7c5d4` | 14613 | CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_execution_blockers, protect_audit_execution_completion, trg_protect_audit_execution_completion, protect_completed_audit_checklist_source, trg_lock_complet | data-transforming |
| `20260822100000_harden_batch6b_execution_rpc_security.sql` | `20260822100000` | `harden_batch6b_execution_rpc_security` | `b74cb8309954e037dfc9c91e184b0258859c6c21926b7a3df5e4ebad18e73163` | 1066 | ALTER, GRANT, REVOKE | Not detected | corrective |
| `20260822110000_refine_batch6b_checklist_execution_separation.sql` | `20260822110000` | `refine_batch6b_checklist_execution_separation` | `6117a4338649dc43e0530f5d3bf31fd2e1da20c3c9adad33df312c6dddd0e1ca` | 8794 | ALTER, CREATE, DROP, GRANT, REVOKE | audit_execution_blockers, checklist_items, checklist_bank_items | corrective |
| `20260822120000_align_preparation_ready_execution_guards.sql` | `20260822120000` | `align_preparation_ready_execution_guards` | `addbf0751b4344956264c643683050619d531b64a1b04063e9e414c696a40e85` | 6626 | CREATE, DELETE, DROP, INSERT, REVOKE, UPDATE | protect_ready_checklist_produk_header, trg_protect_ready_checklist_produk_header, protect_completed_checklist_produk_item, protect_completed_checklist_manufaktu | data-transforming |
| `20260825155950_create_identity_access_foundation.sql` | `20260825155950` | `create_identity_access_foundation` | `8806ce54bf33d75ec4427478cbc1c6d2e952a0459936d39bba53b97aed12a3db` | 11791 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | user_profiles, user_auditor_links, section_identity_assignments, idx_section_identity_user, set_user_profiles_updated_at, set_user_auditor_links_updated_at, set | data-transforming |
| `20260825160109_enforce_identity_scoped_audit_access.sql` | `20260825160109` | `enforce_identity_scoped_audit_access` | `e11b4780f74ed44bd04cbea6badfe61a178e3c767a66bab5e31cd5f497926dd8` | 18423 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | admin_all, seksi_scoped_read, seksi_admin_write, proses_scoped_read, proses_admin_write, auditors_admin_all, auditors_scoped_read, instruction_rows_admin_all, i | data-transforming |
| `20260825170649_create_finding_review_workflow.sql` | `20260825170649` | `create_finding_review_workflow` | `40d8b2436f0d5df872203b0a260a40f54cae8800871784d7bc0e2127aa9ceefa` | 48901 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | validate_team_responsibilities, save_audit_team_master, current_auditor_is_team_leader, finding_review_events, idx_finding_review_events_finding, finding_source | data-transforming |
| `20260825181042_fix_identity_mapping_trigger.sql` | `20260825181042` | `fix_identity_mapping_trigger` | `330b6a6e9691825555b5b6e76c4ecc10a2e216db6d0ed1e7c469396759d6b6d7` | 1505 | CREATE, REVOKE | validate_identity_mapping | corrective |
| `20260825182444_harden_identity_execution_trigger.sql` | `20260825182444` | `harden_identity_execution_trigger` | `43198a9efa7b4f632892b8e25a889f13d9dd76e68ddc2c796b7fb64c00af403b` | 6277 | CREATE, REVOKE | guard_identity_execution_mutation | corrective |
| `20260826033534_close_obsolete_finding_notifications.sql` | `20260826033534` | `close_obsolete_finding_notifications` | `3ee94931a22a36da7993f5d6fa5d98cea45912be32bd42238d0a4f3ada2bff87` | 1536 | CREATE, INSERT, REVOKE, UPDATE | close_obsolete_finding_notifications, trg_close_obsolete_finding_notifications | data-transforming |
| `20260826064707_create_ltp_foundation.sql` | `20260826064707` | `create_ltp_foundation` | `f8e71ca8ed515c3e4139a92ae70e9b7553690e7bd4027f8792e212d409b9b25a` | 12633 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | cars, car_why_analysis, car_actions, car_action_evidence, car_system_revisions, car_workflow_events, idx_cars_seksi_auditee, idx_car_why_analysis_car, idx_car_a | data-transforming |
| `20260826134353_add_ltp_auditee_authoring.sql` | `20260826134353` | `add_ltp_auditee_authoring` | `7547a29cab3d32a32497ded20af6a32aaac7c420e4d34f6399a24efc0e052d1f` | 15575 | CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | safe_uuid, safe_date, auditee_can_edit_ltp, create_ltp_for_eligible_finding, ltp_evidence_car_id, ltp_evidence_action_id, ltp_evidence_state, ltp_evidence_path_ | data-transforming |
| `20260826140536_fix_ltp_draft_revision_guard.sql` | `20260826140536` | `fix_ltp_draft_revision_guard` | `6d3f600fac479155befde5001eade256eb76b1d1390ea29fd18545bd1906cc17` | 4150 | CREATE, DELETE, DROP, INSERT, UPDATE | save_ltp_auditee_draft | data-transforming |
| `20260827031020_enable_ltp_before_after_evidence.sql` | `20260827031020` | `enable_ltp_before_after_evidence` | `e85fbdb25f00582aa46e9f94cd2482bb891f66846982476ba6e6836f4db4ed2b` | 1836 | CREATE, INSERT, UPDATE | ltp_evidence_state, register_ltp_action_evidence | data-transforming |
| `20260827090527_add_ltp_submit_manager_review_foundation.sql` | `20260827090527` | `add_ltp_submit_manager_review_foundation` | `525b8689f98be1a2657f7d778e226db4749939282e0734cab8eebce51d0be3c0` | 9827 | CREATE, GRANT, INSERT, REVOKE, UPDATE | section_manager_can_review_ltp, ltp_submit_blockers, submit_ltp_to_manager, get_ltp_context | data-transforming |
| `20260828004515_notify_section_manager_on_ltp_submit.sql` | `20260828004515` | `notify_section_manager_on_ltp_submit` | `70e83e6156feec36e0f69758803aecaa2778fcb961e524cffb89859750c85c1d` | 3337 | CREATE, GRANT, INSERT, REVOKE, UPDATE | submit_ltp_to_manager | data-transforming |
| `20260828005908_add_ltp_manager_decision.sql` | `20260828005908` | `add_ltp_manager_decision` | `a4062e878173d04d1ea95cfc03be392ab3ec81ddf27cdd3e9a5e8efa5121e952` | 13538 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_manager_decision_blockers, manager_decide_ltp, submit_ltp_to_manager, get_ltp_context | data-transforming |
| `20260828055425_add_admin_user_management_and_annual_auditor_access.sql` | `20260828055425` | `add_admin_user_management_and_annual_auditor_access` | `15f53adb08a90ef3d3bdc3107a95d6fb581f4752ccd8ed4d428493c3a6d2b02d` | 19152 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | user_audit_plan_assignments, idx_user_audit_plan_assignments_user, idx_user_audit_plan_assignments_plan, idx_user_audit_plan_assignments_team, set_user_audit_pl | data-transforming |
| `20260830010000_add_ltp_auditor_verification.sql` | `20260830010000` | `add_ltp_auditor_verification` | `5b2dbfa000dfb002db2518f2263b755d2217c8cb718b89ee3c09e43c7ac68a5b` | 10378 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_auditor_verification_blockers, auditor_verify_ltp, get_ltp_context | data-transforming |
| `20260831010000_add_ltp_admin_final_decision.sql` | `20260831010000` | `add_ltp_admin_final_decision` | `8433c355ddf6c6d6c6a2fde5c8b18b1135f29403c76e3a12a82aae3575d79bdc` | 15788 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_auditor_verification_blockers, auditor_verify_ltp, ltp_admin_decision_blockers, admin_decide_ltp, get_ltp_context | data-transforming |
| `20260831020000_sync_closed_ltp_finding.sql` | `20260831020000` | `sync_closed_ltp_finding` | `dbab53040fbaf5a670ef54defc404897ed9d3627af1769ebea2656f1bb9d5c1a` | 13256 | CREATE, GRANT, INSERT, REVOKE, UPDATE | protect_finding_update, sync_finding_closed_from_ltp, admin_decide_ltp | data-transforming |
| `20260901010000_enable_multiple_ltp_actions.sql` | `20260901010000` | `enable_multiple_ltp_actions` | `02d848b3caed33fd4c9ab5d18b933c42e9f1bf0acd25fbd84b36cf60d5e2c6a8` | 16207 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | save_ltp_auditee_draft, ltp_submit_blockers, get_ltp_context, car_actions | data-transforming |
| `20260905010000_create_batch8b1_internal_audit_report_foundation.sql` | `20260905010000` | `create_batch8b1_internal_audit_report_foundation` | `e19918fce10d4dbc886ec570f4b8c2844755d9ca128d110971e4de1af43564f2` | 11260 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_internal_reports, audit_internal_reports_sub_leader_idx, set_audit_internal_reports_updated_at, audit_internal_reports_admin_select, create_internal_audit | data-transforming |
| `20260907150000_create_batch8b2a_section_scoped_reports.sql` | `20260907150000` | `create_batch8b2a_section_scoped_reports` | `822c97450d069dce081c0163ebc584721dced8b9dead61650f6ae70bbbdf8b43` | 25109 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | findings_seksi_auditee_idx, audit_internal_reports_seksi_idx, protect_finding_update, protect_completed_audit_plor, assert_complete_plor, save_finding_plor_with | data-transforming |
| `20260911120000_finalize_batch8b2_internal_audit_reports.sql` | `20260911120000` | `finalize_batch8b2_internal_audit_reports` | `566a930ed44bbeb51255dc91bfb50d2022ee4e49b92b681eaf3452ece1ff8c44` | 9251 | ALTER, CREATE, DELETE, GRANT, REVOKE, UPDATE | audit_internal_reports_leader_signatory_idx, save_internal_audit_report_draft, finalize_internal_audit_report, audit_internal_reports | data-transforming |
| `20260914120000_create_batch9a_weakness_analysis.sql` | `20260914120000` | `create_batch9a_weakness_analysis` | `57eee2d2c124ad9fc82600a445bebda4218b29f8ef44dce3b8441a144c58220d` | 24657 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | can_manage_weakness_analysis, weakness_analysis_reports, weakness_analysis_report_items, ltp_analysis_classifications, ltp_ai_classification_suggestions, weakne | data-transforming |
| `20260914123000_fix_batch9a_child_immutability_trigger.sql` | `20260914123000` | `fix_batch9a_child_immutability_trigger` | `1acc1dc73496325fe9dcc15b2a7fa54371303ddccc42c21902d8309d40581592` | 1369 | CREATE, DELETE, INSERT | protect_weakness_child | data-transforming |
| `20260916021204_scope_form010_audit_type_dates.sql` | `20260916021204` | `scope_form010_audit_type_dates` | `4d857f3592210af972d303c1b1da34475edcd9f9917a4481738b46e5f864d631` | 20643 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | normalize_weakness_audit_dates, weakness_audit_context, protect_weakness_audit_identity, assert_weakness_draft, populate_weakness_report, create_weakness_analys | data-transforming |
| `20260918094500_snapshot_form010_chart_inputs.sql` | `20260918094500` | `snapshot_form010_chart_inputs` | `274fd3781de29b30816db5ce121beef7efd4062c11bf8564caf974db99f6949e` | 8607 | ALTER, CREATE, UPDATE | finalize_weakness_analysis, weakness_analysis_report_items | data-transforming |
| `20260918120000_create_batch9b_form014.sql` | `20260918120000` | `create_batch9b_form014` | `c0c49827a00131be89757af9eafba9de1b75bf4caed2ce0dfb13c0227444fefd` | 25891 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | can_manage_rangkuman_hasil_audit, form014_active_company_lead_auditor, rangkuman_hasil_audit_reports, rangkuman_hasil_audit_groups, rangkuman_hasil_audit_group_ | data-transforming |
| `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | `20260918174500` | `fix_batch9b_form014_final_trigger_dispatch` | `9da882ffd6c176f181ff3fe01cae2f8e78740c29161482af415d184ee0916a65` | 2408 | CREATE, DELETE, REVOKE | protect_form014_final, protect_form014_final_insert | data-transforming |
| `20260918175000_harden_batch9b_form014_lead_resolver.sql` | `20260918175000` | `harden_batch9b_form014_lead_resolver` | `35e35995303de58d9c325a2479c8ee97e3dd5e66cd8c82e4893bf2656a1f598d` | 252 | REVOKE | Not detected | corrective |
| `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | `20260918175500` | `fix_batch9b_form014_final_trigger_dispatch` | `01c2918d07685d24cc8083027113f096166e85f78d09a12735b2ab2ec1d1808f` | 2026 | CREATE | protect_form014_final, protect_form014_final_insert | additive/definition |
| `20260918181500_harden_batch9b_form014_private_helper.sql` | `20260918181500` | `harden_batch9b_form014_private_helper` | `dcff0f34c4a5a6dfbf3ca861d4c8a80b3dbcaad65c9557eec8c6275bc9288b67` | 295 | REVOKE | Not detected | corrective |
| `20260922120000_automate_annual_plan_actual.sql` | `20260922120000` | `automate_annual_plan_actual` | `a948ef4315ec43e7bed630fd4c02c9df53aebfd0de99f82260f737b23e2d0928` | 17576 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_plan_actual_override_events, audit_plan_actual_override_events_schedule_idx, audit_plan_actual_override_events_admin_select, reject_annual_actual_event_mu | data-transforming |
| `20260922144500_fix_execution_insert_guard_dispatch.sql` | `20260922144500` | `fix_execution_insert_guard_dispatch` | `7c2e5780f0edacfb9ad813708fd4791e477e105231154aad8b8866743063d029` | 1855 | CREATE, REVOKE | guard_identity_execution_insert | corrective |
| `20260922145500_backfill_annual_plan_actual.sql` | `20260922145500` | `backfill_annual_plan_actual` | `f46d1b96f6e7f4182dbc4688a4682c58d3d7e07bd591ac58c9f027d572001c82` | 1303 | — | Not detected | additive/definition |
| `20260923120000_add_internal_audit_dashboard.sql` | `20260923120000` | `add_internal_audit_dashboard` | `9202a0c936cfe81b9c666d5df9b8be45162b6db058b45b70632ed2775e2c6f72` | 17353 | CREATE, GRANT, REVOKE | dashboard_can_access_instruction_row, get_internal_audit_dashboard | corrective |
| `20260923140500_harden_internal_audit_dashboard_helper.sql` | `20260923140500` | `harden_internal_audit_dashboard_helper` | `55915e2ecf0c17f70b2b21583a05d04d43d23a3399b90bf743b1245571b5f805` | 683 | GRANT, REVOKE | Not detected | corrective |
| `20260928080000_add_dashboard_top_clauses.sql` | `20260928080000` | `add_dashboard_top_clauses` | `81bf7dce5c3cf0356593b878db97c6cfb314c1fee0c7542c7ff60133d5d36f36` | 16770 | CREATE, GRANT, REVOKE | get_internal_audit_dashboard | corrective |
| `20260928093000_sort_dashboard_top_clauses_numeric.sql` | `20260928093000` | `sort_dashboard_top_clauses_numeric` | `d98a2a747d8fd800894193b06d007548432329e5bae5bab2ffe3d5101ae37312` | 16704 | CREATE, GRANT, REVOKE | get_internal_audit_dashboard | corrective |
| `20260928120000_add_form003_instruction_print_read_model.sql` | `20260928120000` | `add_form003_instruction_print_read_model` | `4f91a3b2ace7e948fbb275c2b5a1b7112380ab41bbe8497627bba1c8d4a311df` | 9505 | CREATE, GRANT, REVOKE | form003_can_access_instruction, get_audit_instruction_print_data | corrective |
| `20260928163000_add_form003_check_completion_date.sql` | `20260928163000` | `add_form003_check_completion_date` | `993f066e098ddb7e2f73494883fe1cc0476cbdfec1b72fd890f41e34ce455268` | 9465 | CREATE, GRANT, REVOKE | get_audit_instruction_print_data | corrective |
| `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` | `20261211085000` | `allow_migration_manufacturing_snapshot_backfill` | `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf` | 6637 | CREATE, REVOKE | guard_identity_execution_mutation | corrective |
| `20261211090000_bank_checklist_foundation.sql` | `20261211090000` | `bank_checklist_foundation` | `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` | 31185 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | idx_checklist_bank_items_proses_id, idx_checklist_bank_items_process_order, idx_checklist_items_checklist_order, checklist_bank_admin_insert, checklist_bank_adm | data-transforming |
| `20261215100000_fix_team_responsibilities_trigger_record_access.sql` | `20261215100000` | `fix_team_responsibilities_trigger_record_access` | `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5` | 968 | CREATE, DELETE | validate_team_responsibilities | data-transforming |
