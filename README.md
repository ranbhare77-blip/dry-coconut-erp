# Dry Coconut ERP

<img src="apps/dry_coconut_erp/assets/images/brand_icon_512.png" width="92" alt="Dry Coconut ERP brand mark" />

An offline-first trading and accounting workspace for a dry coconut wholesale
business, built as one adaptive Flutter application for **Windows** and
**Android**.

**Current delivery: Phase 2 — Local data foundation.** Phase 1 built the
architecture, design system, bilingual shell and domain primitives. Phase 2
adds the versioned SQLite database, data-preserving migrations, repository
implementations and on-device integrity diagnostics. Business modules are not
pretended: every financial figure stays blank until the transactional phases
are delivered.

[![Verification](https://github.com/ranbhare77-blip/dry-coconut-erp/actions/workflows/verification.yml/badge.svg)](https://github.com/ranbhare77-blip/dry-coconut-erp/actions/workflows/verification.yml)

## Why this shape

Dry coconut trading does not use one universal unit conversion. The same
business buys and sells in **kilograms**, **pieces** and **bags**, and the
kilogram-to-piece ratio changes with grade, lot and packing. The application
therefore treats each unit as its own recorded quantity. No fixed conversion is
assumed anywhere.

Three other rules are fixed from the start:

- Money is stored and computed as **integer paise**, never floating point.
- Every financial module ships with migrations, validation, tests and permission
  checks before it is marked available.
- Business data lives on the device. The app works without a network and never
  fabricates records to fill a screen.

## What Phase 2 delivers

- A **pure Dart `erp_data` package** built on Drift 2.31 and SQLite, with the
  schema isolated from application code.
- Versioned schema **v2**: workspace metadata plus financial-year document
  sequences.
- A tested **schema v1 → v2 migration** that preserves every existing row and
  records the upgrade in the database.
- A **pre-upgrade file backup** written and length-verified in `backups/` before
  Drift runs any migration.
- A **file guard** that refuses foreign SQLite files, unversioned files with user
  tables, and databases created by a newer app build.
- WAL journaling, `synchronous = FULL`, foreign keys and a busy timeout for
  durable local accounting writes.
- **Atomic, gap-free document numbering** per document type and financial year,
  proven by concurrent allocation tests.
- Stable workspace identity (installation UUID, created and last-opened times)
  stored in SQLite.
- A read-only **Local database** card in Settings with schema version, SQLite
  version, journal mode, file size, installation ID and a full integrity check
  in English and Marathi.
- 37 new persistence and domain tests, plus a widget test for the storage card.

Phase 2 deliberately has **no customer, product, purchase or sales screens**.
Those are Phase 4 and Phase 5. The database currently stores only the
foundation needed to build them safely.

Phase 1 remains delivered: the three-package monorepo, premium white / charcoal
/ orange theme, adaptive Windows/Android shell, English and Marathi interfaces,
searchable 30-module catalogue, command palette, startup error screen, and
tested money, GST, GSTIN, financial-year and permission primitives.

## Download Phase 2

- **Android arm64 APK (recommended):**
  [DryCoconutERP-Phase2-arm64-v8a.apk](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/download/v0.2.0-phase2/DryCoconutERP-Phase2-arm64-v8a.apk)
- **All APKs, checksums and Windows zip:**
  [Phase 2 release](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/tag/v0.2.0-phase2)

Requires Android 7.0 or newer. The release is debug-signed for direct
sideloading, not Play Store distribution.

## Quick start

### Requirements

| Tool | Version |
| --- | --- |
| Flutter | **3.35.1** (stable) |
| Dart | **3.9** (bundled with Flutter) |
| Windows build host | Windows 10/11 + Visual Studio 2022 with “Desktop development with C++” |
| Android build host | Android SDK, platform 36, JDK 17 |
| Linux test host | SQLite development library (`libsqlite3-dev`) for `erp_data` tests |
| Git | any recent version |

```bash
git clone https://github.com/ranbhare77-blip/dry-coconut-erp.git
cd dry-coconut-erp/apps/dry_coconut_erp
flutter --version          # confirm 3.35.1
flutter pub get
```

The repository also contains `.fvmrc` for [FVM](https://fvm.app) users:

```bash
fvm install
fvm flutter pub get
```

### Run on Windows

```powershell
cd apps\dry_coconut_erp
flutter run -d windows
```

Or from the repository root:

```powershell
.\scripts\run_windows.ps1
```

### Run on Android

Connect a device or start an emulator, then:

```bash
cd apps/dry_coconut_erp
flutter devices
flutter run -d <device-id>
```

Or from the repository root:

```bash
./scripts/run_android.sh
./scripts/run_android.sh emulator-5554
```

## Tests and analysis

Run the full Phase 2 gate:

```bash
./scripts/verify.sh
```

The same steps run individually:

```bash
# Pure Dart domain
cd packages/erp_core
dart pub get
dart analyze
dart test

# SQLite persistence
cd ../erp_data
dart pub get
dart run build_runner build --delete-conflicting-outputs
dart analyze
dart test        # needs libsqlite3 on Linux

# Shared design system
cd ../erp_ui
flutter pub get
flutter analyze
flutter test

# Application
cd ../../apps/dry_coconut_erp
flutter pub get
flutter analyze
flutter test
```

On Linux, install the SQLite development library once:

```bash
sudo apt-get install libsqlite3-dev
```

CI runs those gates on Flutter 3.35.1, regenerates Drift code and fails on any
diff, then builds:

```bash
flutter build apk --debug
flutter build apk --release --split-per-abi
flutter build windows --release
```

## Build artifacts

```bash
cd apps/dry_coconut_erp

# Windows release folder
flutter build windows --release
# build/windows/x64/runner/Release/

# Android debug APK
flutter build apk --debug
# build/app/outputs/flutter-apk/app-debug.apk

# Sideloadable release APKs, one per ABI
flutter build apk --release --split-per-abi
# build/app/outputs/flutter-apk/app-<abi>-release.apk
```

Android release signing is intentionally not committed. The template currently
falls back to debug signing for local release experiments; configure a private
keystore through `android/key.properties` (ignored by Git) before distributing a
release. See `docs/architecture.md`.

## Local database

The workspace database is created under the platform application-support
directory as `dry_coconut_erp.sqlite`. On Android this is inside the app's
private storage; on Windows it is under the user's application data folder.

- Schema version: **2**.
- Journal mode: **WAL** with `synchronous = FULL`.
- Ownership: SQLite `application_id = 0x44434552`.
- Upgrades: forward-only, with a verified copy in `backups/` first.
- Rollback: restore the pre-upgrade backup manually while the app is closed. The
  full procedure is in [docs/phase-2.md](docs/phase-2.md).

Open **Settings → Local database** to run a quick check, trigger a full
`integrity_check`, and read the read-only storage diagnostics.

## Environment

The application reads **no environment variables** and makes no network calls.
The `.env.example` file only reserves names for later phases. No secret is ever
committed; `.env`, `key.properties` and keystores are ignored.

## Repository layout

```
dry-coconut-erp/
├── apps/
│   └── dry_coconut_erp/        # Windows + Android application
│       ├── lib/
│       │   ├── main.dart       # bootstrap, window setup, database open
│       │   └── src/
│       │       ├── app/        # MaterialApp, GoRouter, error screens
│       │       ├── core/       # config and native window service
│       │       ├── features/   # dashboard, modules, settings, shell
│       │       └── localization/
│       ├── android/
│       ├── windows/
│       ├── assets/fonts/       # bundled Manrope + Noto Sans Devanagari
│       └── test/               # widget, settings and storage tests
├── packages/
│   ├── erp_core/               # pure Dart domain and storage contracts
│   ├── erp_data/               # Drift schema, migrations, SQLite repositories
│   └── erp_ui/                 # brand theme, components, responsive layout
├── docs/
│   ├── architecture.md
│   ├── phase-1.md
│   └── phase-2.md
├── scripts/                    # verify and run helpers
└── .github/workflows/          # verification, Android and Windows CI
```

## Screens and behaviour

| Area | Current behaviour |
| --- | --- |
| Dashboard | Financial year, zeroed KPIs marked “No posted activity”, Phase 2 verification checklist and roadmap. No sample numbers. |
| Module catalogue | All 30 modules, search, availability filters, phase badges; planned modules open their delivery plan. |
| Navigation | Desktop sidebar, medium rail, mobile bottom bar; planned destinations are visibly locked. |
| Command palette | `Ctrl+K` / `Cmd+K`; search pages and modules; Enter opens the first result; theme and language actions. |
| Settings | System/light/dark theme, English/Marathi, live local database diagnostics, device details, confirmed preference reset. |
| Startup failure | A real error screen with retry and copyable technical details; a database that cannot open is never bypassed silently. |

## Business domain guardrails

- **Units:** KG, pieces and bags are independent quantities. A future conversion
  policy may be explicit per product/packing, never a hidden constant.
- **Money:** `Money` stores integer paise. Parsing is strict; formatting uses
  Indian grouping (`₹1,23,456.78`).
- **GST:** Rates are basis points, so 0.25% is representable. CGST/SGST split is
  balanced to the paise; IGST is used for inter-state supply.
- **GSTIN:** Format, state-code and mod-36 checksum validation are tested.
- **Financial year:** 1 April to 31 March, with an exclusive 1 April end boundary.
- **Document numbers:** Allocated atomically, scoped to a document type and
  financial year, and never reset by a later ensure call.
- **Permissions:** Default owner/accountant/staff permission sets exist now. The
  server will remain the final authority once authentication arrives.

## Roadmap

| Phase | Scope | Status |
| --- | --- | --- |
| 1 | Foundation, shell, design system, domain primitives, CI | Delivered |
| 2 | SQLite + Drift database, migrations, repository implementations | Delivered |
| 3 | Identity, roles, approvals | Planned |
| 4 | Company, customers, suppliers, products | Planned |
| 5 | Purchases, sales, returns | Planned |
| 6 | Inventory, warehouses, stock adjustments | Planned |
| 7 | Cash, bank, payments, expenses, GST | Planned |
| 8 | Accounting, general ledger, approvals | Planned |
| 9 | Trial balance, trading account, P&L, balance sheet, outstanding, FY control | Planned |
| 10 | Audit logs, backup, reports | Planned |

Each phase must be complete, tested and documented before the next starts.

## Documentation

- [Architecture and decisions](docs/architecture.md)
- [Phase 1 delivery and manual smoke test](docs/phase-1.md)
- [Phase 2 persistence, migrations and rollback](docs/phase-2.md)

## Fonts

Manrope and Noto Sans Devanagari are bundled with their SIL Open Font License
files in `apps/dry_coconut_erp/assets/fonts/`. The app works without internet
access after installation.
