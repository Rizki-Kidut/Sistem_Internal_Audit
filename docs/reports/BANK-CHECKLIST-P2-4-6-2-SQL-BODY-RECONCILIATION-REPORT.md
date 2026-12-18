# P2.4.6.2 — SQL Body Reconciliation & Migration Classification Closure

**Repository:** Rizki-Kidut/Sistem_Internal_Audit  
**Environment inspected:** CertiTrack-Staging (metadata only)  
**Inspection date:** 2026-12-17  
**Classification:** Read-only investigation

## 1. Executive summary

The current baseline is unchanged from the prior investigation: branch `feature/bank-checklist-excel-import`, HEAD `c02724f9754c18b3c6344d95dbdf3897bc494a7e`, 68 local migration files, and 66 hosted ledger entries. Tracked working-tree files are clean; previously present untracked investigation reports and `supabase/.temp/` were preserved.

A conservative lexical comparison was completed exhaustively across 4,488 local/hosted body pairs. It found 24 exact byte matches, 65 hosted bodies with normalized-token matches to a local file (including exact pairs), and one hosted body with an executable difference. That one is hosted `20260918110736 create_batch9b_form014`: it adds 17 leading destructive `DROP ... CASCADE` statements to the body otherwise represented by local `20260918120000_create_batch9b_form014.sql`. The difference is identified and classified; its actual deployment effects/data impact are not inferred.

The 68 local classifications reconcile as 8 exact version and body matches, 16 different-version exact body matches, 41 normalized-token matches, and 3 local-only P1B migrations. The hosted classifications reconcile as 65 matched to a local body and one body difference. The hosted Form-014 `_v2` alias maps by body to local Form-014 second variant. No migration is considered applied merely because its content is present in the ledger.

**P2.4.7 remains BLOCKED.** The only available SQL identity is `postgres` with `rolbypassrls=true`. This review used it only for schema/catalog and migration-ledger metadata. No checklist, audit, Finding, or other business rows were queried. A compliant scoped read-only identity is still required before legacy data reconciliation.

## 2. Scope and safety compliance

**VERIFIED FACT.** Read `AGENTS.md`, `PROJECT_PLAN.md`, `PROJECT_STATUS.md`, and the required P2.4.4, P2.4.5, P2.4.6, and P2.4.6.1 reports. Repository/migration files and permitted Staging metadata were inspected. No files were modified until creation of the two requested report artifacts. No migrations or SQL with write effects were executed. No business rows were accessed. No application, migration, config, database, or migration-ledger changes were made.

The SQL role was verified from role/session metadata as `postgres`, `rolbypassrls=true`; the metadata-only boundary was maintained. Production was not inspected.

## 3. Repository state and method

| Item | Current observation | Status |
|---|---|---|
| Branch | `feature/bank-checklist-excel-import` | MATCH |
| HEAD | `c02724f9754c18b3c6344d95dbdf3897bc494a7e` | MATCH |
| Tracked working tree | Clean | MATCH |
| Existing untracked files | Prior reports and `supabase/.temp/`; preserved | MATCH / no action |
| Local migration files | 68 | MATCH |
| Staging ledger entries | 66 | MATCH |
| SQL identity | postgres; BYPASSRLS true | MATCH; metadata only |

No PostgreSQL AST parser, SQL parser package, or SQL formatting utility was available locally. No dependency was installed. A purpose-built conservative lexer was used. It distinguishes single/double-quoted content, escaped quotes, line comments, nested block comments, tagged and untagged dollar quotes, and semicolons outside quoted/dollar-quoted content. It recursively tokenizes executable content within dollar-quoted function/DO bodies for comparison while preserving token order and literal content. All 68 local and 66 hosted inputs lexed without scanner errors.

**Limitation:** this is lexical/token comparison, not PostgreSQL grammar validation or AST equivalence. A normalized token match proves normalized lexical identity under the documented scanner, not semantic equivalence or actual runtime deployment. Statement counts below are lexer-derived top-level statement boundaries; hosted statement-array element count is separately retained.

## 4. Complete local inventory and hosted ledger

The companion CSV is the complete machine-readable manifest: one row per local migration, plus the hosted body-difference row. It preserves original filenames and names, version IDs, normalized names, embedded timestamps where parsed, byte sizes, SHA-256, lexer status/counts, hosted counterpart identity and body hash, classifications, static operation keywords, and public-qualified object references.

| Inventory | Count | Evidence |
|---|---:|---|
| Local migration files | 68 | `supabase/migrations/*.sql` |
| Local files lexed successfully | 68 | Conservative lexer |
| Hosted ledger rows | 66 | Staging `supabase_migrations.schema_migrations` metadata |
| Hosted entries with statement arrays | 66 | Each array had one element |
| Hosted reconstructed bodies lexed successfully | 66 | Same lexer |
| Local-hosted pair comparisons | 4,488 | Exhaustive Cartesian comparison |
| Local parsed top-level statement range | 1–77 | Lexer |
| Hosted parsed top-level statement range | 1–74 | Lexer |

The hosted body reconstruction concatenated each entry's statement elements in original order with a newline separator. Every array contained one element, but array-element count is not represented as SQL statement count. SHA-256 is over this reconstructed body; it should not be compared to local byte hashes as an exact-file assertion unless the exact reconstructed bytes match.

### Migration classification totals

| Local primary classification | Count |
|---|---:|
| EXACT_VERSION_AND_BODY_MATCH | 8 |
| DIFFERENT_VERSION_EXACT_BODY_MATCH | 16 |
| NORMALIZED_BODY_MATCH | 41 |
| LOCAL_ONLY | 3 |
| **Total local** | **68** |

| Hosted primary classification | Count |
|---|---:|
| MATCHED_TO_LOCAL | 65 |
| BODY_DIFFERENCE | 1 |
| **Total hosted** | **66** |

The 41 normalized-token matches comprise six exact-version-ID rows with formatting/comment-level differences and 35 different-version rows. All local rows have a defensible body mapping except the three local-only P1B migrations. One additional hosted body differs from its local candidate and is separately retained as an extra CSV row; it is not forced into an exact/normalized match.

## 5. Deterministic matching and prior differences

All 4,488 pairs were evaluated, not only same-name candidates. Matching precedence was exact reconstructed bytes, then normalized lexical tokens. Names and version IDs were retained as identity evidence/candidate aids and were not accepted as proof of body identity. Duplicate bodies and multiple candidate relationships were checked across the complete set.

No pair is labeled semantically equivalent solely because whitespace/comments normalize away. `NORMALIZED_BODY_MATCH` means normalized-token identity only. The report uses no AST/semantic-equivalence claims.

P2.4.6's historical claim of 55 matches across 60 direct candidates and five differences cannot be reconstructed as five specific pairs from the prior evidence: the earlier report does not provide a complete pair list/method inputs. This review therefore does not guess those five pairs. Instead it rebuilds all candidates and finds one executable body difference under the corrected scanner; all other hosted bodies have an exact or normalized lexical body match. This supersedes the incomplete candidate-level count, without claiming the earlier five were the same pairs.

### Reconciliation of historical counts

| Measure | Historical P2.4.6.1 | Current | Assessment |
|---|---:|---:|---|
| Local files | 68 | 68 | MATCH |
| Hosted entries | 66 | 66 | MATCH |
| Exact version-ID candidates | 14 | 14 | MATCH |
| Same-name/different-version candidates | 51 | 51 | MATCH |
| P1B local-only migrations | 3 | 3 | MATCH |
| Hosted-only migration name | 1 | 1 name alias; its body maps to local second Form-014 variant | Corrected distinction |

## 6. Filename aliases and duplicates

Original identities are preserved in the CSV. Filename normalization only assists discovery; it does not alter the source filename or prove provenance. The following historical forms were checked against full bodies:

| Pattern / local filename | Finding |
|---|---|
| `20260806064832_20260806090000_fix_duplicate_audit_plan_process.sql` | Embedded timestamp retained; body matched against all hosted bodies, not only normalized-name candidate. |
| `20260807021908_20260807120000_add_matrix_audit_flags.sql` | Embedded timestamp retained; full-body comparison performed. |
| `20260807031800_20260807030000_create_audit_schedule_scope_tables.sql.sql` | Repeated suffix retained in original identity; body compared. |
| `20260811012716_20260811000000_create_auditor_and_audit_team_tables.sql.sql` | Repeated suffix and embedded timestamp retained; body compared. |
| `20260813021007_20260813000000_fix_partial_unique_index_audit_plan_process.sql.sql` | Repeated suffix and embedded timestamp retained; body compared. |
| Form-014 duplicate dispatch migrations | Different versions and bodies; see §7. |

For complete per-file hashes, names, hosted identity and result, see the CSV. A same-name match with different body is not treated as a rename-only alias.

## 7. Form-014 duplicate migration analysis

### Source and ledger history

| Evidence category | Identity | Body result |
|---|---|---|
| Local source 1 | `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` | SHA-256 `9da882ffd6c176f181ff3fe01cae2f8e78740c29161482af415d184ee0916a65` |
| Hosted entry 1 | `20260918104838` | Exact reconstructed body match to local source 1 |
| Local source 2 | `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` | SHA-256 `01c2918d07685d24cc8083027113f096166e85f78d09a12735b2ab2ec1d1808f` |
| Hosted entry 2 | `20260918111158 fix_batch9b_form014_final_trigger_dispatch_v2` | Normalized-token body match to local source 2; hosted body hash recorded in P2.4.6.1 as `8b47520033964a3d6c4ab0bbab7cc65357094104922efeee3c2600c17828a47c` |

The two local bodies are materially different:

- First uses CASE dispatch; second uses IF/ELSIF.
- First explicitly raises on an unknown table; second has no equivalent explicit exception.
- First returns OLD for DELETE; second returns `COALESCE(NEW, OLD)`.
- First revokes function EXECUTE from PUBLIC/anon/authenticated; second has no equivalent revoke.

The two hosted entries map to their corresponding distinct local bodies. Timestamp ordering alone was not used to infer supersession.

### Current effective Staging metadata (catalog-only)

`public.protect_form014_final()` returns trigger, owner `postgres`, SECURITY INVOKER, configured `search_path=pg_catalog, public`. Its current definition follows the second variant (IF/ELSIF, COALESCE return, no explicit unknown-table exception). ACL observed: `{=X/postgres,postgres=X/postgres,anon=X/postgres,authenticated=X/postgres,service_role=X/postgres}`; the empty grantee is PUBLIC. Thus PUBLIC, postgres, anon, authenticated, and service_role have EXECUTE in the current ACL. This is current metadata, distinct from either ledger row.

`public.protect_form014_final_insert()` was assessed separately: trigger-return function, SECURITY INVOKER, same search path, owner postgres, with the same observed ACL. Its behavior returns NEW for insert dispatch.

Current enabled BEFORE ROW triggers, all with no WHEN clause, are:

| Trigger | Table | Events | Function |
|---|---|---|---|
| `trg_form014_report_final` | `public.rangkuman_hasil_audit_reports` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_final` | `public.rangkuman_hasil_audit_groups` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_item_final` | `public.rangkuman_hasil_audit_items` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_row_final` | `public.rangkuman_hasil_audit_group_rows` | DELETE, UPDATE | `protect_form014_final()` |
| `trg_form014_group_final_insert` | `public.rangkuman_hasil_audit_groups` | INSERT | `protect_form014_final_insert()` |
| `trg_form014_item_final_insert` | `public.rangkuman_hasil_audit_items` | INSERT | `protect_form014_final_insert()` |
| `trg_form014_group_row_final_insert` | `public.rangkuman_hasil_audit_group_rows` | INSERT | `protect_form014_final_insert()` |

**Conclusion:** source history, hosted ledger bodies, current function definitions, trigger attachments, and current privileges are separate verified facts. The effective delete/update guard matches the second local variant. The current broad execute ACL is a present security concern; it is not proof of which migration set it or of its runtime effects.

### Form-014 hosted body difference

Hosted `20260918110736 create_batch9b_form014` has SHA-256 `c40add2938b2d2b0ae8e6422fba072cc671fa775e3c887976a7820dda2ac3c1c`; local candidate `20260918120000_create_batch9b_form014.sql` has SHA-256 `c0c49827a00131be89757af9eafba9de1b75bf4caed2ce0dfb13c0227444fefd`. The local 38-statement body is present as the suffix of the 55-statement hosted body. Hosted body prepends 17 executable DROP statements, including CASCADE drops of four Form-014 tables and functions. This is an execution-behavior difference, not formatting. Ledger presence proves only the recorded SQL body, not what data existed or what was lost. Treat potential historical Form-014 data impact as HIGH risk requiring separate approved evidence review before any reproduction/deployment decision.

## 8. P1B migration analyses and corrected classification

### P1B1 — guard permission for snapshot backfill

File `20261211085000_allow_migration_manufacturing_snapshot_backfill.sql`, SHA-256 `7e0a5215f468adbfeee1685fc14c2cb0d40a815f524b0e35035a92454daa30cf`.

Direct source inspection verifies that it replaces `public.guard_identity_execution_mutation()` and changes its EXECUTE ACL. It does **not** add the five Manufacturing snapshot columns, install a snapshot capture trigger, or perform a Manufacturing data backfill. Its purpose is the guard-function behavior/permission that permits the later controlled snapshot backfill path. No row-level backfill was executed in this review.

The migration is absent from the Staging ledger. P2.4.6.1 metadata showed expected snapshot-only guard behavior was not present in current guard definition; this supports “intended P1B1 effect not observed,” not proof it was never applied. Current status: `LOCAL_ONLY`; out-of-band application history remains unknown.

### P1B2 — Master Bank foundation

File `20261211090000_bank_checklist_foundation.sql`, SHA-256 `67406004ea841e9e2dc4862cd3f398b3558dee9201116462895bde06e61be225`. This is the migration that introduces the foundation and snapshot/backfill responsibilities previously attributed too broadly to P1B1.

Static source inventory includes:

- System: adds `checklist_bank_items.proses_id`, `urutan_tampil`, FK/indexes and General-group CHECK support; adds local `checklist_items.urutan_tampil` and related constraints/policies.
- Manufacturing: adds bank metadata (`target_audience`, source metadata), five nullable local snapshot fields, snapshot capture function and trigger; updates the manufacturing clone, finding context, and completion blocker functions and grants.
- Product: creates bank template/phase/category/item hierarchy; adds Product category snapshot structure and local phase/item provenance/snapshot fields; adds `create_product_checklist_from_template(uuid,uuid)`; adjusts relevant RLS, triggers, policies, grants, and indexes.
- Migration-time data transformations: three UPDATE statements—System bank process mapping by process name; Manufacturing local item snapshot from bank rows; Product phase snapshot fields from their existing values. No top-level business INSERT or DELETE is issued by the migration. INSERT statements inside function definitions describe future RPC runtime behavior; they are not executed by applying the migration.

Comparison with the previously captured Staging fingerprint found the key P1B2 System columns/constraint absent; Manufacturing snapshot and source metadata absent; Product bank hierarchy and category snapshot structures absent; expected snapshot capture trigger and Product clone RPC absent. This is evidence of significant schema mismatch/absence for inspected objects, not proof that no partial/out-of-band P1B2 operation ever occurred. Backfill completion is not verifiable without business-row inspection and was not checked.

### P1B3 — Team Responsibilities function

File `20261215100000_fix_team_responsibilities_trigger_record_access.sql`, SHA-256 `1372778cac5ceea9898396cd5fc87d850d76d509382b282bdc5fc907376477b5`. It replaces `public.validate_team_responsibilities()`.

Current Staging metadata: same trigger signature and behavior as local P1B3; SECURITY INVOKER; owner postgres; `search_path=pg_catalog, public`; observed EXECUTE ACL postgres and service_role. Deferred constraint trigger attachments are present:
- `trg_validate_team_header_responsibilities` on `audit_team_masters`, AFTER INSERT/UPDATE, ROW, enabled, DEFERRABLE INITIALLY DEFERRED.
- `trg_validate_team_responsibilities` on `audit_team_master_members`, AFTER INSERT/UPDATE/DELETE, ROW, enabled, DEFERRABLE INITIALLY DEFERRED.

This is **current functional equivalence evidence**, not proof of deployment route or provenance: P1B3 is absent by name/version from the ledger.

## 9. Migration dependency and order analysis

A static lexical reference analysis found 298 locally defined public objects, 937 public-qualified object references, 236 inferred cross-migration dependency edges, and 18 unresolved referenced objects. This is a conservative heuristic over qualified SQL tokens—not an AST dependency graph. Dynamic SQL, unqualified identifiers, conditional execution, function-body reachability, and pre-existing hosted objects limit completeness. The full per-migration static operations/object references are in the CSV.

Examples supported by SQL references:

| Migration | Required prior objects/effects | Potential ordering issue |
|---|---|---|
| P1B1 guard update | Existing identity guard and authorization helper objects | Must follow migrations defining those dependencies. |
| P1B2 foundation | Existing System/Mfg/Product audit runtime tables, process mapping and helper functions | Depends on base runtime schema and data shape; includes updates dependent on historical values. |
| P1B3 team trigger fix | Team master/member tables and prior validation function | Function replacement and deferred trigger behavior are ledger-independent in current metadata. |
| Form-014 dispatcher variants | Form-014 tables and trigger function target | Two versions differ in return/error/ACL behavior. |
| Hosted Form-014 create batch | Existing Form-014 objects | Hosted body includes CASCADE drops before recreation; not represented in local candidate. |

Ledger order differs from local filename order for some Form-014 dependencies: hosted helper `20260918105641` maps to local `20260918181500`; hosted lead resolver `20260918110931` maps to local `20260918175000`; hosted dispatch `20260918111158` maps to local `20260918175500`. Body mapping provides stronger lineage than filename chronology. This observation is not by itself proof of a dependency failure. No deployment order is recommended in this static review.

## 10. Evidence and uncertainty matrix

| Subject | Local evidence | Hosted ledger evidence | Hosted schema evidence | Conclusion | Confidence | Remaining gap |
|---|---|---|---|---|---|---|
| Inventory | 68 files, hashes, lexical counts | 66 rows and 66 statement arrays | Not needed for body identity | Complete input inventory | High | Hosted ledger does not prove effective runtime |
| General migration mapping | All 4,488 pairs compared | Body arrays available | N/A | 65 mapped bodies; one body difference | High lexical / not semantic AST | PostgreSQL AST/parser absent |
| Form-014 dispatch | Two distinct local variants/hashes | Each maps to separate ledger body | Effective current function and triggers inspected | Current function follows second; ACL differs as runtime metadata evidence | High | Why/when ACL was established |
| Form-014 create | Local candidate body | Hosted body has 17 additional DROP statements | Current created schema does not establish historical data effects | Executable body mismatch, explicitly mapped | High | Actual historical effect / data state |
| P1B1 | Guard function and ACL only | No ledger row | Guard behavior differs from expected; snapshot cols absent | Intended P1B1 effect not observed | Medium | Out-of-band history |
| P1B2 | Full expected object inventory and 3 updates | No ledger row | Key expected objects absent in prior metadata fingerprint | Major schema mismatch for inspected expected objects | Medium-high | Full latest catalog refresh and no business row/backfill proof |
| P1B3 | Local function hash/body | No ledger row | Function and deferred triggers match current expected behavior | Functional equivalence, provenance unknown | High behavior; low provenance | Deployment pathway |
| P2.4.7 access | No business access attempted | N/A | SQL identity bypasses RLS | Blocked | High | Approved scoped non-BYPASSRLS identity |

## 11. P2.4.7 readiness assessment

| Gate | Status | Basis |
|---|---|---|
| Local inventory | VERIFIED | All 68 files |
| Hosted inventory | VERIFIED | All 66 ledger rows |
| Body comparison | VERIFIED_WITH_CONDITIONS | All pairs tested; lexical scanner, not AST |
| Alias resolution | VERIFIED_WITH_CONDITIONS | Listed aliases full-body compared |
| Duplicate resolution | VERIFIED | Form-014 source/ledger bodies distinguished |
| Body differences | VERIFIED | 17 leading DROP statements adjudicated |
| Form-014 | VERIFIED_WITH_CONDITIONS | Source/ledger/effective metadata separated |
| P1B1 | VERIFIED_WITH_CONDITIONS | Responsibility corrected; no proof of application route |
| P1B2 | PARTIALLY_VERIFIED | Source complete; hosted schema mismatches identified; no data rows |
| P1B3 | VERIFIED_WITH_CONDITIONS | Current function behavior/trigger metadata match; provenance unknown |
| Dependency graph | VERIFIED_WITH_CONDITIONS | Static lexical heuristic only |
| Safe business-data access | BLOCKED | Available identity has BYPASSRLS; no compliant read-only identity |

**Overall: BLOCKED for P2.4.7.** This phase does not grant business-data access. Reconciliation may begin only after an approved, identifiable, least-privilege, RLS-enforced read-only path is available and its scope is documented. Metadata-only availability does not satisfy that gate.

## 12. Risk register

| Severity | Risk | Evidence | Required handling |
|---|---|---|---|
| HIGH | Hosted Form-014 migration body includes destructive CASCADE drops absent from local source | Hosted 18110736 vs local 20260918120000 hashes and 17 leading statements | Separate approved review of deployment history and data impact before any execution decision |
| HIGH | P2.4.7 data access would bypass RLS if current SQL identity were used | Catalog role flag `rolbypassrls=true` | Do not query business data until compliant identity exists |
| HIGH | P1B2 expected foundation absent in previously captured Staging fingerprint | P1B2 columns/tables/functions/triggers not present | Do not infer applied status from missing ledger; refresh metadata before final migration contract |
| MEDIUM | P1B1 and P1B3 missing ledger provenance despite differing current runtime states | Ledger vs function metadata | Record out-of-band/different-route provenance as unknown |
| MEDIUM | Token normalization is not an AST semantic proof | No PostgreSQL parser available | Keep classifications lexical; validate SQL under approved tooling before deployment |
| MEDIUM | Static dependency graph is heuristic | Qualified-token analysis and dynamic SQL limitations | Do not use as an execution plan |

## 13. Remaining blockers and next steps

1. Keep P2.4.7 blocked until a scoped, read-only, non-BYPASSRLS identity is approved and verifiable; do not use service-role or the existing postgres identity for data rows.
2. Preserve this body mapping and the hosted Form-014 body difference as migration provenance evidence; do not “repair” ledger records based only on names.
3. Before a future migration contract, obtain an approved full metadata fingerprint refresh and reconcile the P1B2 object differences against the exact target schema.
4. Have an authorized owner determine the provenance and historical impact of hosted Form-014 18110736's CASCADE drops. This report does not assert that historical rows were present or lost.
5. Treat P1B3 current behavior as function equivalence only; deployment provenance remains unknown.
6. Do not treat normalized text matches or catalog presence as proof of migration execution history.

## 14. Final recommendation

Migration body reconciliation is complete to the limits of available SQL bodies and the conservative lexer: all 66 hosted bodies have an explicit result, all 68 local files are accounted for, and the sole hosted body difference is explained. The lexical evidence closes the former unexplained same-name candidate gap, but does not prove execution semantics, migration application order, or historical data effects.

**P2.4.7 decision: BLOCKED.** The safe data-access gate remains unmet, and P1B2 hosted schema evidence must be refreshed before the eventual implementation contract. The companion CSV is the complete reconciliation manifest.
