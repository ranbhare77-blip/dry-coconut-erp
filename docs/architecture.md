# Architecture and decisions

## Product shape

One Flutter codebase ships the same ERP to Windows and Android. The interface is
adaptive rather than two separate apps: the domain, design language, navigation
model and localisation are shared, while the shell changes from a desktop
sidebar to an icon rail to phone bottom navigation.

```
┌────────────────────────────────────────────────────────────┐
│ apps/dry_coconut_erp                                       │
│  app bootstrap · GoRouter · adaptive shell · feature UI   │
└───────┬───────────────────┬───────────────────┬────────────┘
        │                   │                   │
┌───────▼─────────┐ ┌───────▼─────────┐ ┌───────▼────────────┐
│ packages/erp_ui │ │ packages/erp_    │ │ packages/erp_core  │
│ brand theme,    │ │ data             │ │ pure Dart money,   │
│ components,     │ │ Drift schema,    │ │ GST, FY, failures, │
│ responsive      │ │ migrations,      │ │ roles, storage     │
│ primitives      │ │ SQLite repos     │ │ contracts          │
└─────────────────┘ └──────────────────┘ └────────────────────┘
```

Dependencies point inward. `erp_core` imports only Dart and `meta`. `erp_data`
imports `erp_core`, Drift and SQLite; it never imports Flutter. `erp_ui` imports
Flutter and has no knowledge of ERP business data. The application imports the
three packages and is the only place that opens a database file.

## Package responsibilities

### `packages/erp_core` — domain primitives

Pure Dart, independently testable, shared by future server-side tests:

| File | Responsibility |
| --- | --- |
| `money.dart` | Exact rupee amounts in integer paise, strict parsing, Indian grouping, arithmetic. |
| `gst.dart` | GST rates in basis points and balanced CGST/SGST/IGST computation with half-away-from-zero rounding. |
| `gstin.dart` | GSTIN shape, state-code and official mod-36 checksum validation. |
| `financial_year.dart` | 1 April–31 March financial years with exclusive end boundary. |
| `permissions.dart` | Default owner/accountant/staff permission matrices. |
| `result.dart` | Sealed `Result<T>` and typed `AppFailure` hierarchy. |
| `storage/workspace_metadata.dart` | Workspace identity model and repository contract. |
| `storage/storage_diagnostics.dart` | Read-only database health model and repository contract. |
| `storage/document_sequence.dart` | Document kinds, numbering state and atomic allocation contract. |

Why not use a decimal package? Money in this business is always whole paise.
Integer arithmetic avoids binary floating point, is fast and has no dependency.
Amounts are parsed from user strings and never constructed from `double` in
business code. `Money.fromRupees(num)` exists only for seeds and tests.

### `packages/erp_ui` — design system

- Brand palette in `app_colors.dart`.
- Light and dark Material 3 themes with green-tinted paper, deep coconut
  green and lime tokens (Anjana Traders demo palette).
- Typography with Manrope for Latin and Noto Sans Devanagari as a fallback.
- Shared components: `AppCard`, `AppBadge`, `AppLogo`/`BrandMark`,
  `PageHeader`, `SectionHeader`, `EmptyState`.
- Responsive helpers and a wrap-based `ResponsiveGrid`.

Branding is painted where possible (`BrandMark` is a `CustomPainter`), so the
mark stays sharp at every scale. The raster icon is only used for platform
launchers.

### `packages/erp_data` — persistence

Pure Dart, no Flutter imports:

| File | Responsibility |
| --- | --- |
| `database/app_database.dart` | Drift tables, schema version, migration strategy, durability pragmas and generated row classes. |
| `database/database_file_guard.dart` | Pre-open inspection, backup before upgrade, refusal of foreign or newer files. |
| `repositories/drift_workspace_metadata_repository.dart` | Stable installation identity and open timestamps. |
| `repositories/drift_document_sequence_repository.dart` | `ensureSequence` plus atomic `UPDATE … RETURNING` allocation. |
| `repositories/drift_storage_diagnostics_repository.dart` | Pragma, integrity and foreign-key checks. |

Generated Drift code is committed as `app_database.g.dart`. CI regenerates it
and fails if the checked-in file differs.

### `apps/dry_coconut_erp` — application

Feature-first layout:

```
lib/
├── main.dart                 # bootstrap: window, preferences, database
└── src/
    ├── app/                  # MaterialApp, router, not-found screen, startup error
    ├── core/                 # app metadata, Windows window setup
    ├── features/
    │   ├── dashboard/
    │   ├── modules/          # domain model, catalogue, list + detail pages
    │   ├── settings/         # settings, storage diagnostics, page
    │   └── shell/            # adaptive shell, navigation, command palette
    └── localization/         # English + Marathi delegate
```

Feature code depends on the repository contracts in `erp_core`. The Drift
implementations are constructed only in `main.dart`, which keeps the database
replaceable for tests and future sync work.

## State management and persistence

Riverpod is used at the application edge:

- `sharedPreferencesProvider` is overridden during bootstrap with a successfully
  loaded instance. If storage cannot open, the app shows a startup error screen
  with retry and copyable details.
- `settingsControllerProvider` is a `Notifier` that loads theme and language,
  writes changes and reports storage failures as a typed exception.
- `workspaceMetadataProvider` is overridden with the identity loaded from
  SQLite during bootstrap.
- `storageDiagnosticsRepositoryProvider` is overridden with the Drift
  implementation; `storageDiagnosticsControllerProvider` loads a quick check and
  can run a full check on demand.
- `themeModeProvider` and `localeProvider` are small derived providers.
- `appRouterProvider` owns one `GoRouter` for the app lifetime.

Theme and language remain in `SharedPreferences` (`settings.theme_mode`,
`settings.language`) because they are interface preferences, not business
records. Resetting them does not touch the database. Workspace identity,
document numbering and future business tables live in SQLite.

### Database lifecycle

1. Bootstrap resolves the application-support directory and the
   `dry_coconut_erp.sqlite` path.
2. `DatabaseFileGuard` inspects the file and creates a pre-upgrade backup when
   required.
3. Drift opens the file with WAL, `synchronous = FULL`, foreign keys and a busy
   timeout.
4. Workspace metadata is loaded or created.
5. Repositories are injected into `ProviderScope`; `runApp` starts only after
   the database is usable.
6. Any failure closes the database and shows the startup error screen rather
   than running against a partially opened store.

Schema history and rollback are documented in `docs/phase-2.md`.

## Routing

GoRouter uses one `ShellRoute` so every screen has the same adaptive shell.
Routes:

- `/dashboard`
- `/modules`
- `/modules/:moduleId`
- `/settings`
- `/purchases`, `/sales`, `/inventory`, `/customers`, `/suppliers`,
  `/accounting`, `/gst`, `/reports` — locked sidebar destinations that open the
  matching module delivery plan.
- Unknown paths are rendered inside the shell with a real not-found page.

Deep links therefore never crash and never show a blank scaffold. Once a planned
module ships, its route replaces the module-plan mapping.

## Adaptive shell

| Window width | Navigation |
| --- | --- |
| `< 840` | Top bar + bottom `NavigationBar` |
| `840–1199` | 84 px icon rail |
| `≥ 1200` | 248 px labelled sidebar |

The sidebar follows the theme surface (white in light mode) with a right
border, lime active pills, and the Anjana Traders logo on a white brand card
at the top. Content surfaces follow the theme. Planned destinations show
a lock and explain their phase when opened.

Keyboard: `Ctrl+K` on Windows/Linux and `Cmd+K` on macOS open the command
palette. Enter opens the first filtered result. Escape is handled by the dialog
route.

## Localisation

English and Marathi are hand-written with a `LocalizationsDelegate`; no ARB
codegen is required.

- Interface strings are typed getters on `AppLocalizations`. Each getter selects
  English or Marathi with `_pick`, so both languages are physically in the same
  file and cannot drift.
- The module catalogue is data, so module names and descriptions are keyed by
  stable module ID in two maps. Tests verify all 30 IDs resolve in both
  languages and that Marathi descriptions are not English duplicates.
- Fonts are bundled. Manrope covers Latin and numerals; Noto Sans Devanagari is
  the fallback. This avoids a network dependency at first launch.

Adding a third language later means adding one locale to the delegate and
extending `_pick`. The architecture does not lock the product into two languages.

## Theming

Brand tokens:

| Token | Value |
| --- | --- |
| Deep coconut green (light primary) | `#14532D` |
| Leaf green | `#166534` |
| Lime container | `#DCFCE7` |
| Green-tinted canvas | `#F5F7F5` |
| Ink | `#17231B` |
| Muted ink | `#647067` |
| Line | `#E4EAE5` |
| Dark canvas | `#0B1710` |
| Dark surface | `#122019` |
| Dark ink | `#F2F5F2` |

Both themes define the full Material 3 `ColorScheme` surfaces, controls, focus,
scrollbar and navigation tokens. No hard-coded colour is used in page layouts
except the white sidebar logo card and the deep-green auth brand panel, which
are deliberate brand surfaces in both themes.

## Accounting and domain decisions

### Independent units

The data model will never hold a single canonical quantity with an implicit
conversion. A transaction line records the unit (`kg`, `piece`, `bag`), the
quantity in that unit and, where applicable, an explicit packing relationship
chosen by the user. Weighted-average valuation is per stock key, not per assumed
kilogram equivalent. This is the core reason the app cannot reuse a generic
retail inventory template.

### Money

- Stored as signed 64-bit paise.
- Parsed from strings with optional `₹`, `Rs.` or `INR`, grouped Indian digits
  and up to two decimal places. Ambiguous input is rejected.
- Formatted as `₹1,23,45,678.90`.
- No floating-point arithmetic in accounting paths.

### GST

- `GstRate` is basis points: `1800 = 18.00%`, `25 = 0.25%`.
- Tax is computed with integer multiplication and half-away-from-zero rounding.
- Intra-state tax is split so that CGST + SGST exactly equals total tax, even
  when total paise is odd. IGST is used for inter-state supply.
- Credit notes can use negative taxable values; tests cover the sign path.
- GSTIN validation includes the state code and the official mod-36 check digit.
  It is not just a regular-expression check.

### Financial year

India's financial year starts 1 April. `FinancialYear` uses an exclusive
1 April boundary to avoid off-by-one errors, and supports previous/next
navigation. The dashboard derives the current year from the system date.

### Permissions

`AppRole` and `AppPermission` define sensible defaults now. They are not a
substitute for server authorisation. Phase 3 will enforce permissions in the
database and server boundary; the UI will only hide what a role cannot use.

## Error handling

- `Result<T>` and typed failures are ready for repository boundaries.
- Bootstrap catches preference-storage and database failures, logs them and
  shows a branded retry screen with copyable details.
- Settings writes fail visibly with a snackbar; the session state remains usable.
- The storage card surfaces integrity and foreign-key failures instead of
  reporting a green status unconditionally.
- Routing has a real not-found page inside the shell.
- Module detail pages handle unknown module IDs.
- No placeholder success messages or fabricated business calculations exist.

## Persistence architecture

Phase 2 implements the local source of truth with SQLite via Drift:

- Versioned schema migrations with forward-only steps and a documented rollback
  strategy.
- A pre-open guard that refuses newer schemas, foreign application IDs and
  unrecognised unversioned files.
- A verified file backup before every upgrade.
- Repositories in the data layer implementing pure-Dart domain interfaces.
- Atomic document numbering, scoped by document type and financial year.
- On-device integrity diagnostics with `quick_check`, `integrity_check` and
  `foreign_key_check`.
- Durability settings appropriate to accounting: WAL, `synchronous = FULL`,
  foreign keys and a busy timeout.

Later phases add:

- Company, master data and transaction tables through new forward migrations.
- A sync outbox for Supabase; the app must remain fully usable offline.
- Weighted-average valuation calculated from stock movements, tested against
  known purchase/sale/return scenarios.
- Role and permission checks duplicated server-side; the local database is not
  trusted for authorisation.

Supabase and sync dependencies are still absent. The app has no unused
infrastructure placeholders and no fake repository implementations.

## Platform configuration

### Windows

- Native window title bar, 1360 × 860 initial size, 1024 × 680 minimum.
- `window_manager` centers the window and sets the minimum size; it does not
  replace the native title bar.
- Runner resources carry the branded icon and friendly product metadata.
- Release build is compiled by CI on `windows-2022`.

### Android

- Application ID `com.drycoconut.erp`, min SDK 24, target/compile SDK 36.
- Java/Kotlin 17.
- Adaptive and legacy launcher icons, Android 12 splash screen.
- Internet and network-state permissions are declared for future HTTPS sync;
  cleartext HTTP is disabled and Android backup is off.
- SQLite is bundled through `sqlite3_flutter_libs`, so no system SQLite version
  is assumed.
- Debug and split-per-ABI release APKs are built by CI. Release signing uses
  `android/key.properties` when present and falls back to debug signing for local
  experiments; never distribute that fallback.

### Privacy and secrets

- No credentials, API keys or environment values are required.
- `.env`, `*.jks`, `*.keystore`, `key.properties` and local SDK state are ignored.
- Future Supabase keys will be supplied at build/run time, with row-level
  security enforced server-side.

## Testing strategy

| Layer | What is tested |
| --- | --- |
| `erp_core` unit tests | Money parsing/formatting/arithmetic, GST rounding and balance, GSTIN checksum, financial-year boundaries, permissions, `Result`, document numbering models, storage diagnostics, workspace metadata. |
| `erp_data` tests | File guard, v1→v2 migration with backup, reopen persistence, metadata identity, atomic concurrent numbering, WAL diagnostics and foreign-key detection. |
| `erp_ui` widget tests | Theme tokens, typography, breakpoints, brand mark, card interaction, badge rendering. |
| App tests | Dashboard honesty, module search/filter/detail, language switch, theme switch, persisted startup, settings reset, local database card and full integrity action, command palette keyboard flow, compact bottom navigation, not-found routing. |
| CI builds | Android debug and split-per-ABI release APKs plus the Windows release bundle compile from a clean checkout. |

Tests use the real bundled Manrope/Devanagari fonts so layout assertions are not
based on the test-only fallback font. `erp_data` tests use real temporary SQLite
files, not mocks; the app storage test also runs against an in-memory Drift
database.

## Phase 2 boundaries

Delivered:

- Versioned SQLite schema and migrations.
- Repository contracts and Drift implementations.
- Pre-upgrade backups, file guard and integrity diagnostics.
- Document numbering foundation.

Still excluded until later phases:

- Login, user records or approval workflow.
- Company, customer, supplier and product records.
- Purchases, sales, stock, tax filing or financial statements.
- Cloud sync, automatic backups or reports.
- Fake dashboard numbers or dummy business records.

Phase 3 adds identity, roles and approvals. Phase 4 adds company and master data.
Phase 5 adds purchases and sales. Each phase must be complete, tested and
documented before the next starts.
