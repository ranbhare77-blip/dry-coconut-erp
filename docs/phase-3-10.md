# Phase 3–10 delivery (v1.0.0)

The complete Dry Coconut Trading ERP shipped as **v1.0.0** (tag `v1.0.0`,
commit `bab6d7c`). Phases 1 and 2 delivered the shell and the local SQLite
foundation; this document covers everything delivered afterwards.

## Phase map

| Phase | Scope | Delivered behaviour |
| --- | --- | --- |
| 3 | Identity, roles, approvals | Owner setup, PIN sign-in (salted PBKDF2-HMAC-SHA256, 5-attempt / 2-minute lockout), owner/accountant/staff roles with permission gates, approvals queue for documents and vouchers. |
| 4 | Company and masters | Company profile (legal name, GSTIN, address, bank), customers/suppliers, products with GST rates and per-unit rates, warehouses. |
| 5 | Purchases, sales, returns | Trading documents with lines; KG, pieces and bags recorded independently per line; drafts carry no number; numbers are allocated only on approval. Reversals post reversing entries instead of deleting history. |
| 6 | Inventory | Perpetual weighted-average-cost stock, stock movements per warehouse, low-stock views, stock adjustments through documents/movements. |
| 7 | Cash, bank, payments, expenses, GST | Unified vouchers (receipt/payment/expense) against treasury cash/bank accounts, voucher allocations, GST reporting with input/output tax. |
| 8 | Accounting | Chart of accounts (24 seeded accounts plus user accounts), balanced journal entries, account ledgers, opening balances against Opening Balance Equity. |
| 9 | Financial reports | Trial balance, trading account, profit & loss, balance sheet, outstanding invoices, financial-year control (1 Apr – 31 Mar) with close/reopen. |
| 10 | Audit, backup, reports hub | SHA-256 hash-chained audit log with chain verification, verified SQLite backup/restore (integrity check + application-id verification, safety backup before restore), reports hub and bilingual UI throughout. |

## Accounting rules

- Money is integer paise everywhere; GST rates are basis points.
- Owner posts documents/vouchers immediately; accountant/staff submissions
  stay `pendingApproval` until approved. Document/voucher numbers are
  allocated at approval time only, so drafts never consume a number.
- Approving a document posts its journal and stock movements in one
  transaction. Cancelling or returning a posted document posts reversing
  journals and opposite stock movements; posted history is never deleted.
- Inventory uses weighted average cost. KG, pieces and bags are independent
  quantities; no kg-to-piece conversion is ever assumed.

## Schema v3 and migrations

Schema **v3** (`ErpDatabaseSchema.currentVersion = 3`,
`application_id = 0x44434552`) adds the Phase 3–10 tables: users, audit logs,
company profiles, parties, products, warehouses, documents and lines, stock
movements, accounts, journal entries/lines, vouchers and allocations, and
financial years.

- **v1 → v2** (Phase 2): creates document sequences; preserves all rows.
- **v2 → v3**: creates the new tables and indexes only. No existing table is
  dropped or rewritten, so workspace metadata and sequences survive intact.
- Recognised migrations are recorded in `app_metadata`
  (`database.last_migration_from/to`).
- Before any upgrade, the file guard writes and length-verifies a copy of the
  live database in `backups/` (WAL checkpoint + `VACUUM INTO`), then verifies
  integrity and the ERP application id before Drift migrates.

All of this is covered by `migration_test.dart` and
`database_file_guard_test.dart` in `packages/erp_data` (27 tests) plus the
application widget tests.

## Upgrade and rollback

Upgrade path for an existing Phase 1/2 install:

1. Open the old build and use **Backup & restore → Create backup**.
2. Install v1.0.0 over it (same signing key, so Android keeps the data).
3. First launch migrates the database in place after taking the automatic
   pre-upgrade copy in `backups/`.

Rollback strategy (unchanged from Phase 2, see `docs/phase-2.md`):

1. Create a backup in the current build first if the app still opens.
2. Close the app completely.
3. Replace the live `dry_coconut_erp.sqlite` with the pre-upgrade copy from
   `backups/` (or a backup created in the app).
4. Reinstall/open the previous build; it reads its own schema version.

Rollback is intentionally manual: an automatic downgrade could silently
discard Phase 3–10 records (users, documents, journals). Restoring a backup
from inside the app always writes a fresh safety backup before swapping files.

## Verification

CI run `48286725991` on commit `bab6d7c` passed:

- `dart format` check, Drift code regeneration with no diff;
- `dart analyze` / `flutter analyze` for core, data, UI and app packages;
- `dart test` (core, data) and `flutter test` (UI, app);
- Android debug + split release APK builds;
- Windows release build.

Release assets and SHA-256 checksums are attached to the
[v1.0.0 GitHub release](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/tag/v1.0.0).
