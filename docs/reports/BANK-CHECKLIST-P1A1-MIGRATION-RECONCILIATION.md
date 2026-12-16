# P1A.1 — Staging Migration Reconciliation

**Scope:** read-only comparison of root `supabase/migrations/*.sql` with the connected `CertiTrack-Staging` ledger, inspected 2026-12-11 UTC. No migration was applied or repaired; no database data/schema was changed. Production was not accessed.

## Executive decision

**NOT RECONCILED — DO NOT APPLY MIGRATIONS.** The local migration versions and Staging versions are materially different, and SQL content comparison found 42 Staging ledger statements that do not byte-match any local migration file. The ledger has stored `statements`, so this is more than an unavailable-hash limitation. Until each mismatch and the two notable extra Batch 9b variants are explained against authoritative source history, do not run `db push`, migration repair, reset, or apply P1B to Staging.

## 1. Method and verified evidence

- Read `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, and the accepted P0 and P1A reports before comparison.
- Inventoried every root SQL migration file (not the old `project/` snapshot): **65 files**.
- Retrieved the connected `CertiTrack-Staging` migration ledger using Supabase `list_migrations`: **66 entries**, latest remote version `20260928100047` (`add_form003_check_completion_date`).
- Read-only inspection of `supabase_migrations.schema_migrations` verified columns `version`, `statements` (array), `name`, `created_by`, `idempotency_key`, and `rollback` (array). Each of the 66 ledger rows has one stored statement.
- Compared versions exactly, then paired likely counterparts by migration name after removing the filename version prefix, any embedded second timestamp, and `.sql` suffix. This name correlation is diagnostic only; it does not prove equivalence.
- Compared SQL using MD5 of each raw local SQL file against MD5 of the corresponding remote `array_to_string(statements, E';\n')`. Because each remote row has one statement, this compares the stored statement with the local file content, including formatting/newline bytes. Matching digest is evidence of byte identity; a different digest means content differs. MD5 here is a comparison fingerprint, not a security/signature claim.

## 2. Exact version reconciliation

| Exact version comparison | Count | Result |
|---|---:|---|
| Local versions also present remotely, same ledger name | 14 | All names match. Only 8 of these 14 have matching SQL content hashes. |
| Local-only versions | 51 | No Staging ledger row has that exact local version. Many have a same-name remote row at a different version. |
| Remote-only versions | 52 | No local file has that exact remote version. Most have a same-name local file at a different version. |
| Duplicate versions in local root | 0 | All 65 local version prefixes are unique. |
| Duplicate versions in Staging ledger | 0 | All 66 remote versions are unique. |

The 14 exact version-and-name matches are:

`20260825155950 create_identity_access_foundation`; `20260825160109 enforce_identity_scoped_audit_access`; `20260825170649 create_finding_review_workflow`; `20260825181042 fix_identity_mapping_trigger`; `20260825182444 harden_identity_execution_trigger`; `20260826033534 close_obsolete_finding_notifications`; `20260826064707 create_ltp_foundation`; `20260826134353 add_ltp_auditee_authoring`; `20260826140536 fix_ltp_draft_revision_guard`; `20260827031020 enable_ltp_before_after_evidence`; `20260827090527 add_ltp_submit_manager_review_foundation`; `20260828004515 notify_section_manager_on_ltp_submit`; `20260828005908 add_ltp_manager_decision`; `20260828055425 add_admin_user_management_and_annual_auditor_access`.

Despite exact version/name matches, six of these have different SQL content: `20260825155950`, `20260825160109`, `20260826033534`, `20260826134353`, `20260827090527`, and `20260828004515`. Exact version/name is therefore not enough to treat the local file as the applied source.

## 3. Complete local file to remote counterpart comparison

In the final column, `✓ hash` means the remote stored statement exactly matches the local file digest; `different` means same-name counterpart(s) exist, but no counterpart has the local digest. A version listed in the remote column is a name-based candidate, not an assertion that it is the original source. `—` means no same-name ledger entry.

| Local version | Local filename (without directory) | Remote same-name candidate version(s) |
|---|---|---|
| 20260804133335 | `20260804133335_create_audit_module_batch1_tables.sql` | 20260819223104 — different |
| 20260805004742 | `20260805004742_create_audit_module_batch2_tables.sql` | 20260819223133 — different |
| 20260805020305 | `20260805020305_create_proses_master_tables.sql` | 20260819223159 — different |
| 20260805021212 | `20260805021212_add_peran_and_proses_master_link.sql` | 20260819223208 — different |
| 20260806064832 | `20260806064832_20260806090000_fix_duplicate_audit_plan_process.sql` | 20260819223212 — different |
| 20260807021908 | `20260807021908_20260807120000_add_matrix_audit_flags.sql` | 20260819223217 — different |
| 20260807031800 | `20260807031800_20260807030000_create_audit_schedule_scope_tables.sql.sql` | 20260819223225 — different |
| 20260811012716 | `20260811012716_20260811000000_create_auditor_and_audit_team_tables.sql.sql` | 20260819223232 — different |
| 20260813021007 | `20260813021007_20260813000000_fix_partial_unique_index_audit_plan_process.sql.sql` | 20260819223237 — different |
| 20260819090000 | `20260819090000_stabilize_batch4_batch5a.sql` | 20260819223306 — different |
| 20260819090100 | `20260819090100_fix_proses_seksi_select_policy.sql` | 20260819223313 — different |
| 20260819211000 | `20260819211000_harden_functions_and_index_foreign_keys.sql` | 20260819224336 — different |
| 20260820110000 | `20260820110000_create_batch5b_product_checklist.sql` | 20260820112033 — different |
| 20260820120000 | `20260820120000_add_program_step_date_range.sql` | 20260820112041 — different |
| 20260820130000 | `20260820130000_create_batch5c_manufacturing_shift_checklist.sql` | 20260820122613 — different |
| 20260820140000 | `20260820140000_centralize_checklist_and_team_master.sql` | 20260820152717 — different |
| 20260820160000 | `20260820160000_scope_team_master_by_annual_plan.sql` | 20260820170304 — different |
| 20260820170000 | `20260820170000_allow_unlocked_team_planning_updates.sql` | 20260820172004 — different |
| 20260821010000 | `20260821010000_create_batch5d_agenda_internal_audit.sql` | 20260821010528 — different |
| 20260821130000 | `20260821130000_add_atomic_agenda_draft_save.sql` | 20260821060833 — different |
| 20260821150000 | `20260821150000_create_batch6a_findings_plor.sql` | 20260821074725 — different |
| 20260821160000 | `20260821160000_harden_batch6a_findings_permissions.sql` | 20260821081251 — different |
| 20260822090000 | `20260822090000_create_batch6b_audit_execution.sql` | 20260822004154 — ✓ hash |
| 20260822100000 | `20260822100000_harden_batch6b_execution_rpc_security.sql` | 20260822004455 — different |
| 20260822110000 | `20260822110000_refine_batch6b_checklist_execution_separation.sql` | 20260822061814 — different |
| 20260822120000 | `20260822120000_align_preparation_ready_execution_guards.sql` | 20260822085141 — different |
| 20260825155950 | `20260825155950_create_identity_access_foundation.sql` | 20260825155950 — different |
| 20260825160109 | `20260825160109_enforce_identity_scoped_audit_access.sql` | 20260825160109 — different |
| 20260825170649 | `20260825170649_create_finding_review_workflow.sql` | 20260825170649 — ✓ hash |
| 20260825181042 | `20260825181042_fix_identity_mapping_trigger.sql` | 20260825181042 — ✓ hash |
| 20260825182444 | `20260825182444_harden_identity_execution_trigger.sql` | 20260825182444 — ✓ hash |
| 20260826033534 | `20260826033534_close_obsolete_finding_notifications.sql` | 20260826033534 — different |
| 20260826064707 | `20260826064707_create_ltp_foundation.sql` | 20260826064707 — ✓ hash |
| 20260826134353 | `20260826134353_add_ltp_auditee_authoring.sql` | 20260826134353 — different |
| 20260826140536 | `20260826140536_fix_ltp_draft_revision_guard.sql` | 20260826140536 — ✓ hash |
| 20260827031020 | `20260827031020_enable_ltp_before_after_evidence.sql` | 20260827031020 — ✓ hash |
| 20260827090527 | `20260827090527_add_ltp_submit_manager_review_foundation.sql` | 20260827090527 — different |
| 20260828004515 | `20260828004515_notify_section_manager_on_ltp_submit.sql` | 20260828004515 — different |
| 20260828005908 | `20260828005908_add_ltp_manager_decision.sql` | 20260828005908 — ✓ hash |
| 20260828055425 | `20260828055425_add_admin_user_management_and_annual_auditor_access.sql` | 20260828055425 — ✓ hash |
| 20260830010000 | `20260830010000_add_ltp_auditor_verification.sql` | 20260830150924 — ✓ hash |
| 20260831010000 | `20260831010000_add_ltp_admin_final_decision.sql` | 20260831042009 — different |
| 20260831020000 | `20260831020000_sync_closed_ltp_finding.sql` | 20260901004334 — different |
| 20260901010000 | `20260901010000_enable_multiple_ltp_actions.sql` | 20260901061215 — different |
| 20260905010000 | `20260905010000_create_batch8b1_internal_audit_report_foundation.sql` | 20260905041814 — different |
| 20260907150000 | `20260907150000_create_batch8b2a_section_scoped_reports.sql` | 20260908060655 — different |
| 20260911120000 | `20260911120000_finalize_batch8b2_internal_audit_reports.sql` | 20260911042029 — different |
| 20260914120000 | `20260914120000_create_batch9a_weakness_analysis.sql` | 20260914111752 — different |
| 20260914123000 | `20260914123000_fix_batch9a_child_immutability_trigger.sql` | 20260914112139 — different |
| 20260916021204 | `20260916021204_scope_form010_audit_type_dates.sql` | 20260916023952 — ✓ hash |
| 20260918094500 | `20260918094500_snapshot_form010_chart_inputs.sql` | 20260918024528 — ✓ hash |
| 20260918120000 | `20260918120000_create_batch9b_form014.sql` | 20260918103925 — ✓ hash; 20260918110736 — different |
| 20260918174500 | `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | 20260918104838 — ✓ hash |
| 20260918175000 | `20260918175000_harden_batch9b_form014_lead_resolver.sql` | 20260918110931 — different |
| 20260918175500 | `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | 20260918104838 — different (same-name local duplicate; see collision analysis) |
| 20260918181500 | `20260918181500_harden_batch9b_form014_private_helper.sql` | 20260918105641 — ✓ hash |
| 20260922120000 | `20260922120000_automate_annual_plan_actual.sql` | 20260922073144 — ✓ hash |
| 20260922144500 | `20260922144500_fix_execution_insert_guard_dispatch.sql` | 20260922073817 — ✓ hash |
| 20260922145500 | `20260922145500_backfill_annual_plan_actual.sql` | 20260922074139 — ✓ hash |
| 20260923120000 | `20260923120000_add_internal_audit_dashboard.sql` | 20260923072638 — ✓ hash |
| 20260923140500 | `20260923140500_harden_internal_audit_dashboard_helper.sql` | 20260923073719 — ✓ hash |
| 20260928080000 | `20260928080000_add_dashboard_top_clauses.sql` | 20260928015351 — ✓ hash |
| 20260928093000 | `20260928093000_sort_dashboard_top_clauses_numeric.sql` | 20260928022303 — ✓ hash |
| 20260928120000 | `20260928120000_add_form003_instruction_print_read_model.sql` | 20260928072332 — ✓ hash |
| 20260928163000 | `20260928163000_add_form003_check_completion_date.sql` | 20260928100047 — ✓ hash |

## 4. Exact unmatched entries

### Local-only by exact version (51)

The 51 local versions in the comparison table above that have no identical remote version are every local row except the 14 exact-version entries listed in Section 2. Their likely same-name remote candidates are shown in the last column; those name associations are not treated as exact version reconciliation.

### Remote-only by exact version (52)

The 52 remote versions without a same-version local file are every remote candidate version shown in Section 3; the 14 exact-version rows in Section 2 are excluded. Their local name candidates are shown alongside local files in Section 3. Two notable extra Batch 9b variants, in addition to the broader 42 content mismatches, are:

| Remote-only version | Remote name | Finding |
|---|---|---|
| `20260918110736` | `create_batch9b_form014` | Same name as the single local `20260918120000_create_batch9b_form014.sql`, but different statement hash. |
| `20260918111158` | `fix_batch9b_form014_final_trigger_dispatch_v2` | No local file has this name or the remote statement hash. |

## 5. SQL content/hash findings

- **24 of 66** remote stored SQL statements match a local file byte-for-byte by MD5. The matching pairs are marked `✓ hash` in Section 3. These include only 8 of the 14 exact-version matches; the remaining 16 exact content matches use different local and remote versions.
- **42 of 66** remote statements have no byte-identical match among the 65 local files. In the comparison table, these are marked `different`; the remote versions by name make the likely local candidate inspectable.
- Local files for the 14 same-version entries all have the same migration name as the corresponding remote row, but six SQL bodies differ (listed in Section 2). This is a direct warning that same version/name can still represent changed content.
- The remote SQL `statements` payload is available in the Staging migration ledger and was fingerprinted; therefore no assumption about matching basenames was used for the content result. Full DDL was not dumped into this report; the local filename and remote ledger row identify each compared pair. No remote schema change was made.

## 6. Collision and filename anomaly analysis

- No duplicate local 14-digit version prefixes; no duplicate remote versions. There is no exact timestamp collision in either list.
- Two local files share the same migration slug/name but have different version prefixes:
  - `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` — byte-identical to remote `20260918104838 fix_batch9b_form014_final_trigger_dispatch`.
  - `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` — not byte-identical to that remote row; no remote row with matching local SQL hash was found.
- Staging has two `create_batch9b_form014` ledger rows (`20260918103925` and `20260918110736`); only the first matches the single local file by content. These indicate a missing/changed local historical variant that must be sourced from repository history or approved archival source, not recreated by guessing.
- The local `20260918175500` file duplicates the basename of the `20260918174500` file. Neither should be renamed or rewritten as part of this reconciliation. The remote `_v2` row at `20260918111158` is a third distinct content variant whose SQL is not represented by any local file.
- Three local filenames end with `.sql.sql` and contain a second timestamp immediately after the authoritative leading version: `20260807031800_20260807030000_create_audit_schedule_scope_tables.sql.sql`, `20260811012716_20260811000000_create_auditor_and_audit_team_tables.sql.sql`, and `20260813021007_20260813000000_fix_partial_unique_index_audit_plan_process.sql.sql`.
- Two additional filenames contain a second embedded timestamp but only one `.sql`: `20260806064832_20260806090000_fix_duplicate_audit_plan_process.sql` and `20260807021908_20260807120000_add_matrix_audit_flags.sql`. Together with the three `.sql.sql` files above, five local filenames contain an embedded second timestamp. The leading 14 digits are the migration version parsed by Supabase-style filename convention; the embedded date in the name is not a second migration version. These files correlate by slug to remote rows with substantially different ledger versions.
- No parse ambiguity in the leading version prefix was found: all local names start with 14 decimal digits followed by `_`. The unusual embedded versions/suffixes are naming anomalies, not duplicate leading versions.

## 7. Safe workflow for the next additive migration

### Current state

Staging is **not safe for a new migration through the normal repository/CLI workflow**. Local versions do not map to the Staging ledger, the repository has two migration files with the same slug, and 42 applied SQL statements do not match local content. Running `supabase db push` could treat historical local files as unapplied and attempt to replay them; `migration repair` would alter the ledger without resolving SQL provenance. Neither is acceptable.

### Required workflow before P1B application

1. Repository owner identifies the authoritative source for each applied migration: Git history/PR commit, archived migration artifact, or approved deployment record. Build and review a version-to-local-source manifest for all 66 remote rows; recover missing variants rather than infer them from the present-day schema.
2. Reconcile each content mismatch, including local same-version files whose applied statements differ. Determine whether the local file changed after application, whether a different historical copy exists, or whether the remote statement came from a separate deploy artifact. Record local and remote hashes and reviewer approval. Do not rewrite/rename already applied files in this task.
3. After that reconciliation is approved, choose and document one migration authority for the repo and Staging. Ensure the exact new migration SQL is stored both as a root file and in the Staging migration ledger with a documented source hash/version mapping. Do not use `db push` until CLI version parity is restored and independently checked.
4. For an approved controlled Staging apply, review SQL and rollback/data-preservation plan first, use the project’s approved single-migration application path (not a bulk push), then immediately verify the new ledger row, stored statement hash, catalog changes, RLS/grants, and data counts read-only. Record the remote version/name/hash mapping in the migration closeout. Production remains out of scope and must be reconciled separately before any Production apply.

The P1A report documents manual Staging verification and immutable applied migrations, but the current checkout does not establish a reliable local CLI-to-Staging version workflow. Confirm with the owner whether Staging SQL MCP application is the approved single-migration path after the historical source manifest is resolved.

## 8. Manual actions required from the repository owner

1. Confirm the intended Staging project ref is `wlsmqufirefmscjwaoka` and designate a migration authority/maintainer.
2. Recover or identify authoritative applied source for all 42 hash-mismatched rows; especially the duplicate `create_batch9b_form014` migration, both local same-slug trigger files, and remote `fix_batch9b_form014_final_trigger_dispatch_v2`.
3. Explain the six exact-version/name rows whose SQL differs from the local file; verify whether local history was modified after application or the ledger reflects another source artifact.
4. Approve a version/name/hash manifest and a future single migration procedure. Do not run migration repair or rename historical files merely to make the lists line up.
5. Once P1B SQL is prepared, review the exact additive migration and data-preservation plan, then perform a controlled Staging application only after reconciliation is closed. This report did not apply or stage it.

## Final decision

**NOT RECONCILED — DO NOT APPLY MIGRATIONS.** Exact version/name reconciliation alone is inadequate here: only 14 versions overlap, 52 remote versions have no local version, and 42 remote SQL statements lack a byte-identical local source. Resolve the provenance and establish the migration workflow before P1B database changes.
