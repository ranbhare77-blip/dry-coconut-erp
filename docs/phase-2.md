# Phase 2 — Local data foundation

Phase 2 adds the offline SQLite database that every later business module will
use. It deliberately ships **no user-facing business screens**: there are no
customers, products, purchases or sales yet, and no dummy records are inserted
to make the interface look busy.

What it does ship is a verified persistence layer:

- a versioned Drift database with schema **v2**;
- a data-preserving migration from schema v1 to v2;
- a pre-upgrade file backup;
- repository implementations behind pure-Dart contracts in `erp_core`;
- gap-free document numbering per document type and financial year;
- on-device integrity diagnostics in Settings;
- tests that reopen real database files and prove data survives upgrades.

## Packages

| Package | Role in Phase 2 |
| --- | --- |
| `packages/erp_core` | Storage contracts and models: `WorkspaceMetadata`, `StorageDiagnostics`, `DocumentKind`, `DocumentSequence`, `AllocatedDocumentNumber`. |
| `packages/erp_data` | Drift schema, migration strategy, file guard, and SQLite repository implementations. |
| `apps/dry_coconut_erp` | Opens the database during bootstrap, injects repositories with Riverpod and shows read-only diagnostics in Settings. |

`erp_data` is pure Dart (no Flutter). The application is the only place that
knows a concrete database exists; feature code depends on `erp_core` contracts.

Pinned versions:

| Package | Version | Reason |
| --- | --- | --- |
| `drift` / `drift_dev` | 2.31.0 | Latest release compatible with Dart 3.9 / Flutter 3.35.1. |
| `sqlite3` | 2.9.4 | Compatible with Dart 3.9; 3.x requires Dart 3.10. |
| `sqlite3_flutter_libs` | 0.5.42 | Bundles SQLite on Android and Windows. |
| `build_runner` | 2.7.1 | Required by `drift_dev` 2.31. |
| `test` | 1.30.0 | Analyzer-compatible test runner for Dart 3.9. |

## Schema history

| Version | Change |
| --- | --- |
| 1 | `app_metadata`: stable key/value workspace metadata. |
| 2 | `document_sequences`: numbering state per document type and financial year. |

Schema v1 exists only as a migration fixture: no public build ever shipped it.
Keeping the step proves the upgrade path works before real business tables
arrive in Phase 4 and Phase 5.

### `app_metadata`

| Column | Type | Notes |
| --- | --- | --- |
| `key` | `TEXT` | Primary key. |
| `value` | `TEXT` | Stored value. Timestamps are ISO-8601 UTC strings. |
| `updated_at` | `INTEGER` | Unix seconds, matching Drift's `DateTime` storage. |

Keys used now:

- `workspace.installation_id` — a generated v4 UUID, stable for the workspace.
- `workspace.created_at` — first launch.
- `workspace.last_opened_at` — updated on each successful bootstrap.
- `database.last_migration_from`, `database.last_migration_to`,
  `database.last_migration_at` — written when an upgrade runs.

### `document_sequences`

| Column | Type | Notes |
| --- | --- | --- |
| `document_type` | `TEXT` | Stable code from `DocumentKind`; part of the primary key. |
| `financial_year` | `TEXT` | `2026-27` style label; part of the primary key. |
| `prefix` | `TEXT` | Literal prefix such as `PUR/`. |
| `next_number` | `INTEGER` | Next number to issue; defaults to 1. |
| `width` | `INTEGER` | Zero-padding width, 1–12. |
| `updated_at` | `INTEGER` | Unix seconds. |

Allocation uses one atomic statement:

```sql
UPDATE document_sequences
SET next_number = next_number + 1, updated_at = ?
WHERE document_type = ? AND financial_year = ?
RETURNING prefix, width, next_number - 1 AS allocated_number
```

A test issues 40 concurrent allocations and asserts the result contains every
number from 1 to 40 exactly once with no gaps. An existing prefix and width are
never overwritten by a later `ensureSequence` call, so a restart cannot reset a
running invoice series.

## Opening sequence and safety

`DatabaseFileGuard.prepare` runs before Drift opens the file:

1. Create the parent directory when missing.
2. Treat a missing or zero-byte file as a new workspace.
3. Open existing files read-only and inspect `application_id` and
   `user_version`.
4. Refuse files owned by another application, files from a newer schema, and
   unversioned SQLite files that contain user tables.
5. Checkpoint and truncate the WAL so the copied file is a complete snapshot
   even after an unclean shutdown.
6. Before any upgrade, copy the file to `backups/` with a versioned name and
   verify the copy length. The rename is atomic because the copy is written as
   `.tmp` first.
7. Only then does Drift open the file and run migrations.

Durability settings on file databases:

- `journal_mode = WAL`;
- `synchronous = FULL` so committed accounting writes survive power loss;
- `foreign_keys = ON`;
- `busy_timeout = 5000` ms.

SQLite's `application_id` header value is `0x44434552` (`DCER`). Drift's
`beforeOpen` repeats the ownership and newer-schema checks, so a caller that
bypasses the guard still cannot silently adopt a foreign file.

Absolute refusal beats silent data loss: a database from a newer build produces
a typed `StorageFailure` and the startup error screen, not a downgrade attempt.

### Rollback strategy

Forward-only migrations are the production rule. If a release has to be rolled
back:

1. Stop the new build and install the previous build.
2. Locate the automatic backup created before the upgrade:
   `backups/dry_coconut_erp.sqlite-before-v1-to-v2-<utc timestamp>.sqlite`.
3. Replace the live file with that backup while the application is closed.
4. Keep the failed file for diagnosis; do not delete it automatically.

Rollback is intentionally manual. An automatic downgrade would need a reverse
migration for every release, which is more dangerous than restoring a verified
copy. The backup path is logged during bootstrap and recorded in the
`DatabasePreparation` result.

## Diagnostics in Settings

The Settings page now shows a read-only **Local database** card with:

- schema version;
- bundled SQLite version and journal mode;
- database file size;
- installation ID;
- creation and last-opened timestamps;
- quick-check result on open, plus a **Run full integrity check** action.

A quick `PRAGMA quick_check` runs when the screen loads. The button runs
`PRAGMA integrity_check` and `PRAGMA foreign_key_check`. Failures are listed in
red with a retry action. Nothing on the card edits or deletes business data.

## Test coverage

`packages/erp_core` adds 10 storage-domain tests. `packages/erp_data` adds 27
tests across five suites:

| Suite | Proves |
| --- | --- |
| `database_file_guard_test.dart` | New file, empty file, current file, v1 upgrade backup, committed-WAL backup, newer-schema refusal, missing/foreign application IDs, unrelated SQLite file, non-SQLite bytes. |
| `migration_test.dart` | v1 → v2 keeps metadata rows and writes migration markers; real file reopen keeps installation identity and sequence state. |
| `workspace_metadata_repository_test.dart` | Stable UUID creation, timestamps preserved across opens, corrupt timestamp refused. |
| `document_sequence_repository_test.dart` | Formatting, isolation by type/year, no reset, concurrent uniqueness, prefix/width validation. |
| `storage_diagnostics_repository_test.dart` | WAL file diagnostics, full check, foreign-key violation detection, memory database path. |

The application adds a widget test that renders the storage card, verifies the
schema and installation ID, and triggers the full integrity action with a fake
repository. A controller test also runs against a real in-memory Drift database.

## Manual smoke test

1. Install the Phase 2 APK on Android (or run the Windows build).
2. Open **Settings** and confirm the Local database card shows schema `2`,
   `SQLite … · WAL`, a non-zero size and a healthy quick check.
3. Tap **Run full integrity check** and confirm it reports a full pass.
4. Close and reopen the app. The installation ID and created timestamp must be
   unchanged; the last-opened timestamp must be newer.
5. On a staged build only, copy a schema-v1 fixture over the live file and start
   the app. Confirm a backup appears in `backups/` and metadata rows survive.

Do not test upgrades by hand on a real business workspace once Phase 5 ships.
The automated migration tests use fixtures for that reason.

## Known limits

- No business tables yet. Phase 4 adds company and masters; Phase 5 adds
  purchases and sales.
- The installation ID is support metadata, not authentication.
- There is no cloud sync or backup UI yet. The safety backup is local and only
  created before schema upgrades.
- Encryption at rest is not implemented. Android backup is disabled; Windows
  file permissions follow the user profile.
- The generated `app_database.g.dart` file is committed so builds do not require
  code generation. CI regenerates it and fails on any diff.

## Release artifacts

Phase 2 is published as GitHub release
[`v0.2.0-phase2`](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/tag/v0.2.0-phase2):

| Platform | File | SHA-256 |
| --- | --- | --- |
| Android arm64 (recommended) | `DryCoconutERP-Phase2-arm64-v8a.apk` | `cf5c8c1799c41fa897a8ebb506bb21c79a6481799027de9c33274d5a1fba7071` |
| Android 32-bit ARM | `DryCoconutERP-Phase2-armeabi-v7a.apk` | `8420cb45ae9c1d06dadea70ead00e6996ce0c39d75202b3c00613eabc1a09fef` |
| Android x86_64 emulator | `DryCoconutERP-Phase2-x86_64.apk` | `c17c70691cc3747bd45db82f08d2c8b5478586cdc5571ddeb417cf3f03d94d86` |
| Windows x64 | `DryCoconutERP-Phase2-Windows-x64.zip` | `654978ae7ff251dcdffc9349a977a067f2edd83b34184b2172a9617b51535c11` |

Android APKs require Android 7.0 (API 24) or newer and use debug signing for
sideloading. The Windows zip must be extracted as a folder and started with
`dry_coconut_erp.exe`.

## Verification

```bash
./scripts/verify.sh
```

The gate resolves all four packages, checks formatting, regenerates Drift code
and fails on a diff, analyzes every package, and runs all test suites. CI then
builds the Android debug/release APKs and the Windows release bundle on Flutter
3.35.1.
