# Dry Coconut ERP

<img src="apps/dry_coconut_erp/assets/images/brand_icon_512.png" width="92" alt="Dry Coconut ERP brand mark" />

An offline-first trading and accounting workspace for a dry coconut wholesale
business, built as one adaptive Flutter application for **Windows** and
**Android**.

**Current delivery: Phase 1 — Foundation.** Phase 1 builds the architecture,
design system, bilingual shell, domain primitives and verified platform targets.
It does not pretend to post transactions yet. Every financial figure in the app
is deliberately blank until the transactional phases are delivered.

[![Phase 1 verification](https://github.com/ranbhare77-blip/dry-coconut-erp/actions/workflows/phase1-verification.yml/badge.svg)](https://github.com/ranbhare77-blip/dry-coconut-erp/actions/workflows/phase1-verification.yml)

## Why this shape

Dry coconut trading does not use one universal unit conversion. The same
business buys and sells in **kilograms**, **pieces** and **bags**, and the
kilogram-to-piece ratio changes with grade, lot and packing. The application
therefore treats each unit as its own recorded quantity. No fixed conversion is
assumed anywhere.

Two other rules are fixed from the start:

- Money is stored and computed as **integer paise**, never floating point.
- Every financial module will be delivered with database migrations, validation,
  tests and permission checks before it is marked available.

## What Phase 1 delivers

- A single adaptive application for Windows 10/11 and Android (phone and tablet).
- A three-package monorepo: `erp_core` (pure Dart domain), `erp_ui` (design
  system), and `dry_coconut_erp` (application).
- A premium white / charcoal / orange theme with light, dark and system modes.
- English and Marathi interfaces with persisted language choice.
- Responsive navigation: dark sidebar on desktop, icon rail on medium windows,
  bottom navigation on phones.
- A production-honest dashboard: financial year, zero-value KPI cards, a Phase 1
  verification checklist and a delivery roadmap.
- A searchable catalogue of all thirty planned ERP modules, each opening an
  honest delivery plan instead of an empty fake screen.
- A command palette (`Ctrl+K` / `Cmd+K`) for pages, modules and quick actions.
- Settings for theme, language and safe preference reset.
- Domain primitives with tests: exact money, GSTIN validation, GST computation,
  April–March financial years, typed failures and role permissions.
- Branded launcher icons, Windows resources, splash screens and bundled fonts.
- GitHub Actions that verify formatting, analysis, tests, the Android debug APK
  and a Windows release build.

Phase 1 deliberately has **no business data**, **no database**, **no login** and
**no cloud dependency**. Those are separate phases, planned below.

## Quick start

### Requirements

| Tool | Version |
| --- | --- |
| Flutter | **3.35.1** (stable) |
| Dart | **3.9** (bundled with Flutter) |
| Windows build host | Windows 10/11 + Visual Studio 2022 with “Desktop development with C++” |
| Android build host | Android SDK, platform 36, JDK 17 |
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

Run the full Phase 1 gate:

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

CI runs those gates on Flutter 3.35.1 and then builds:

```bash
flutter build apk --debug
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
```

Android release signing is intentionally not committed. The template currently
falls back to debug signing for local release experiments; configure a private
keystore through `android/key.properties` (ignored by Git) before distributing a
release. See `docs/architecture.md`.

## Environment

Phase 1 reads **no environment variables** and makes no network calls. The
`.env.example` file only reserves names for later phases. No secret is ever
committed; `.env`, `key.properties` and keystores are ignored.

## Repository layout

```
dry-coconut-erp/
├── apps/
│   └── dry_coconut_erp/        # Windows + Android application
│       ├── lib/
│       │   ├── main.dart       # bootstrap, window setup, preferences
│       │   └── src/
│       │       ├── app/        # MaterialApp, GoRouter, error screens
│       │       ├── core/       # config and native window service
│       │       ├── features/   # dashboard, modules, settings, shell
│       │       └── localization/
│       ├── android/
│       ├── windows/
│       ├── assets/fonts/       # bundled Manrope + Noto Sans Devanagari
│       └── test/               # widget and settings tests
├── packages/
│   ├── erp_core/               # pure Dart accounting primitives
│   └── erp_ui/                 # brand theme, components, responsive layout
├── docs/
│   ├── architecture.md
│   └── phase-1.md
├── scripts/                    # verify and run helpers
└── .github/workflows/          # Phase 1 CI
```

## Screens and behaviour

| Area | Phase 1 behaviour |
| --- | --- |
| Dashboard | Financial year, zeroed KPIs marked “No posted activity”, completed foundation checklist and roadmap. No sample numbers. |
| Module catalogue | All 30 modules, search, availability filters, phase badges; planned modules open their delivery plan. |
| Navigation | Desktop sidebar, medium rail, mobile bottom bar; planned destinations are visibly locked. |
| Command palette | `Ctrl+K` / `Cmd+K`; search pages and modules; Enter opens the first result; theme and language actions. |
| Settings | System/light/dark theme, English/Marathi, device details, confirmed preference reset. |
| Startup failure | A real error screen with retry and copyable technical details instead of a broken window. |

## Business domain guardrails

- **Units:** KG, pieces and bags are independent quantities. A future conversion
  policy may be explicit per product/packing, never a hidden constant.
- **Money:** `Money` stores integer paise. Parsing is strict; formatting uses
  Indian grouping (`₹1,23,456.78`).
- **GST:** Rates are basis points, so 0.25% is representable. CGST/SGST split is
  balanced to the paise; IGST is used for inter-state supply.
- **GSTIN:** Format, state-code and mod-36 checksum validation are tested.
- **Financial year:** 1 April to 31 March, with an exclusive 1 April end boundary.
- **Permissions:** Default owner/accountant/staff permission sets exist now. The
  server will remain the final authority once authentication arrives.

## Roadmap

| Phase | Scope | Status |
| --- | --- | --- |
| 1 | Foundation, shell, design system, domain primitives, CI | Delivered |
| 2 | SQLite + Drift database, migrations, repository implementations | Planned |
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

## Fonts

Manrope and Noto Sans Devanagari are bundled with their SIL Open Font License
files in `apps/dry_coconut_erp/assets/fonts/`. The app works without internet
access after installation.
