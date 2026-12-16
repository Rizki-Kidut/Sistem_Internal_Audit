# P1A.2 — Forensic Migration Source Recovery

**Scope:** read-only Git, GitHub PR, and connected CertiTrack-Staging migration-ledger investigation on 2026-12-11 UTC. No schema, ledger, migration file, application source, or package was changed. Production was not accessed.

## Final decision

**FULLY RECOVERED — READY FOR MIGRATION WORKFLOW DESIGN.** The Staging ledger’s complete ordered SQL arrays and available metadata were retrieved and preserved in `migration-provenance-manifest.csv`. All 66 entries have a recovered remote SQL artifact and a comparison classification. For 65 entries, a Git-history source is exact, formatting-equivalent, or comment-only equivalent. One Staging-only Batch 9b reconciliation statement has no Git source commit; its exact SQL is preserved from the remote ledger, and PR #29 documents its purpose as reconciling the pre-existing empty/untracked Batch 9b state. Keep that row flagged for owner review in any workflow design. This decision means provenance is sufficiently recovered to design a controlled migration process; it does not authorize applying a migration.

## 1. Evidence sources inspected

- Root Git checkout: `main` at `aee16c08a935ed04188f142dee4a4b7d2fa516ba`, tracking `origin/main`. The workspace also has six other remote-tracking branches visible (seven branch refs including `main`); `git tag --list` returned no tags. Git history for `supabase/migrations/` was inspected across all available refs: 93 migration-file revisions were examined.
- The requested P0 path `docs/reports/BANK-CHECKLIST-P0-REPORT.md` is not present in this checkout. The accepted report present and read was `docs/reports/BANK-CHECKLIST-IMPORT-P0-REPORT.md`.
- Staging migration ledger: `supabase_migrations.schema_migrations` read-only rows and its `statements`, `rollback`, `created_by`, and `idempotency_key` columns. All 66 ordered rows and full statement arrays were retrieved. All rows have one statement; rollback is null on all; idempotency key is null on all; `created_by` is present on all. The full ordered statement arrays, rollback values, actor/idempotency metadata, fingerprints, and Git mapping are included in the CSV manifest.
- GitHub PR history was accessible through the repository connector. Relevant evidence: [PR #29 — FORM-014 implementation and Staging verification](https://github.com/Rizki-Kidut/Sistem_Internal_Audit/pull/29), which lists the six Batch 9b ledger entries and says the pre-existing empty/untracked Batch 9b schema was reconciled to the PR implementation. PR #29 also notes the established MCP application workflow produces repository-versus-Staging timestamp drift. Its body does not contain the second reconciliation SQL source file.
- Migration alignment commits were found in Git history: `4e4ae81f7670460b25bfa1805fefb464c9b90841` (Batch 7 file renames), `ffaad76ee6d6b2790b6df82ef16a29d075273d61` (notification migration rename), and `ce3499eb353fe315652cb52bc2cc05cceb874c79` (LTP foundation rename). These explain many remote/local version differences; rename alignment did not establish statement equality by itself.
- [PR #9](https://github.com/Rizki-Kidut/Sistem_Internal_Audit/pull/9) records the Batch 7 files as filename-aligned with Staging; [PR #10](https://github.com/Rizki-Kidut/Sistem_Internal_Audit/pull/10) explicitly says its LTP foundation SQL blob was unchanged during filename alignment. This forensic content check refines those operational notes: version/name alignment is confirmed in history, while comparison classes in the manifest determine byte, formatting, comment, and SQL-content equivalence for every ledger row.
- The P1A.1 finding of 65 local files and 66 remote rows is confirmed. There are 14 exact local/remote version overlaps; this report uses content and Git history rather than treating versions or names as equivalence evidence.

## 2. Improved comparison method and results

Each remote `statements` array was retained in original order. Every entry has one statement, so comparison used that exact stored SQL text. Local candidates came from current files and every reachable Git revision of migration files. The manifest fingerprints are SHA-256; MD5 was used only to cross-check the earlier P1A.1 comparisons.

Comparison used these rules:

- `EXACT_MATCH`: identical SQL bytes.
- `FORMAT_ONLY_DIFFERENCE`: token streams including comments match; only whitespace, line endings, or trailing whitespace differ.
- `SEMANTICALLY_EQUIVALENT`: executable token streams match and only comment tokens differ. Comments were retained and compared separately; they were not silently stripped from the evidence.
- `SEMANTICALLY_DIFFERENT`: a meaningful SQL token change is identified, with direct DDL evidence.
- All other outcomes would be marked `NEEDS_MANUAL_REVIEW` or `SOURCE_NOT_RECOVERED`; none remain unclassified. The one meaningful difference is called out in Section 4.

The lexical comparison preserves single-quoted literals, quoted identifiers, unquoted identifier identity (case-folded as PostgreSQL does), punctuation/operators, statement/token order, and code inside dollar-quoted function/DO bodies. Function bodies were tokenized internally, not discarded. This is a careful token comparison, not a PostgreSQL AST proof or execution test; the one semantically different statement is identified directly from its `DROP ... CASCADE` operations. No statement-array ordering differences were found because every remote entry contains exactly one array element; command ordering inside each script was preserved by token sequence comparison.

| Classification | Count | Meaning |
|---|---:|---|
| `EXACT_MATCH` | 24 | Byte-identical local Git source found. |
| `FORMAT_ONLY_DIFFERENCE` | 23 | SQL tokens including comments are identical; whitespace/line formatting differs. |
| `SEMANTICALLY_EQUIVALENT` | 18 | Executable tokens, including function-body tokens, are identical; comment text differs. |
| `SEMANTICALLY_DIFFERENT` | 1 | Batch 9b reconciliation statement contains destructive drop/recreate operations absent from the local source. |
| **Total Staging ledger rows** | **66** | Every row classified and represented in the CSV. |

Of the 42 rows that did not byte-match a current local file in P1A.1, Git history recovered 41 source equivalents (23 format-only and 18 comment-only equivalent). The remaining row is the additional Batch 9b reconciliation SQL: its remote source artifact is fully preserved, but it has no Git source commit.

## 3. Git source recovery and migration-history interpretation

- For the 65 local migration files, all leading 14-digit prefixes are unique. The repository has no migration version collision. The earlier `.sql.sql` and embedded timestamp anomalies remain naming issues but did not prevent matching each relevant SQL source by content/name/history.
- Version drift was introduced by explicit history-alignment commits and by the established Staging MCP deployment path, as also recorded in PR #29. Remote versions are therefore not reliably derivable from present local filename timestamps. The manifest records both identifiers without rewriting either.
- The six P1A.1 same-version/name SQL hash mismatches are now explained: three compare as formatting-only (`20260826033534`, `20260826134353`, `20260827090527`) and three as comment-only semantic equivalents (`20260825155950`, `20260825160109`, `20260828004515`). They do not contain changed executable tokens.
- Historical Batch 9b sources recovered:
  - `20260918103925 create_batch9b_form014` is byte-identical to local `20260918120000_create_batch9b_form014.sql` at commit `ae9480c467f6e777e70ba46adf15c68fb16123`.
  - `20260918104838 fix_batch9b_form014_final_trigger_dispatch` is byte-identical to local `20260918174500_fix_batch9b_form014_final_trigger_dispatch.sql` at the same commit.
  - `20260918105641 harden_batch9b_form014_private_helper` is byte-identical to local `20260918181500_harden_batch9b_form014_private_helper.sql` at the same commit.
  - `20260918110931 harden_batch9b_form014_lead_resolver` is token-equivalent except comments to local `20260918175000_harden_batch9b_form014_lead_resolver.sql` at the same commit.
  - `20260918111158 fix_batch9b_form014_final_trigger_dispatch_v2` is token-equivalent except comments to local `20260918175500_fix_batch9b_form014_final_trigger_dispatch.sql` at the same commit. The first local trigger file (`20260918174500`) is a different earlier content revision and maps to the first trigger ledger row. The second local file maps to the remote `_v2` row; the duplicate slug is intentional historical revision evidence, not a version-prefix collision.
  - `20260918110736 create_batch9b_form014` has no byte- or token-equivalent Git migration source. Its exact full SQL array is preserved in the manifest. The first remote commands are `DROP TABLE IF EXISTS ... CASCADE` for the four Batch 9b tables and `DROP FUNCTION IF EXISTS ... CASCADE` for the report functions, followed by recreation. This is materially different and destructive relative to the local create-only migration. PR #29 calls this the Staging reconciliation migration and says the existing schema state was empty/untracked; the PR does not provide a checked-in source commit for this exact SQL. The remote stored statement is therefore the authoritative recovered artifact; `source_commit_sha` is blank for this row.

No Git commit was inferred from current schema state. No missing SQL was reconstructed from the live schema.

## 4. Batch 9b variant assessment

The variants are separate revisions and must remain separate in the provenance record:

| Remote version/name | Local or remote source | Assessment |
|---|---|---|
| `20260918103925 create_batch9b_form014` | Local migration at commit `ae9480c...` | Exact source recovery. |
| `20260918104838 fix_batch9b_form014_final_trigger_dispatch` | Local `...174500...` at commit `ae9480c...` | Exact source recovery. |
| `20260918105641 harden_batch9b_form014_private_helper` | Local `...181500...` at commit `ae9480c...` | Exact source recovery. |
| `20260918110736 create_batch9b_form014` | Staging `statements` array in the ledger; no matching Git source commit | Different reconciliation revision; SQL recovered remotely and archived in CSV. Its destructive drop/recreate intent is consistent with PR #29's description of reconciling an empty/untracked Staging state, but its original generated/deployed file remains absent from Git. |
| `20260918110931 harden_batch9b_form014_lead_resolver` | Local `...18175000...` at commit `ae9480c...` | Executable tokens match; comment differences only. |
| `20260918111158 fix_batch9b_form014_final_trigger_dispatch_v2` | Local `...18175500...` at commit `ae9480c...` | Executable tokens match; comment differences only. |

The local two-file duplicate trigger slug is not ambiguous after content comparison: first file → first remote trigger revision; second file → `_v2`. Neither local file is renamed or changed by this report.

## 5. Provenance manifest and ledger metadata

`migration-provenance-manifest.csv` has one row per remote version and includes the requested fields plus the full `remote_statements_json` and `remote_rollback_json` arrays, their SHA-256 fingerprints, statement/rollback counts, `remote_created_by`, `remote_idempotency_key`, the closest local candidate where relevant, source commit, evidence, and review status. The JSON statement array is stored as one correctly quoted CSV cell, preserving the returned element order and full SQL text. All 66 rows have one statement, null rollback, and null idempotency key; the ledger's `created_by` value is retained in each row.

Fingerprint definitions are explicit in the manifest headers/evidence: local file SHA-256 is over raw Git blob bytes; `remote_statement_fingerprint_sha256` is over the ordered statement strings joined with `;\n` (each row currently has one statement); rollback fingerprint is SHA-256 over compact JSON serialization of the returned rollback array/null. This permits independent verification without depending on the report prose.

The remote Batch 9b reconciliation SQL is therefore not lost: the Git commit is absent, but the deployed statement and metadata are preserved in the manifest. The manifest also retains every other remote SQL statement, including the portions whose current local file was changed only for formatting or comments.

## 6. Migration authority and safe workflow design

Recommended authority split:

1. **For past Staging applications:** the immutable Staging ledger statement array is the authority for what was recorded/applied; the Git commit/file and content fingerprint in the manifest establish the local source relationship. For the one Batch 9b reconciliation entry, the archived remote array is the only recovered SQL source; do not synthesize or rewrite a historical migration file to pretend otherwise.
2. **For future changes:** the reviewed root `supabase/migrations/<unique-version>_<name>.sql` file is the canonical authoring artifact. Before application, freeze its SHA-256 in review. Use one owner-approved single-migration path (PR #29 documents the established Supabase MCP application path) and capture the returned Staging version/name, full statement array, rollback metadata and SHA-256 into the manifest/closeout. Never treat a generated remote timestamp as the local filename version.
3. Do not use `supabase db push` until the owner separately establishes and validates CLI version parity; P1A.1 showed the local and remote version sequences are not currently aligned. Do not use migration repair as a mapping shortcut. Preserve previous ledger records unchanged.
4. Verify the Staging schema and function/policy state after an approved migration, then update the migration provenance record. Reconcile Production independently before any Production work; this task did not inspect it.

## 7. Remaining owner review

- Confirm and retain the rationale/evidence for the one-off Batch 9b reconciliation statement: PR #29 supports that it reconciled an empty/untracked Staging schema, while the exact SQL originated outside the available Git commits. The exact deployed statement is preserved in the CSV.
- Approve the single-migration authoring/application/ledger-mapping workflow before P1B migration planning progresses to execution.
- Keep the distinction between this recovered Staging history and any Production migration history. No Production conclusion is implied.

No application or migration implementation was started. No remote state was changed.
