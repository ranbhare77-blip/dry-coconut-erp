# Dry Coconut ERP

<img src="apps/dry_coconut_erp/assets/images/brand_icon_512.png" width="92" alt="Dry Coconut ERP brand mark" />

An offline-first trading and accounting workspace for a dry coconut wholesale
business, built as one adaptive Flutter application for **Windows** and
**Android**.

**Current delivery: v1.1.0 — the complete ERP with the Anjana Traders UI.** All ten phases are delivered:
PIN sign-in and roles, company and party/product/warehouse masters, purchase
and sale documents with returns, weighted-average inventory, cash/bank
vouchers and journals, approvals, GST and the full financial-report set,
financial-year control, a hash-chained audit trail and verified backup/restore
— in English and Marathi, on Windows and Android. Business data is stored
locally in SQLite; figures are computed from real records only.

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

## What v1.1.0 delivers

- **Anjana Traders UI:** deep coconut green on soft green-tinted paper with
  lime accents, white sidebar with the business logo and lime active pills,
  breadcrumb top bar, light dashboard welcome panel, demo-style KPI stat
  cards, icon-top quick actions and a stock tip banner — light and dark.
- **Identity and approvals:** owner setup with PIN sign-in, owner / accountant /
  staff roles with permission gates, and an approvals queue. Document and
  voucher numbers are allocated only on approval; drafts never consume one.
- **Masters:** company profile, customers and suppliers, products with GST and
  per-unit rates, and warehouses.
- **Trading:** purchase / sale documents and returns. KG, pieces and bags are
  recorded independently on every line. Approving a document posts its journal
  and stock movements atomically; reversals post reversing entries.
- **Inventory:** perpetual weighted-average-cost stock per warehouse, stock
  movements and low-stock views.
- **Money:** receipt / payment / expense vouchers against treasury cash and
  bank accounts, voucher allocations, and balanced manual journals over a
  seeded chart of accounts.
- **Reports:** GST, trial balance, trading account, profit & loss, balance
  sheet, outstanding invoices and financial-year close/reopen (1 Apr – 31 Mar).
- **Safety:** SHA-256 hash-chained audit log, verified SQLite backups and
  restore, and a Settings storage card with live integrity diagnostics.
- **Data foundation:** pure-Dart `erp_data` on Drift 2.31 / SQLite, schema
  **v3** with tested v1 → v2 → v3 data-preserving migrations, a verified
  pre-upgrade backup, an application-id file guard, and atomic gap-free
  document numbering. See [docs/phase-3-10.md](docs/phase-3-10.md) for the
  phase map, migration notes and rollback procedure.

Phase 1 remains the foundation: the three-package monorepo, premium white /
deep-green theme, adaptive Windows/Android shell, English and Marathi
interfaces, the searchable 30-module catalogue, command palette, startup error
screen, and tested money, GST, GSTIN, financial-year and permission primitives.

## Download v1.1.0

- **Android arm64 APK (recommended for most phones):**
  [DryCoconutERP-v1.1.0-arm64-v8a.apk](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/download/v1.1.0/DryCoconutERP-v1.1.0-arm64-v8a.apk)
- **Android armeabi-v7a APK (older 32-bit devices):**
  [DryCoconutERP-v1.1.0-armeabi-v7a.apk](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/download/v1.1.0/DryCoconutERP-v1.1.0-armeabi-v7a.apk)
- **Android x86_64 APK (emulators):**
  [DryCoconutERP-v1.1.0-x86_64.apk](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/download/v1.1.0/DryCoconutERP-v1.1.0-x86_64.apk)
- **Windows:**
  [DryCoconutERP-v1.1.0-Windows-x64.zip](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/download/v1.1.0/DryCoconutERP-v1.1.0-Windows-x64.zip)
  (extract and run `dry_coconut_erp.exe`)
- **All assets and checksums:** [v1.1.0 release](https://github.com/ranbhare77-blip/dry-coconut-erp/releases/tag/v1.1.0)

SHA-256 checksums:

| File | SHA-256 |
| --- | --- |
| `DryCoconutERP-v1.1.0-arm64-v8a.apk` | `113afe522ea72b418d709e32ae175548b30c4bda9f0b13e0f4928f50aed38894` |
| `DryCoconutERP-v1.1.0-armeabi-v7a.apk` | `f68a3dca409a134b33f1d9bf03061f538d37b9d94dcdfcd4f9c0c60bd0c50476` |
| `DryCoconutERP-v1.1.0-x86_64.apk` | `6b0061200996089841ac5dcec4b27f15f06f7a671bab8b374e13503404e5f3bd` |
| `DryCoconutERP-v1.1.0-Windows-x64.zip` | `53ee85aea561fc5eae87357ef3361e0c7f3f9a37f6955c422bfc3dd6cf26daee` |

Requires Android 7.0 or newer. The APKs are debug-signed for direct
sideloading, not Play Store distribution. Installing v1.1.0 over a previous
build keeps the existing workspace (the database stays at schema v3);
create a backup in the app before upgrading.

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

Run the full verification gate:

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

- Schema version: **3**.
- Journal mode: **WAL** with `synchronous = FULL`.
- Ownership: SQLite `application_id = 0x44434552`.
- Upgrades: forward-only (v1 → v2 → v3), with a verified copy in `backups/` first.
- Rollback: restore the pre-upgrade backup manually while the app is closed. The
  full procedure is in [docs/phase-3-10.md](docs/phase-3-10.md) and
  [docs/phase-2.md](docs/phase-2.md).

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
│       │       ├── features/   # dashboard, trading, accounting, reports, shell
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
│   ├── phase-2.md
│   └── phase-3-10.md
├── scripts/                    # verify and run helpers
└── .github/workflows/          # verification, Android and Windows CI
```

## Screens and behaviour

| Area | Current behaviour |
| --- | --- |
| Dashboard | Financial year, today/month KPI figures from posted records, quick actions and the setup checklist. No sample numbers. |
| Module catalogue | All 30 modules, search and phase badges; every module opens its working workspace screen. |
| Navigation | Desktop sidebar, medium rail, mobile bottom bar; destinations respect the signed-in user's permissions. |
| Command palette | `Ctrl+K` / `Cmd+K`; search pages and modules; Enter opens the first result; theme and language actions. |
| Settings | Signed-in account with sign-out, system/light/dark theme, English/Marathi, live local database diagnostics, device details, confirmed preference reset. |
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
- **Permissions:** Owner, accountant and staff roles gate screens and actions
  locally. Sign-in uses a salted PBKDF2 PIN stored on the device; there is no
  server account.

## Roadmap

| Phase | Scope | Status |
| --- | --- | --- |
| 1 | Foundation, shell, design system, domain primitives, CI | Delivered |
| 2 | SQLite + Drift database, migrations, repository implementations | Delivered |
| 3 | Identity, roles, approvals | Delivered |
| 4 | Company, customers, suppliers, products | Delivered |
| 5 | Purchases, sales, returns | Delivered |
| 6 | Inventory, warehouses, stock adjustments | Delivered |
| 7 | Cash, bank, payments, expenses, GST | Delivered |
| 8 | Accounting, general ledger, approvals | Delivered |
| 9 | Trial balance, trading account, P&L, balance sheet, outstanding, FY control | Delivered |
| 10 | Audit logs, backup, reports | Delivered |

Each phase was completed, tested and documented before the next started; all
ten are included in the v1.1.0 release above.

## Documentation

- [Architecture and decisions](docs/architecture.md)
- [Phase 1 delivery and manual smoke test](docs/phase-1.md)
- [Phase 2 persistence, migrations and rollback](docs/phase-2.md)
- [Phase 3–10 delivery, schema v3 migrations and rollback](docs/phase-3-10.md)

## Fonts

Manrope and Noto Sans Devanagari are bundled with their SIL Open Font License
files in `apps/dry_coconut_erp/assets/fonts/`. The app works without internet
access after installation.
