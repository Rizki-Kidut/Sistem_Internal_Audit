# P2.4.6.1 — Migration Provenance Closure & Metadata Fingerprint

**Review date:** 2026-12-17  
**Repository:** `Rizki-Kidut/Sistem_Internal_Audit`  
**Hosted environment:** Supabase `CertiTrack-Staging` (`wlsmqufirefmscjwaoka`)  
**Review type:** Strictly read-only. No business table rows were queried.

## 1. Executive Summary

Current repository baseline is unchanged: branch `feature/bank-checklist-excel-import`, HEAD `c02724f9754c18b3c6344d95dbdf3897bc494a7e`, 68 migration files. Staging currently exposes 66 ledger entries, each with one stored SQL statement array element. The connector identity revalidated as `postgres`, `rolbypassrls=true`; its use was restricted to system catalogs, `information_schema`, and migration ledger metadata.

The previous 51 same-name/different-version candidates have **not** been completely mapped. The stored bodies are available, but a safe deterministic statement-aware one-to-one reconciliation was not completed. No filename-only mapping is promoted to proof. The two Form-014 bodies were individually checked: local `174500` maps to hosted `20260918104838`; local `175500` corresponds to the hosted v2 behavior at `20260918111158`. The active hosted definitions match the second variant, and the active ACL includes `PUBLIC`, `anon`, and `authenticated` EXECUTE. Current trigger attachments were inspected.

The P1B foundation is not present as a complete set in Staging metadata: System `proses_id` and ordering fields are absent; all five Manufacturing item snapshots and the capture trigger are absent; all four Product bank hierarchy tables, Product category snapshot table, and Product clone RPC are absent. The Team Responsibilities replacement function is present and behaviorally matches P1B migration 3, with triggers on both team header and member tables. These metadata facts do not establish whether untracked/manual effects exist outside the inspected object set.

**P2.4.7 readiness: BLOCKED.** Migration mapping is incomplete, and data access remains disallowed because the available SQL identity bypasses RLS. No business data was read.

## 2. Scope and Safety Compliance

Read-only operations were limited to local file reads/hashes and Git metadata; Supabase project/ledger metadata; `SELECT` against PostgreSQL catalogs and `information_schema`. No application rows, checklist questions, audit records, Findings, or report business records were selected. No SQL write statement, migration command, role switch, service-role credential, or configuration change was used. The SQL session was not used to bypass RLS for business data.

**Evidence labels:** `VERIFIED` means direct repository/catalog evidence; `VERIFIED_WITH_CONDITIONS` means direct evidence with scope limits; `PARTIALLY_VERIFIED` means only some required facts established; `NOT_VERIFIED` means evidence unavailable; `BLOCKED` means a required gate cannot be met safely.

## 3. Repository State

| Item | Current observation | Status |
|---|---|---|
| Root | `/workspaces/Sistem_Internal_Audit` | VERIFIED |
| Branch | `feature/bank-checklist-excel-import` | VERIFIED |
| HEAD | `c02724f9754c18b3c6344d95dbdf3897bc494a7e` | VERIFIED; matches historical baseline |
| Root migrations | 68 `.sql` files | VERIFIED |
| Tracked worktree | No tracked changes | VERIFIED |
| Pre-existing untracked artifacts | P2.4.1–P2.4.6 reports and `supabase/.temp/` | VERIFIED; untouched |
| Required reports | P2.4.4, P2.4.5, P2.4.6 found and read | VERIFIED |

No Git operation changed branch or worktree. Only this report is new.

## 4. Complete Local Migration Inventory

Appendix A contains all 68 repository files with original filename, timestamp prefix, original/normalized name, byte size, exact SHA-256, static SQL object/operation scan, and a conservative primary provenance classification. SQL statement counts are not reported as definitive: these files contain procedural `DO` blocks and dollar-quoted function bodies, and a semicolon count would misrepresent statement boundaries. The ledger records one statement array element per hosted migration; that is not evidence of one SQL statement in PostgreSQL grammar.

`LOCAL_ONLY` applies to the three P1B files absent from the hosted ledger. `AMBIGUOUS_MAPPING` applies to legacy candidates whose body mapping was not deterministically closed. For the two Form-014 candidates, the local primary class is `BODY_MATCH_WITH_KNOWN_ALIAS` because each maps to a differently versioned/aliased hosted entry. No local file is classified as an exact version-and-body match absent a verified exact-byte body comparison.

## 5. Complete Hosted Migration Ledger Inventory

**Method:** `SELECT version, name, cardinality(statements)` from `supabase_migrations.schema_migrations ORDER BY version`. Every hosted entry had `statements` present with one array element. The full SQL statement arrays were read in read-only chunks for comparison work. Hosted migration IDs are ledger evidence, not proof of current runtime state.

| Hosted version | Hosted migration name | Statements array count | Primary classification |
|---|---|---:|---|
| `20260819223104` | `create_audit_module_batch1_tables` | 1 | AMBIGUOUS_MAPPING |
| `20260819223133` | `create_audit_module_batch2_tables` | 1 | AMBIGUOUS_MAPPING |
| `20260819223159` | `create_proses_master_tables` | 1 | AMBIGUOUS_MAPPING |
| `20260819223208` | `add_peran_and_proses_master_link` | 1 | AMBIGUOUS_MAPPING |
| `20260819223212` | `fix_duplicate_audit_plan_process` | 1 | AMBIGUOUS_MAPPING |
| `20260819223217` | `add_matrix_audit_flags` | 1 | AMBIGUOUS_MAPPING |
| `20260819223225` | `create_audit_schedule_scope_tables` | 1 | AMBIGUOUS_MAPPING |
| `20260819223232` | `create_auditor_and_audit_team_tables` | 1 | AMBIGUOUS_MAPPING |
| `20260819223237` | `fix_partial_unique_index_audit_plan_process` | 1 | AMBIGUOUS_MAPPING |
| `20260819223306` | `stabilize_batch4_batch5a` | 1 | AMBIGUOUS_MAPPING |
| `20260819223313` | `fix_proses_seksi_select_policy` | 1 | AMBIGUOUS_MAPPING |
| `20260819224336` | `harden_functions_and_index_foreign_keys` | 1 | AMBIGUOUS_MAPPING |
| `20260820112033` | `create_batch5b_product_checklist` | 1 | AMBIGUOUS_MAPPING |
| `20260820112041` | `add_program_step_date_range` | 1 | AMBIGUOUS_MAPPING |
| `20260820122613` | `create_batch5c_manufacturing_shift_checklist` | 1 | AMBIGUOUS_MAPPING |
| `20260820152717` | `centralize_checklist_and_team_master` | 1 | AMBIGUOUS_MAPPING |
| `20260820170304` | `scope_team_master_by_annual_plan` | 1 | AMBIGUOUS_MAPPING |
| `20260820172004` | `allow_unlocked_team_planning_updates` | 1 | AMBIGUOUS_MAPPING |
| `20260821010528` | `create_batch5d_agenda_internal_audit` | 1 | AMBIGUOUS_MAPPING |
| `20260821060833` | `add_atomic_agenda_draft_save` | 1 | AMBIGUOUS_MAPPING |
| `20260821074725` | `create_batch6a_findings_plor` | 1 | AMBIGUOUS_MAPPING |
| `20260821081251` | `harden_batch6a_findings_permissions` | 1 | AMBIGUOUS_MAPPING |
| `20260822004154` | `create_batch6b_audit_execution` | 1 | AMBIGUOUS_MAPPING |
| `20260822004455` | `harden_batch6b_execution_rpc_security` | 1 | AMBIGUOUS_MAPPING |
| `20260822061814` | `refine_batch6b_checklist_execution_separation` | 1 | AMBIGUOUS_MAPPING |
| `20260822085141` | `align_preparation_ready_execution_guards` | 1 | AMBIGUOUS_MAPPING |
| `20260825155950` | `create_identity_access_foundation` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260825160109` | `enforce_identity_scoped_audit_access` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260825170649` | `create_finding_review_workflow` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260825181042` | `fix_identity_mapping_trigger` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260825182444` | `harden_identity_execution_trigger` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260826033534` | `close_obsolete_finding_notifications` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260826064707` | `create_ltp_foundation` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260826134353` | `add_ltp_auditee_authoring` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260826140536` | `fix_ltp_draft_revision_guard` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260827031020` | `enable_ltp_before_after_evidence` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260827090527` | `add_ltp_submit_manager_review_foundation` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260828004515` | `notify_section_manager_on_ltp_submit` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260828005908` | `add_ltp_manager_decision` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260828055425` | `add_admin_user_management_and_annual_auditor_access` | 1 | MATCHED_TO_LOCAL (version ID); body unresolved |
| `20260830150924` | `add_ltp_auditor_verification` | 1 | AMBIGUOUS_MAPPING |
| `20260831042009` | `add_ltp_admin_final_decision` | 1 | AMBIGUOUS_MAPPING |
| `20260901004334` | `sync_closed_ltp_finding` | 1 | AMBIGUOUS_MAPPING |
| `20260901061215` | `enable_multiple_ltp_actions` | 1 | AMBIGUOUS_MAPPING |
| `20260905041814` | `create_batch8b1_internal_audit_report_foundation` | 1 | AMBIGUOUS_MAPPING |
| `20260908060655` | `create_batch8b2a_section_scoped_reports` | 1 | AMBIGUOUS_MAPPING |
| `20260911042029` | `finalize_batch8b2_internal_audit_reports` | 1 | AMBIGUOUS_MAPPING |
| `20260914111752` | `create_batch9a_weakness_analysis` | 1 | AMBIGUOUS_MAPPING |
| `20260914112139` | `fix_batch9a_child_immutability_trigger` | 1 | AMBIGUOUS_MAPPING |
| `20260916023952` | `scope_form010_audit_type_dates` | 1 | AMBIGUOUS_MAPPING |
| `20260918024528` | `snapshot_form010_chart_inputs` | 1 | AMBIGUOUS_MAPPING |
| `20260918103925` | `create_batch9b_form014` | 1 | AMBIGUOUS_MAPPING (two local-name candidates) |
| `20260918104838` | `fix_batch9b_form014_final_trigger_dispatch` | 1 | BODY_MATCH_WITH_KNOWN_ALIAS: local `174500` |
| `20260918105641` | `harden_batch9b_form014_private_helper` | 1 | AMBIGUOUS_MAPPING |
| `20260918110736` | `create_batch9b_form014` | 1 | AMBIGUOUS_MAPPING (two local-name candidates) |
| `20260918110931` | `harden_batch9b_form014_lead_resolver` | 1 | AMBIGUOUS_MAPPING |
| `20260918111158` | `fix_batch9b_form014_final_trigger_dispatch_v2` | 1 | BODY_MATCH_WITH_KNOWN_ALIAS: local `175500` behavior |
| `20260922073144` | `automate_annual_plan_actual` | 1 | AMBIGUOUS_MAPPING |
| `20260922073817` | `fix_execution_insert_guard_dispatch` | 1 | AMBIGUOUS_MAPPING |
| `20260922074139` | `backfill_annual_plan_actual` | 1 | AMBIGUOUS_MAPPING |
| `20260923072638` | `add_internal_audit_dashboard` | 1 | AMBIGUOUS_MAPPING |
| `20260923073719` | `harden_internal_audit_dashboard_helper` | 1 | AMBIGUOUS_MAPPING |
| `20260928015351` | `add_dashboard_top_clauses` | 1 | AMBIGUOUS_MAPPING |
| `20260928022303` | `sort_dashboard_top_clauses_numeric` | 1 | AMBIGUOUS_MAPPING |
| `20260928072332` | `add_form003_instruction_print_read_model` | 1 | AMBIGUOUS_MAPPING |
| `20260928100047` | `add_form003_check_completion_date` | 1 | AMBIGUOUS_MAPPING |

**Count reconciliation:** 66 hosted entries = 14 exact-version IDs + 51 same-name/different-version candidates + one hosted-only v2 entry. Three local P1B entries are repository-only. Exact version IDs remain identity matches only; this review does not claim their bodies match.

## 6. Deterministic Local-to-Hosted Mapping and Unmatched Analysis

### Normalization strategy

The local canonical identity retains filename, first timestamp/version, full original remainder, and all removed suffix/prefix transformations in the inventory. Candidate matching uses normalized migration name only to identify possible pairs: remove repeated terminal `.sql` suffixes; remove timestamp prefixes only where the prefix is exactly 14 digits followed by `_`; retain the original filename/name alongside that normalized key. Embedded timestamps, duplicate names, or a `_v2` suffix are retained as aliases and require explicit candidate review. Name matching never constitutes a body match.

### Body comparison status

The hosted `statements` arrays were available and read, but a reliable full statement-aware comparison was not completed. The prior P2.4.6 partial scan reported 55 normalized body matches across 60 directly matched candidates and five body differences. That scan did not safely canonicalize all SQL lexical constructs and did not resolve repeated timestamp prefixes/`.sql.sql` aliases. It is therefore **not sufficient to assign definitive provenance** under this phase’s rules. The five differences were not semantically adjudicated. All unclosed pairs remain `AMBIGUOUS_MAPPING` or `INSUFFICIENT_EVIDENCE`; exact version matches are recorded as version-only matches.

| Local primary class | Count | Rationale |
|---|---:|---|
| `EXACT_VERSION_AND_BODY_MATCH` | 0 claimed | No complete exact byte/body verification was established for exact-version rows |
| `DIFFERENT_VERSION_EXACT_BODY_MATCH` | 0 claimed | No complete exact-byte equivalence result |
| `NORMALIZED_BODY_MATCH` | 0 claimed globally | Prior partial matches are not safe enough to promote as a complete deterministic result |
| `BODY_MATCH_WITH_KNOWN_ALIAS` | 2 | Form-014 files have direct hosted body/behavior lineage, detailed in §8 |
| `BODY_DIFFERENCE` | 0 final | Partial scan found five candidates, but full alias normalization and semantic adjudication remain outstanding |
| `LOCAL_ONLY` | 3 | Three P1B migrations absent from Staging ledger |
| `AMBIGUOUS_MAPPING` | 63 | 14 exact-version-only plus 49 unclosed name/version candidates; hosted bodies were available but not deterministically mapped |
| `INSUFFICIENT_HOSTED_EVIDENCE` | 0 | Hosted body arrays were available for all entries |

These primary classes account for all 68 local files. The full local filenames, SHA-256 and normalized identities are in Appendix A; no candidate is silently discarded.

| Hosted primary class | Count | Rationale |
|---|---:|---|
| `MATCHED_TO_LOCAL` | 14 | Exact version IDs; hosted SQL body mapping remains unverified |
| `HOSTED_ONLY` | 1 | Hosted Form-014 v2 entry; it is an alias lineage for a local body, but no same-name match |
| `MULTIPLE_LOCAL_CANDIDATES` | 2 | Two hosted `create_batch9b_form014` entries compete for one local filename; no body proof here |
| `HOSTED_BODY_UNAVAILABLE` | 0 | `statements` arrays were present for all 66 entries |
| `BODY_DIFFERENCE` | 0 final | Five partial-scan differences remain unadjudicated and are classified below as insufficient/ambiguous |
| `INSUFFICIENT_EVIDENCE` | 49 | Name/version candidate exists but no full deterministic body result |

Counts sum to 66. The `HOSTED_ONLY` v2 row has explicit known alias lineage in the Form-014 case; this classification describes migration identity, not lack of a local behavior analogue. The aggregate mapping is not closed; it is explicitly reported as a blocker.

## 7. Form-014 Duplicate Migration Analysis

### Local bodies

| File | SHA-256 | Verified differences |
|---|---|---|
| `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | `9da882ffd6c176f181ff3fe01cae2f8e78740c29161482af415d184ee0916a65` | `CASE TG_TABLE_NAME`; raises on unknown tables; DELETE returns `OLD`; revokes execute from PUBLIC, anon, authenticated |
| `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | `01c2918d07685d24cc8083027113f096166e85f78d09a12735b2ab2ec1d1808f` | IF/ELSIF; no unknown-table raise; `COALESCE(NEW, OLD)`; no matching execute revoke |

The files differ in executable behavior, not only whitespace/comments.

### Hosted ledger mapping

`20260918104838 fix_batch9b_form014_final_trigger_dispatch` stores the first variant’s CASE/unknown-table/DELETE/revoke behavior. `20260918111158 fix_batch9b_form014_final_trigger_dispatch_v2` stores the IF/ELSIF/COALESCE variant without the first variant’s unknown-table exception and revoke. The second local file is the behavior analogue of the v2 hosted body, but the hosted v2 filename is an alias and the full exact-byte digest is not recorded by the ledger.

### Current effective hosted metadata

Environment: CertiTrack-Staging. Query: `pg_proc`, `pg_get_functiondef`, `pg_get_userbyid`, `proconfig`, `proacl`, and `pg_trigger`/`pg_get_triggerdef`; metadata only.

| Function | Signature / return | Owner | Security | Search path | ACL | Body classification |
|---|---|---|---|---|---|---|
| `public.protect_form014_final` | `protect_form014_final()` → trigger | postgres | INVOKER (`prosecdef=false`) | `pg_catalog, public` | EXECUTE to PUBLIC, postgres, anon, authenticated, service_role | `MATCHES_SECOND_MIGRATION` |
| `public.protect_form014_final_insert` | `protect_form014_final_insert()` → trigger | postgres | INVOKER | `pg_catalog, public` | EXECUTE to PUBLIC, postgres, anon, authenticated, service_role | `PARTIALLY_MATCHES` second insert function |

The active `protect_form014_final` definition uses IF/ELSIF and `COALESCE(NEW, OLD)`. `protect_form014_final_insert` uses IF/ELSIF and returns NEW. Neither active function raises for unknown table names. The current ACL is inconsistent with the first migration’s revocation and matches the second variant’s absence of revocation. This is direct metadata evidence of current definitions and ACL, not inference from migration timestamps.

### Attached triggers

All are `public`, enabled state `O` (origin), row-level BEFORE triggers with no WHEN predicate; `pg_get_triggerdef` showed the following:

| Trigger | Table | Events | Function |
|---|---|---|---|
| `trg_form014_report_final` | `rangkuman_hasil_audit_reports` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_final` | `rangkuman_hasil_audit_groups` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_item_final` | `rangkuman_hasil_audit_items` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_row_final` | `rangkuman_hasil_audit_group_rows` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_final_insert` | `rangkuman_hasil_audit_groups` | INSERT | `protect_form014_final_insert()` |
| `trg_form014_item_final_insert` | `rangkuman_hasil_audit_items` | INSERT | `protect_form014_final_insert()` |
| `trg_form014_group_row_final_insert` | `rangkuman_hasil_audit_group_rows` | INSERT | `protect_form014_final_insert()` |

**Conclusion:** effective code and privileges presently align with the second dispatch variant, not the first. Trigger coverage is verified from catalogs. Trigger function execution behavior was not invoked.

## 8. P1B Migration 1 — Manufacturing Snapshot Backfill Permission

File: `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql`  
SHA-256: `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf`  
Target signature: `public.guard_identity_execution_mutation()` → trigger. Local source replaces the function with a restricted exception for `postgres`/`supabase_admin` changes only to the five snapshot fields (excluding `updated_at` in the guarded comparison), then revokes function RPC access from PUBLIC/anon/authenticated. No table, column, index or trigger is created by this migration itself.

Hosted expected-object check:

| Expected object | Hosted observation | Status |
|---|---|---|
| `public.checklist_manufaktur_items.bagian_snapshot text` nullable | Absent | ABSENT |
| `target_audience_snapshot text` nullable | Absent | ABSENT |
| `nomor_snapshot text` nullable | Absent | ABSENT |
| `klausul_snapshot text` nullable | Absent | ABSENT |
| `item_pemeriksaan_snapshot text` nullable | Absent | ABSENT |
| `public.guard_identity_execution_mutation()` | Present; body does not contain the migration-role snapshot-only exception; ACL excludes anon/authenticated | PRESENT_BUT_DIFFERENT |
| Snapshot-capture trigger | Not present on `checklist_manufaktur_items` | ABSENT |

No business rows were queried, so snapshot backfill outcomes and historical-record assumptions cannot be verified. The migration is absent from the ledger; this does not prove it was never attempted out-of-band. Expected schema effect is not present in the captured metadata.

## 9. P1B Migration 2 — Master Bank Foundation

File: `20261211090000_bank_checklist_foundation.sql`  
SHA-256: `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225`

Static SQL inventory: System bank process/order columns, foreign key, index, category check and policy changes; Manufacturing bank metadata columns and five local snapshot columns, data backfill, `capture_manufacturing_item_snapshot()` and trigger, clone/source-context/completion function replacements; Product template → phase → category → item bank tables, template/process/order constraints/indexes, updated-at triggers, RLS/policies/grants, Product local provenance/snapshot columns and category table, indexes, historical phase/category backfills, `create_product_checklist_from_template(uuid,uuid)` RPC and function/policy grant changes. It includes `UPDATE` backfills for existing Manufacturing and Product working-copy data. This report did not run or inspect row-level outcomes.

### Expected versus hosted object fingerprint

| Area/object | Expected from local SQL | Staging metadata | Status |
|---|---|---|---|
| System `checklist_bank_items.proses_id uuid` + FK to `proses(id) ON DELETE RESTRICT` | Present | Column and FK absent | ABSENT |
| System `checklist_bank_items.urutan_tampil integer NOT NULL DEFAULT 0` | Present | Absent | ABSENT |
| System `checklist_items.urutan_tampil integer NOT NULL DEFAULT 0` | Present | Absent | ABSENT |
| System `kelompok_ipo` General (`Pertanyaan Umum`) CHECK value | Allowed | Hosted CHECK allows only Input, Method, Output, Resource, Analisa Risiko | PRESENT_BUT_DIFFERENT |
| Manufacturing bank `target_audience`, `source_file`, `source_worksheets`, `source_reference` | Present | Absent in current column catalog | ABSENT |
| Five Manufacturing snapshots on `checklist_manufaktur_items` | Present, nullable text | All absent | ABSENT |
| `capture_manufacturing_item_snapshot()` + `trg_capture_manufacturing_item_snapshot` | Present | Function and trigger absent | ABSENT |
| Product bank `checklist_produk_bank_templates` | Template with process FK/status/version | Table absent | ABSENT |
| Product bank `checklist_produk_bank_phases` | Phase with template FK/order | Table absent | ABSENT |
| Product bank `checklist_produk_bank_categories` | Category with phase FK/order | Table absent | ABSENT |
| Product bank `checklist_produk_bank_items` | Item with category FK/order | Table absent | ABSENT |
| Product local `checklist_produk_categories` | Audit-owned category snapshots | Table absent | ABSENT |
| Product source/provenance columns on header/phase/items | Template/phase/item/category links and snapshots | Absent from those current tables | ABSENT |
| `create_product_checklist_from_template(uuid,uuid)` | SECURITY INVOKER clone RPC | Absent | ABSENT |
| Product bank/category policies and grants | Admin policies plus scoped category reads | No bank/category tables, so no policy attachment | ABSENT |

This establishes that the inspected Staging schema is not the complete expected post-migration P1B2 fingerprint. It does not establish row-level backfill status or rule out isolated out-of-band effects elsewhere.

## 10. P1B Migration 3 — Team Responsibilities Trigger Access

File: `20261215100000_fix_team_responsibilities_trigger_record_access.sql`  
SHA-256: `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5`  
Target: `public.validate_team_responsibilities()` → trigger.

Hosted metadata: signature `validate_team_responsibilities()` returns trigger; owner `postgres`; `SECURITY INVOKER`; `search_path=pg_catalog, public`; ACL `postgres` and `service_role` EXECUTE (no PUBLIC/anon/authenticated). Definition branches on `TG_TABLE_NAME='audit_team_masters'` to use `OLD/NEW.id`; otherwise uses `OLD/NEW.team_id`, enforces exactly one leader for active team, and returns NULL. This matches the local migration’s functional behavior. Classification: `MATCHES_LOCAL_MIGRATION`.

Verified enabled `AFTER`, row-level, deferred constraint trigger attachments:

| Trigger | Table | Events | Function |
|---|---|---|---|
| `trg_validate_team_header_responsibilities` | `audit_team_masters` | INSERT, UPDATE | `validate_team_responsibilities()` |
| `trg_validate_team_responsibilities` | `audit_team_master_members` | INSERT, UPDATE, DELETE | `validate_team_responsibilities()` |

P1B3 is absent from the migration ledger, but current function and attachments match its target behavior. This is strong evidence of out-of-ledger or differently versioned application of that specific definition, not evidence of the original deployment mechanism.

## 11. System Schema Fingerprint

Source: Staging `pg_class`, `pg_attribute`, `pg_constraint`, `pg_index`, `pg_policy`, `information_schema`, with prior P2.4.5 catalog findings refreshed for columns/RLS/policies in this review.

| Object | Current fingerprint and impact |
|---|---|
| `checklist_bank_items` | Present, RLS enabled/not forced, 13 columns; `proses_id` absent; `urutan_tampil` absent; `kelompok_ipo` check excludes General; admin-only ALL policy (`is_admin_identity()`). No published revision/source columns. |
| `checklists` | Present, RLS enabled/not forced, 15 columns; `row_id` FK to instruction row `ON DELETE CASCADE`; Admin ALL and lead/assigned auditor SELECT policy. |
| `checklist_items` | Present, RLS enabled/not forced, 15 columns; local UUID `id`; nullable bank FK `ON DELETE SET NULL`; `finding_id` FK `ON DELETE RESTRICT`; no `urutan_tampil`. Admin ALL; assigned auditor SELECT and execution UPDATE policies. |
| `audit_instruction_rows` | Present, RLS enabled/not forced, 23 columns including nullable `proses_id`, `urutan_tampil`, `team_master_id`; process FK `ON DELETE SET NULL`; admin, auditor, manager policies. |
| `proses` | Present, RLS enabled/not forced, 10 columns; Admin write and identity-scoped SELECT policies. |

No hosted General bank stream/category value is currently permitted by the bank CHECK; this is not proof about business row contents. There is no revision/provenance reference in the captured System checklist structures.

Relevant hosted indexes captured from `pg_get_indexdef`: `checklist_bank_items_pkey`, `idx_checklist_bank_items_nav(proses, sub_proses, kelompok_ipo)`; `checklists_pkey`, `idx_checklists_row(row_id)`; `checklist_items_pkey`, `idx_checklist_items_bank_item_id(bank_item_id)`, `idx_checklist_items_checklist(checklist_id)`; `audit_instruction_rows_pkey`, `uq_instruction_rows_kode_audit(kode_audit)`, `idx_audit_instruction_rows_proses_id(proses_id)`, `idx_instruction_rows_instruction(instruction_id)`; `proses_pkey`, `proses_kode_proses_key(kode_proses)`, `idx_proses_diaudit(diaudit_tahun_ini)`.

## 12. Manufacturing Schema Fingerprint

| Object | Current fingerprint |
|---|---|
| `checklist_manufaktur_bank_items` | Present, RLS enabled/not forced; 9 columns; no P1B bank source metadata; Admin ALL plus auditor read through linked assigned audit. |
| `checklist_manufaktur_shift` | Present, RLS enabled/not forced; 19 columns; `row_id` FK to instruction row; Admin ALL, assigned/lead auditor SELECT. |
| `checklist_manufaktur_items` | Present, RLS enabled/not forced; 10 columns; local UUID PK; bank FK `ON DELETE SET NULL`, Finding FK `ON DELETE RESTRICT`; assigned auditor execution UPDATE policy constrained to completed header. |

| Snapshot column | Expected type/nullability/default | Hosted status |
|---|---|---|
| `bagian_snapshot` | text, nullable, no default | ABSENT |
| `target_audience_snapshot` | text, nullable, no default | ABSENT |
| `nomor_snapshot` | text, nullable, no default | ABSENT |
| `klausul_snapshot` | text, nullable, no default | ABSENT |
| `item_pemeriksaan_snapshot` | text, nullable, no default | ABSENT |

`create_manufacturing_checklist_from_row(uuid)` exists; RETURNS uuid, SECURITY INVOKER, owner postgres, `search_path=pg_catalog, public`, EXECUTE for authenticated/service_role. Current body clones active mutable bank rows into local items and does not populate absent snapshot columns. The snapshot capture trigger is absent. No snapshot data was queried. Relevant Manufacturing indexes: bank unique `uq_checklist_manufaktur_bank_bagian_nomor(bagian, nomor)`; item unique `uq_checklist_manufaktur_bank_item(checklist_id, bank_item_id)` plus bank/checklist indexes; shift PK and indexes by `row_id` and `kode_audit`.

## 13. Product Schema Fingerprint

| Object | Existence / hosted metadata |
|---|---|
| `checklist_produk_bank_templates` | ABSENT |
| `checklist_produk_bank_phases` | ABSENT |
| `checklist_produk_bank_categories` | ABSENT |
| `checklist_produk_bank_items` | ABSENT |
| `checklist_produk_categories` | ABSENT |
| `checklist_produk` | Present, RLS enabled/not forced, 12 columns; no template ID/name/version snapshot fields |
| `checklist_produk_fase` | Present, 10 columns; no bank phase ID or P1B snapshot fields |
| `checklist_produk_items` | Present, 15 columns; local UUID PK; phase FK cascade; Finding FK restrict; no bank item/category or category snapshot links |

Expected hierarchy Template → Phase → Category → Item and process mapping cannot be verified in hosted Staging because all four bank tables are absent. No current Product clone RPC exists. There is no hosted RLS policy for absent bank/category tables. Existing local Product execution hierarchy remains intact; this fingerprint does not inspect rows.

## 14. Finding Relationship Fingerprint

| Object / relation | Hosted definition |
|---|---|
| `findings.source_item_id` | UUID column; no FK to any family item table (polymorphic reference) |
| `findings.source_type` | CHECK allows `ChecklistSistem`, `ChecklistProduk`, `ChecklistManufakturShift` |
| `findings` uniqueness | `UNIQUE(source_type, source_item_id)`; Finding PK `id` |
| `checklist_items.finding_id` | FK to `findings(id) ON DELETE RESTRICT` |
| `checklist_manufaktur_items.finding_id` | FK to `findings(id) ON DELETE RESTRICT` |
| `checklist_produk_items.finding_id` | FK to `findings(id) ON DELETE RESTRICT` |
| Local item PKs | Each family has its own local UUID PK; no replacement with Master Bank ID is implied by schema |

Metadata supports preservation of local audit UUIDs and prevents deleting linked Finding rows through the item FK path. It cannot establish that every `source_item_id` currently has a matching local item because that would require forbidden business-row reads. Product indexes captured: each local header/phase/item has its UUID PK and parent-FK index; item Finding index exists. Finding indexes include unique `uq_findings_source(source_type, source_item_id)`, unique QA sequence `(kode_audit, nomor_urut_temuan)`, and indexes for instruction row, auditor, audit code and auditee section.

## 15. RLS Metadata Summary

Every existing runtime table in the inspection set has `relrowsecurity=true`; `relforcerowsecurity=false`. Missing Product Master Bank tables have no relation/policy metadata. Policy command abbreviations were expanded from catalog `polcmd`; role is `authenticated` for every captured policy. `USING`/`WITH CHECK` expressions below are direct `pg_get_expr` results.

| Table | Policy | Command | USING | WITH CHECK |
|---|---|---|---|---|
| `checklist_bank_items` | `admin_all` | ALL | `is_admin_identity()` | `is_admin_identity()` |
| `checklists` | `checklists_admin_all` | ALL | Admin identity | Admin identity |
| `checklists` | `checklists_auditor_read` | SELECT | lead auditor OR access to `row_id` | — |
| `checklist_items` | `checklist_items_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_items` | `checklist_items_auditor_read` | SELECT | lead auditor OR assigned checklist row | — |
| `checklist_items` | `checklist_items_auditor_execute` | UPDATE | AUDITOR and assigned checklist row | assigned checklist row |
| `checklist_manufaktur_bank_items` | `admin_all` | ALL | Admin identity | Admin identity |
| `checklist_manufaktur_bank_items` | `manufacturing_bank_auditor_read` | SELECT | AUDITOR and lead/assigned linked item | — |
| `checklist_manufaktur_shift` | `manufacturing_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_manufaktur_shift` | `manufacturing_auditor_read` | SELECT | lead auditor or assigned `row_id` | — |
| `checklist_manufaktur_items` | `manufacturing_items_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_manufaktur_items` | `manufacturing_items_auditor_read` | SELECT | lead auditor or assigned linked row | — |
| `checklist_manufaktur_items` | `manufacturing_items_auditor_execute` | UPDATE | AUDITOR, completed header and assigned row | completed assigned row |
| `checklist_produk` | `product_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_produk` | `product_auditor_read` | SELECT | lead auditor or assigned `row_id` | — |
| `checklist_produk_fase` | `product_fase_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_produk_fase` | `product_fase_auditor_read` | SELECT | lead auditor or assigned parent checklist | — |
| `checklist_produk_items` | `product_items_admin_all` | ALL | Admin identity | Admin identity |
| `checklist_produk_items` | `product_items_auditor_read` | SELECT | lead auditor or assigned parent checklist | — |
| `checklist_produk_items` | `product_items_auditor_execute` | UPDATE | AUDITOR, completed parent and assigned row | completed assigned row |
| `audit_instruction_rows` | `instruction_rows_admin_all` | ALL | Admin identity | Admin identity |
| `audit_instruction_rows` | `instruction_rows_auditor_read` | SELECT | lead auditor or assigned row | — |
| `audit_instruction_rows` | `instruction_rows_auditor_completion` | UPDATE | AUDITOR and assigned row | assigned row |
| `audit_instruction_rows` | `instruction_rows_manager_read` | SELECT | manager can access row | — |
| `proses` | `proses_admin_write` | ALL | Admin identity | Admin identity |
| `proses` | `proses_scoped_read` | SELECT | `identity_can_access_proses(id)` | — |
| `findings` | `findings_admin_read` | SELECT | Admin identity | — |
| `findings` | `findings_admin_update` | UPDATE | Admin identity | Admin identity |
| `findings` | `findings_auditor_read` | SELECT | lead auditor or assigned instruction row | — |
| `findings` | `findings_auditor_update` | UPDATE | AUDITOR and assigned instruction row | assigned instruction row |

`rangkuman_hasil_audit_*` report tables were also cataloged for Form-014 triggers; their read-policy names are `form014_reports_read`, `form014_groups_read`, `form014_group_rows_read`, and `form014_items_read` for `authenticated`. No policy behavior was runtime-tested. The policies do not prove the approved equal Lead/Assigned Team Editing contract.

The abbreviated policy predicates above summarize the `pg_get_expr` output. Direct catalog results establish these exact simple predicates and policy role bindings: all policies target `authenticated`; Admin ALL policies have `USING` and `WITH CHECK` equal to `is_admin_identity()`; `proses_scoped_read` uses `identity_can_access_proses(id)`; `instruction_rows_manager_read` uses `manager_can_access_instruction_row(id)`; auditor row predicates use `current_auditor_is_lead_auditor()` OR `auditor_can_access_instruction_row(<row id>)`. Nested item policy predicates use `EXISTS` joins through the corresponding local header/phase to the instruction row; Manufacturing/Product execution policies additionally require header status `Selesai`. The full direct policy rows are retained in the catalog evidence summarized by policy name in this section; no runtime policy test was made.

## 16. Evidence and Uncertainty Matrix

| Subject | Local repository evidence | Hosted ledger evidence | Hosted schema evidence | Conclusion | Confidence / gap |
|---|---|---|---|---|---|
| Migration counts | 68 local files, hashes in Appendix A | 66 entries, all statement arrays available/count=1 | Not applicable | Counts revalidated | VERIFIED; full SQL mapping unresolved |
| 14 exact version IDs | Matching local filename versions | Exact IDs present | Does not prove current effect | Version identity matches | VERIFIED_WITH_CONDITIONS; body comparison outstanding |
| 51 differing-version candidates | Names/versions in local inventory | Similar-name entries in ledger | Schema cannot establish body history | Not closed | BLOCKED; per-entry statement-safe comparison required |
| Form-014 migration pair | Two distinct bodies and SHA-256 values | Both hosted entries plus v2 | Active definitions and triggers queried | Current active functions align with second behavior | VERIFIED for function/trigger metadata |
| P1B1 snapshot guard | Local SQL inspected | No migration entry | Function present but body differs; snapshots absent | Intended P1B1 state not evidenced | VERIFIED_WITH_CONDITIONS; out-of-band history unknown |
| P1B2 foundation | Local SQL inspected | No migration entry | Key System/Mfg/Product objects absent | Complete foundation not present | VERIFIED for listed objects; not every database object |
| P1B3 team validator | Local SQL inspected | No migration entry | Current function and two attachments match | Function behavior is present outside matching ledger ID | VERIFIED_WITH_CONDITIONS; source of deployment unknown |
| Finding UUID compatibility | Local family PKs and FK definitions | Not a migration body conclusion | PK/FK metadata confirms local UUIDs and restrictive finding FKs | Structure supports retaining local IDs | VERIFIED metadata; row references not queried |
| RLS | Repository policies/migrations | Not applicable | 30 policies, enabled/not forced flags directly read | RLS exists; no runtime enforcement test | VERIFIED metadata only |
| Safe data access | No source credentials read | SQL tool metadata is available | SQL identity is bypass role | No approved read-only row path established | BLOCKED |

## 17. P2.4.7 Readiness Assessment

| Gate | Status | Evidence |
|---|---|---|
| Migration inventory | VERIFIED_WITH_CONDITIONS | 68 local and 66 hosted entries inventoried; Appendix A plus §5 |
| Migration provenance | BLOCKED | 51 candidates not deterministically body-mapped; exact IDs not body-verified |
| Form-014 | VERIFIED_WITH_CONDITIONS | Active function, ACL and trigger metadata captured; version history not fully mapped |
| P1B migration 1 | PARTIALLY_VERIFIED | Expected columns/trigger absent; guard differs; no row outcomes inspected |
| P1B migration 2 | PARTIALLY_VERIFIED | Core checklist foundation fingerprint captured and absent; not full database-wide object inventory |
| P1B migration 3 | VERIFIED_WITH_CONDITIONS | Function/trigger behavior matches; ledger provenance absent |
| System schema | VERIFIED_WITH_CONDITIONS | Requested tables/columns/constraints/policies captured; revision structures absent |
| Manufacturing schema | VERIFIED_WITH_CONDITIONS | Five snapshots absent; clone path uses mutable bank |
| Product schema | VERIFIED_WITH_CONDITIONS | Product bank hierarchy and clone absent; local hierarchy remains |
| Finding integrity | VERIFIED_WITH_CONDITIONS | FK/PK metadata captured; row-level source references not queried |
| Safe data access | BLOCKED | Only available SQL role is `postgres` with `BYPASSRLS`; business data was not queried |

**Final readiness: BLOCKED.** The migration provenance closure is incomplete, and the independent P2.4.7 safe-data-access gate remains blocked. This phase does not authorize P2.4.7.

## 18. Remaining Blockers

1. Complete one-to-one, statement-order-preserving SQL body comparison for every hosted entry, including embedded-timestamp filename aliases, duplicate names, and the two `create_batch9b_form014` entries. Record exact versus normalized matches, and adjudicate every remaining body difference without ignoring executable clauses.
2. Reconcile local and hosted migration order/dependency edges after body mapping. A matching body does not prove it remains effective.
3. Distinguish migration ledger history from current catalog state and any possible out-of-band changes.
4. Establish a separately approved, non-BYPASSRLS, sufficiently scoped, read-only identity before any P2.4.7 business-data reconciliation. No identity provisioning is part of this task.
5. P1B2 data backfill completion is unverified because business rows were intentionally not queried.

## 19. Recommended Next Steps

1. Conduct a controlled static comparison of all 66 hosted statement arrays with all 68 local files, using a PostgreSQL-aware lexer or parser that preserves statement boundaries, quoted strings, dollar bodies, function configuration, ACL statements and DML semantics. Produce a complete mapping artifact before deployment planning.
2. Review the active Form-014 second-variant behavior and PUBLIC/anon/authenticated execute grants through the normal database governance process; this report does not change them.
3. Reconcile Staging object drift for P1B under an approved migration plan only after provenance and legacy data gates have been met.
4. Keep P2.4.7 blocked until a compliant read-only access path is separately authorized and verified.

## Appendix A — Complete Local Migration Inventory

The table below is copied from the P2.4.6 exact-byte inventory and refreshed for the verified current HEAD. `Ops`, `Objects`, and `Static class` are heuristic inspection aids. The provenance class is conservative and uses the classification rules in §6.

| Original filename | Version ID | Original migration name | Normalized migration name | SHA-256 | Bytes | Ops | Detected objects (truncated) | Static class | SQL statement count | Primary provenance class |
|---|---|---|---|---|---:|---|---|---|---|---|
| `20260804133335_create_audit_module_batch1_tables.sql` | `20260804133335` | `create_audit_module_batch1_tables` | `create_audit_module_batch1_tables` | `15efc940bcaa73f1cc67946db9998a63917dad1503929660789e37218d8e80ba` | 14097 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | seksi, audit_plans, idx_audit_plans_tahun, audit_plan_process, idx_audit_plan_process_plan, audit_plan_seksi_link, idx_audit_plan_seksi_link_process, audit_plan | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260805004742_create_audit_module_batch2_tables.sql` | `20260805004742` | `create_audit_module_batch2_tables` | `create_audit_module_batch2_tables` | `2286f5e212b6da3416cd35d8bde6cd3a84697bf9d690990656929cfac5bbeece` | 13074 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | audit_programs, idx_audit_programs_plan, idx_audit_programs_tahun, audit_program_distribusi, idx_audit_program_distribusi_program, audit_program_risiko, idx_aud | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260805020305_create_proses_master_tables.sql` | `20260805020305` | `create_proses_master_tables` | `create_proses_master_tables` | `1be83cbff089c7a8bcf54bde92647a15bdb2961040e78632a4b8de3829d07e45` | 3899 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | proses, idx_proses_diaudit, proses_seksi, idx_proses_seksi_proses, idx_proses_seksi_seksi, trg_proses_updated | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260805021212_add_peran_and_proses_master_link.sql` | `20260805021212` | `add_peran_and_proses_master_link` | `add_peran_and_proses_master_link` | `7512269d3ffec6d6753a2e171d186f456f2ece76c5770d50ef7e02b69604fd00` | 868 | ALTER, CREATE, DELETE, UPDATE | idx_audit_plan_process_proses_master, audit_plan_process, audit_plan_seksi_link | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260806064832_20260806090000_fix_duplicate_audit_plan_process.sql` | `20260806064832` | `20260806090000_fix_duplicate_audit_plan_process` | `fix_duplicate_audit_plan_process` | `8ad2fc84a748874fa030dd6e18f5b1645a7edd7b5298b3f6afedb6da59439a21` | 2073 | CREATE, DELETE, INSERT | idx_audit_plan_process_plan_master | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260807021908_20260807120000_add_matrix_audit_flags.sql` | `20260807021908` | `20260807120000_add_matrix_audit_flags` | `add_matrix_audit_flags` | `6bf8e937d8e15d3409c0b0ea57d7112ccdfcc64c81fe9c10119f00389cd18380` | 986 | ALTER | audit_plan_seksi_link | additive/definition | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260807031800_20260807030000_create_audit_schedule_scope_tables.sql.sql` | `20260807031800` | `20260807030000_create_audit_schedule_scope_tables.sql` | `create_audit_schedule_scope_tables` | `d25c974bbe0e2aea5907790b37e84452e4ec5ed4158f5b567a9b4e7ff59bb890` | 6231 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | audit_schedules, idx_audit_schedules_plan, idx_audit_schedules_program, idx_audit_schedules_status, audit_scopes, idx_audit_scopes_schedule, idx_audit_scopes_se | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260811012716_20260811000000_create_auditor_and_audit_team_tables.sql.sql` | `20260811012716` | `20260811000000_create_auditor_and_audit_team_tables.sql` | `create_auditor_and_audit_team_tables` | `361dd266643817162a3c32eac61e244cfff058a0c4c45736af95e57a69aae7f5` | 5575 | ALTER, CREATE, DELETE, DROP, INSERT, UPDATE | auditors, idx_auditors_status, idx_auditors_departemen, audit_teams, idx_audit_teams_schedule, idx_audit_teams_lead, update_updated_at, trg_auditors_updated, tr | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260813021007_20260813000000_fix_partial_unique_index_audit_plan_process.sql.sql` | `20260813021007` | `20260813000000_fix_partial_unique_index_audit_plan_process.sql` | `fix_partial_unique_index_audit_plan_process` | `c9446eb18accd1464954efb4006b1cb50b4aa27c24371e8a2105c518947925a8` | 1641 | CREATE, DROP, INSERT | Not detected | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260819090000_stabilize_batch4_batch5a.sql` | `20260819090000` | `stabilize_batch4_batch5a` | `stabilize_batch4_batch5a` | `08aaa6f567c5e6b0b8dfa22d95cde28209d08acd5f4949a7976b1fc02ffcf1f9` | 13657 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, UPDATE | plants, target_models, shifts, audit_instructions, audit_instruction_rows, checklists, checklist_items, idx_instruction_program, idx_instruction_rows_instructio | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260819090100_fix_proses_seksi_select_policy.sql` | `20260819090100` | `fix_proses_seksi_select_policy` | `fix_proses_seksi_select_policy` | `ea8158bc6637bc75eb448d7bca52bd5c18967f98c7d232c85b0fade6f3c5e178` | 307 | CREATE, DROP | Not detected | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260819211000_harden_functions_and_index_foreign_keys.sql` | `20260819211000` | `harden_functions_and_index_foreign_keys` | `harden_functions_and_index_foreign_keys` | `09204bea9206f2773c90fdaf006021683d38b6ca64e8cbad3e8ab00d5f3f0d33` | 998 | ALTER, CREATE | idx_audit_instruction_rows_proses_id, idx_audit_plan_seksi_link_seksi_id, idx_audit_program_distribusi_seksi_id, idx_checklist_items_bank_item_id | additive/definition | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820110000_create_batch5b_product_checklist.sql` | `20260820110000` | `create_batch5b_product_checklist` | `create_batch5b_product_checklist` | `8a4d0d0ad78ccf21431e49749e16fbee3f131b00425a61a3e695dc600e4123c4` | 7642 | ALTER, CREATE, DELETE, INSERT, UPDATE | checklist_produk, checklist_produk_fase, checklist_produk_items, idx_checklist_produk_row_id, idx_checklist_produk_kode_audit, idx_checklist_produk_fase_checkli | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820120000_add_program_step_date_range.sql` | `20260820120000` | `add_program_step_date_range` | `add_program_step_date_range` | `8b998d37a864d5c94d044d7b28a97d3ba8f288df2d0cb1d17c4001bf352aba63` | 727 | ALTER | audit_program_steps | additive/definition | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820130000_create_batch5c_manufacturing_shift_checklist.sql` | `20260820130000` | `create_batch5c_manufacturing_shift_checklist` | `create_batch5c_manufacturing_shift_checklist` | `86d30cfc704fe1b734e8949ae2ee7e44ba0aa6a4f0200d2d7d9768de0ac91189` | 9314 | ALTER, CREATE, DELETE, GRANT, INSERT, UPDATE | checklist_manufaktur_shift, checklist_manufaktur_bank_items, checklist_manufaktur_items, idx_checklist_manufaktur_shift_row_id, idx_checklist_manufaktur_shift_k | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820140000_centralize_checklist_and_team_master.sql` | `20260820140000` | `centralize_checklist_and_team_master` | `centralize_checklist_and_team_master` | `b1f6b0fd8c65a99388c401a9e004e6396788991ba8d1574e9ad0d84c4aab688a` | 16791 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, UPDATE | audit_team_masters, audit_team_master_members, idx_audit_team_master_members_team_id, idx_audit_team_master_members_auditor_id, idx_audit_instruction_rows_team_ | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820160000_scope_team_master_by_annual_plan.sql` | `20260820160000` | `scope_team_master_by_annual_plan` | `scope_team_master_by_annual_plan` | `148d4920e93688f360828f4bc03b4df83c3a357c12fd3b169d5c0d25c5dd7fbd` | 25344 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | idx_audit_team_masters_plan_id, resolve_instruction_plan_id, validate_live_instruction_team, trg_validate_instruction_team_assignment, protect_audit_team_identi | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260820170000_allow_unlocked_team_planning_updates.sql` | `20260820170000` | `allow_unlocked_team_planning_updates` | `allow_unlocked_team_planning_updates` | `594c13935c00cb8e401d60fbd76dd291689eaebe84a9d9fc5c54254317184db3` | 4812 | CREATE, GRANT, INSERT, REVOKE, UPDATE | validate_live_instruction_team | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260821010000_create_batch5d_agenda_internal_audit.sql` | `20260821010000` | `create_batch5d_agenda_internal_audit` | `create_batch5d_agenda_internal_audit` | `911fa7afba20feb729e54c65a4f642b56837900804e8674e232fe3ec8958308c` | 16145 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_agendas, audit_agenda_items, idx_audit_agenda_items_agenda_date_time, set_audit_agendas_updated_at, set_audit_agenda_items_updated_at, validate_audit_agen | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260821130000_add_atomic_agenda_draft_save.sql` | `20260821130000` | `add_atomic_agenda_draft_save` | `add_atomic_agenda_draft_save` | `1528abea1e122a905c3707d2e8eddb4ab09c874bc612481093e5a80f0e8d9a96` | 3315 | CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | save_audit_agenda_draft | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260821150000_create_batch6a_findings_plor.sql` | `20260821150000` | `create_batch6a_findings_plor` | `create_batch6a_findings_plor` | `f93dd2bfcccd6721ec0bc96410f057f01ff7d4fc3b8c3a838cd53801b285cd3b` | 15953 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | findings, idx_findings_instruction_row, idx_findings_kode_audit, idx_findings_auditor, idx_checklist_produk_items_finding, clause_keyword_map, finding_source_co | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260821160000_harden_batch6a_findings_permissions.sql` | `20260821160000` | `harden_batch6a_findings_permissions` | `harden_batch6a_findings_permissions` | `e1d0c255d2df99225d12b557359d54a0bdb37f2a1a27a792f2bb977f208f9ecd` | 1219 | GRANT, REVOKE, UPDATE | Not detected | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260822090000_create_batch6b_audit_execution.sql` | `20260822090000` | `create_batch6b_audit_execution` | `create_batch6b_audit_execution` | `21ffad3f8119eb8aafde746d2c6141a8e0df093736b085d8892d032253d7c5d4` | 14613 | CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_execution_blockers, protect_audit_execution_completion, trg_protect_audit_execution_completion, protect_completed_audit_checklist_source, trg_lock_complet | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260822100000_harden_batch6b_execution_rpc_security.sql` | `20260822100000` | `harden_batch6b_execution_rpc_security` | `harden_batch6b_execution_rpc_security` | `b74cb8309954e037dfc9c91e184b0258859c6c21926b7a3df5e4ebad18e73163` | 1066 | ALTER, GRANT, REVOKE | Not detected | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260822110000_refine_batch6b_checklist_execution_separation.sql` | `20260822110000` | `refine_batch6b_checklist_execution_separation` | `refine_batch6b_checklist_execution_separation` | `6117a4338649dc43e0530f5d3bf31fd2e1da20c3c9adad33df312c6dddd0e1ca` | 8794 | ALTER, CREATE, DROP, GRANT, REVOKE | audit_execution_blockers, checklist_items, checklist_bank_items | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260822120000_align_preparation_ready_execution_guards.sql` | `20260822120000` | `align_preparation_ready_execution_guards` | `align_preparation_ready_execution_guards` | `addbf0751b4344956264c643683050619d531b64a1b04063e9e414c696a40e85` | 6626 | CREATE, DELETE, DROP, INSERT, REVOKE, UPDATE | protect_ready_checklist_produk_header, trg_protect_ready_checklist_produk_header, protect_completed_checklist_produk_item, protect_completed_checklist_manufaktu | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260825155950_create_identity_access_foundation.sql` | `20260825155950` | `create_identity_access_foundation` | `create_identity_access_foundation` | `8806ce54bf33d75ec4427478cbc1c6d2e952a0459936d39bba53b97aed12a3db` | 11791 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | user_profiles, user_auditor_links, section_identity_assignments, idx_section_identity_user, set_user_profiles_updated_at, set_user_auditor_links_updated_at, set | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260825160109_enforce_identity_scoped_audit_access.sql` | `20260825160109` | `enforce_identity_scoped_audit_access` | `enforce_identity_scoped_audit_access` | `e11b4780f74ed44bd04cbea6badfe61a178e3c767a66bab5e31cd5f497926dd8` | 18423 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | admin_all, seksi_scoped_read, seksi_admin_write, proses_scoped_read, proses_admin_write, auditors_admin_all, auditors_scoped_read, instruction_rows_admin_all, i | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260825170649_create_finding_review_workflow.sql` | `20260825170649` | `create_finding_review_workflow` | `create_finding_review_workflow` | `40d8b2436f0d5df872203b0a260a40f54cae8800871784d7bc0e2127aa9ceefa` | 48901 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | validate_team_responsibilities, save_audit_team_master, current_auditor_is_team_leader, finding_review_events, idx_finding_review_events_finding, finding_source | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260825181042_fix_identity_mapping_trigger.sql` | `20260825181042` | `fix_identity_mapping_trigger` | `fix_identity_mapping_trigger` | `330b6a6e9691825555b5b6e76c4ecc10a2e216db6d0ed1e7c469396759d6b6d7` | 1505 | CREATE, REVOKE | validate_identity_mapping | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260825182444_harden_identity_execution_trigger.sql` | `20260825182444` | `harden_identity_execution_trigger` | `harden_identity_execution_trigger` | `43198a9efa7b4f632892b8e25a889f13d9dd76e68ddc2c796b7fb64c00af403b` | 6277 | CREATE, REVOKE | guard_identity_execution_mutation | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260826033534_close_obsolete_finding_notifications.sql` | `20260826033534` | `close_obsolete_finding_notifications` | `close_obsolete_finding_notifications` | `3ee94931a22a36da7993f5d6fa5d98cea45912be32bd42238d0a4f3ada2bff87` | 1536 | CREATE, INSERT, REVOKE, UPDATE | close_obsolete_finding_notifications, trg_close_obsolete_finding_notifications | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260826064707_create_ltp_foundation.sql` | `20260826064707` | `create_ltp_foundation` | `create_ltp_foundation` | `f8e71ca8ed515c3e4139a92ae70e9b7553690e7bd4027f8792e212d409b9b25a` | 12633 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | cars, car_why_analysis, car_actions, car_action_evidence, car_system_revisions, car_workflow_events, idx_cars_seksi_auditee, idx_car_why_analysis_car, idx_car_a | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260826134353_add_ltp_auditee_authoring.sql` | `20260826134353` | `add_ltp_auditee_authoring` | `add_ltp_auditee_authoring` | `7547a29cab3d32a32497ded20af6a32aaac7c420e4d34f6399a24efc0e052d1f` | 15575 | CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | safe_uuid, safe_date, auditee_can_edit_ltp, create_ltp_for_eligible_finding, ltp_evidence_car_id, ltp_evidence_action_id, ltp_evidence_state, ltp_evidence_path_ | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260826140536_fix_ltp_draft_revision_guard.sql` | `20260826140536` | `fix_ltp_draft_revision_guard` | `fix_ltp_draft_revision_guard` | `6d3f600fac479155befde5001eade256eb76b1d1390ea29fd18545bd1906cc17` | 4150 | CREATE, DELETE, DROP, INSERT, UPDATE | save_ltp_auditee_draft | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260827031020_enable_ltp_before_after_evidence.sql` | `20260827031020` | `enable_ltp_before_after_evidence` | `enable_ltp_before_after_evidence` | `e85fbdb25f00582aa46e9f94cd2482bb891f66846982476ba6e6836f4db4ed2b` | 1836 | CREATE, INSERT, UPDATE | ltp_evidence_state, register_ltp_action_evidence | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260827090527_add_ltp_submit_manager_review_foundation.sql` | `20260827090527` | `add_ltp_submit_manager_review_foundation` | `add_ltp_submit_manager_review_foundation` | `525b8689f98be1a2657f7d778e226db4749939282e0734cab8eebce51d0be3c0` | 9827 | CREATE, GRANT, INSERT, REVOKE, UPDATE | section_manager_can_review_ltp, ltp_submit_blockers, submit_ltp_to_manager, get_ltp_context | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260828004515_notify_section_manager_on_ltp_submit.sql` | `20260828004515` | `notify_section_manager_on_ltp_submit` | `notify_section_manager_on_ltp_submit` | `70e83e6156feec36e0f69758803aecaa2778fcb961e524cffb89859750c85c1d` | 3337 | CREATE, GRANT, INSERT, REVOKE, UPDATE | submit_ltp_to_manager | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260828005908_add_ltp_manager_decision.sql` | `20260828005908` | `add_ltp_manager_decision` | `add_ltp_manager_decision` | `a4062e878173d04d1ea95cfc03be392ab3ec81ddf27cdd3e9a5e8efa5121e952` | 13538 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_manager_decision_blockers, manager_decide_ltp, submit_ltp_to_manager, get_ltp_context | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260828055425_add_admin_user_management_and_annual_auditor_access.sql` | `20260828055425` | `add_admin_user_management_and_annual_auditor_access` | `add_admin_user_management_and_annual_auditor_access` | `15f53adb08a90ef3d3bdc3107a95d6fb581f4752ccd8ed4d428493c3a6d2b02d` | 19152 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | user_audit_plan_assignments, idx_user_audit_plan_assignments_user, idx_user_audit_plan_assignments_plan, idx_user_audit_plan_assignments_team, set_user_audit_pl | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING (exact version ID only; body unresolved) |
| `20260830010000_add_ltp_auditor_verification.sql` | `20260830010000` | `add_ltp_auditor_verification` | `add_ltp_auditor_verification` | `5b2dbfa000dfb002db2518f2263b755d2217c8cb718b89ee3c09e43c7ac68a5b` | 10378 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_auditor_verification_blockers, auditor_verify_ltp, get_ltp_context | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260831010000_add_ltp_admin_final_decision.sql` | `20260831010000` | `add_ltp_admin_final_decision` | `add_ltp_admin_final_decision` | `8433c355ddf6c6d6c6a2fde5c8b18b1135f29403c76e3a12a82aae3575d79bdc` | 15788 | CREATE, GRANT, INSERT, REVOKE, UPDATE | ltp_auditor_verification_blockers, auditor_verify_ltp, ltp_admin_decision_blockers, admin_decide_ltp, get_ltp_context | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260831020000_sync_closed_ltp_finding.sql` | `20260831020000` | `sync_closed_ltp_finding` | `sync_closed_ltp_finding` | `dbab53040fbaf5a670ef54defc404897ed9d3627af1769ebea2656f1bb9d5c1a` | 13256 | CREATE, GRANT, INSERT, REVOKE, UPDATE | protect_finding_update, sync_finding_closed_from_ltp, admin_decide_ltp | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260901010000_enable_multiple_ltp_actions.sql` | `20260901010000` | `enable_multiple_ltp_actions` | `enable_multiple_ltp_actions` | `02d848b3caed33fd4c9ab5d18b933c42e9f1bf0acd25fbd84b36cf60d5e2c6a8` | 16207 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | save_ltp_auditee_draft, ltp_submit_blockers, get_ltp_context, car_actions | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260905010000_create_batch8b1_internal_audit_report_foundation.sql` | `20260905010000` | `create_batch8b1_internal_audit_report_foundation` | `create_batch8b1_internal_audit_report_foundation` | `e19918fce10d4dbc886ec570f4b8c2844755d9ca128d110971e4de1af43564f2` | 11260 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_internal_reports, audit_internal_reports_sub_leader_idx, set_audit_internal_reports_updated_at, audit_internal_reports_admin_select, create_internal_audit | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260907150000_create_batch8b2a_section_scoped_reports.sql` | `20260907150000` | `create_batch8b2a_section_scoped_reports` | `create_batch8b2a_section_scoped_reports` | `822c97450d069dce081c0163ebc584721dced8b9dead61650f6ae70bbbdf8b43` | 25109 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | findings_seksi_auditee_idx, audit_internal_reports_seksi_idx, protect_finding_update, protect_completed_audit_plor, assert_complete_plor, save_finding_plor_with | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260911120000_finalize_batch8b2_internal_audit_reports.sql` | `20260911120000` | `finalize_batch8b2_internal_audit_reports` | `finalize_batch8b2_internal_audit_reports` | `566a930ed44bbeb51255dc91bfb50d2022ee4e49b92b681eaf3452ece1ff8c44` | 9251 | ALTER, CREATE, DELETE, GRANT, REVOKE, UPDATE | audit_internal_reports_leader_signatory_idx, save_internal_audit_report_draft, finalize_internal_audit_report, audit_internal_reports | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260914120000_create_batch9a_weakness_analysis.sql` | `20260914120000` | `create_batch9a_weakness_analysis` | `create_batch9a_weakness_analysis` | `57eee2d2c124ad9fc82600a445bebda4218b29f8ef44dce3b8441a144c58220d` | 24657 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | can_manage_weakness_analysis, weakness_analysis_reports, weakness_analysis_report_items, ltp_analysis_classifications, ltp_ai_classification_suggestions, weakne | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260914123000_fix_batch9a_child_immutability_trigger.sql` | `20260914123000` | `fix_batch9a_child_immutability_trigger` | `fix_batch9a_child_immutability_trigger` | `1acc1dc73496325fe9dcc15b2a7fa54371303ddccc42c21902d8309d40581592` | 1369 | CREATE, DELETE, INSERT | protect_weakness_child | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260916021204_scope_form010_audit_type_dates.sql` | `20260916021204` | `scope_form010_audit_type_dates` | `scope_form010_audit_type_dates` | `4d857f3592210af972d303c1b1da34475edcd9f9917a4481738b46e5f864d631` | 20643 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | normalize_weakness_audit_dates, weakness_audit_context, protect_weakness_audit_identity, assert_weakness_draft, populate_weakness_report, create_weakness_analys | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260918094500_snapshot_form010_chart_inputs.sql` | `20260918094500` | `snapshot_form010_chart_inputs` | `snapshot_form010_chart_inputs` | `274fd3781de29b30816db5ce121beef7efd4062c11bf8564caf974db99f6949e` | 8607 | ALTER, CREATE, UPDATE | finalize_weakness_analysis, weakness_analysis_report_items | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260918120000_create_batch9b_form014.sql` | `20260918120000` | `create_batch9b_form014` | `create_batch9b_form014` | `c0c49827a00131be89757af9eafba9de1b75bf4caed2ce0dfb13c0227444fefd` | 25891 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | can_manage_rangkuman_hasil_audit, form014_active_company_lead_auditor, rangkuman_hasil_audit_reports, rangkuman_hasil_audit_groups, rangkuman_hasil_audit_group_ | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | `20260918174500` | `fix_batch9b_form014_final_trigger_dispatch` | `fix_batch9b_form014_final_trigger_dispatch` | `9da882ffd6c176f181ff3fe01cae2f8e78740c29161482af415d184ee0916a65` | 2408 | CREATE, DELETE, REVOKE | protect_form014_final, protect_form014_final_insert | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | BODY_MATCH_WITH_KNOWN_ALIAS |
| `20260918175000_harden_batch9b_form014_lead_resolver.sql` | `20260918175000` | `harden_batch9b_form014_lead_resolver` | `harden_batch9b_form014_lead_resolver` | `35e35995303de58d9c325a2479c8ee97e3dd5e66cd8c82e4893bf2656a1f598d` | 252 | REVOKE | Not detected | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | `20260918175500` | `fix_batch9b_form014_final_trigger_dispatch` | `fix_batch9b_form014_final_trigger_dispatch` | `01c2918d07685d24cc8083027113f096166e85f78d09a12735b2ab2ec1d1808f` | 2026 | CREATE | protect_form014_final, protect_form014_final_insert | additive/definition | NOT DETERMINED (procedural SQL lexer not run) | BODY_MATCH_WITH_KNOWN_ALIAS |
| `20260918181500_harden_batch9b_form014_private_helper.sql` | `20260918181500` | `harden_batch9b_form014_private_helper` | `harden_batch9b_form014_private_helper` | `dcff0f34c4a5a6dfbf3ca861d4c8a80b3dbcaad65c9557eec8c6275bc9288b67` | 295 | REVOKE | Not detected | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260922120000_automate_annual_plan_actual.sql` | `20260922120000` | `automate_annual_plan_actual` | `automate_annual_plan_actual` | `a948ef4315ec43e7bed630fd4c02c9df53aebfd0de99f82260f737b23e2d0928` | 17576 | ALTER, CREATE, DELETE, GRANT, INSERT, REVOKE, UPDATE | audit_plan_actual_override_events, audit_plan_actual_override_events_schedule_idx, audit_plan_actual_override_events_admin_select, reject_annual_actual_event_mu | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260922144500_fix_execution_insert_guard_dispatch.sql` | `20260922144500` | `fix_execution_insert_guard_dispatch` | `fix_execution_insert_guard_dispatch` | `7c2e5780f0edacfb9ad813708fd4791e477e105231154aad8b8866743063d029` | 1855 | CREATE, REVOKE | guard_identity_execution_insert | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260922145500_backfill_annual_plan_actual.sql` | `20260922145500` | `backfill_annual_plan_actual` | `backfill_annual_plan_actual` | `f46d1b96f6e7f4182dbc4688a4682c58d3d7e07bd591ac58c9f027d572001c82` | 1303 | — | Not detected | additive/definition | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260923120000_add_internal_audit_dashboard.sql` | `20260923120000` | `add_internal_audit_dashboard` | `add_internal_audit_dashboard` | `9202a0c936cfe81b9c666d5df9b8be45162b6db058b45b70632ed2775e2c6f72` | 17353 | CREATE, GRANT, REVOKE | dashboard_can_access_instruction_row, get_internal_audit_dashboard | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260923140500_harden_internal_audit_dashboard_helper.sql` | `20260923140500` | `harden_internal_audit_dashboard_helper` | `harden_internal_audit_dashboard_helper` | `55915e2ecf0c17f70b2b21583a05d04d43d23a3399b90bf743b1245571b5f805` | 683 | GRANT, REVOKE | Not detected | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260928080000_add_dashboard_top_clauses.sql` | `20260928080000` | `add_dashboard_top_clauses` | `add_dashboard_top_clauses` | `81bf7dce5c3cf0356593b878db97c6cfb314c1fee0c7542c7ff60133d5d36f36` | 16770 | CREATE, GRANT, REVOKE | get_internal_audit_dashboard | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260928093000_sort_dashboard_top_clauses_numeric.sql` | `20260928093000` | `sort_dashboard_top_clauses_numeric` | `sort_dashboard_top_clauses_numeric` | `d98a2a747d8fd800894193b06d007548432329e5bae5bab2ffe3d5101ae37312` | 16704 | CREATE, GRANT, REVOKE | get_internal_audit_dashboard | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260928120000_add_form003_instruction_print_read_model.sql` | `20260928120000` | `add_form003_instruction_print_read_model` | `add_form003_instruction_print_read_model` | `4f91a3b2ace7e948fbb275c2b5a1b7112380ab41bbe8497627bba1c8d4a311df` | 9505 | CREATE, GRANT, REVOKE | form003_can_access_instruction, get_audit_instruction_print_data | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20260928163000_add_form003_check_completion_date.sql` | `20260928163000` | `add_form003_check_completion_date` | `add_form003_check_completion_date` | `993f066e098ddb7e2f73494883fe1cc0476cbdfec1b72fd890f41e34ce455268` | 9465 | CREATE, GRANT, REVOKE | get_audit_instruction_print_data | corrective | NOT DETERMINED (procedural SQL lexer not run) | AMBIGUOUS_MAPPING |
| `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql` | `20261211085000` | `allow_migration_manufacturing_snapshot_backfill` | `allow_migration_manufacturing_snapshot_backfill` | `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf` | 6637 | CREATE, REVOKE | guard_identity_execution_mutation | corrective | NOT DETERMINED (procedural SQL lexer not run) | LOCAL_ONLY |
| `20261211090000_bank_checklist_foundation.sql` | `20261211090000` | `bank_checklist_foundation` | `bank_checklist_foundation` | `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225` | 31185 | ALTER, CREATE, DELETE, DROP, GRANT, INSERT, REVOKE, UPDATE | idx_checklist_bank_items_proses_id, idx_checklist_bank_items_process_order, idx_checklist_items_checklist_order, checklist_bank_admin_insert, checklist_bank_adm | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | LOCAL_ONLY |
| `20261215100000_fix_team_responsibilities_trigger_record_access.sql` | `20261215100000` | `fix_team_responsibilities_trigger_record_access` | `fix_team_responsibilities_trigger_record_access` | `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5` | 968 | CREATE, DELETE | validate_team_responsibilities | data-transforming | NOT DETERMINED (procedural SQL lexer not run) | LOCAL_ONLY |