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
└───────────────┬───────────────────────────┬────────────────┘
                │                           │
┌───────────────▼─────────────┐ ┌───────────▼────────────────┐
│ packages/erp_ui             │ │ packages/erp_core           │
│ brand theme, components,    │ │ pure Dart money, GST, FY,  │
│ responsive primitives       │ │ failures, roles            │
└─────────────────────────────┘ └────────────────────────────┘
```

Dependencies point inward. `erp_core` imports only Dart and `meta`. `erp_ui`
imports Flutter and has no knowledge of ERP business data. The application
imports both. The domain package never imports the design package or the app.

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

Why not use a decimal package? Money in this business is always whole paise.
Integer arithmetic avoids binary floating point, is fast and has no dependency.
Amounts are parsed from user strings and never constructed from `double` in
business code. `Money.fromRupees(num)` exists only for seeds and tests.

### `packages/erp_ui` — design system

- Brand palette in `app_colors.dart`.
- Light and dark Material 3 themes with warm paper, charcoal and orange tokens.
- Typography with Manrope for Latin and Noto Sans Devanagari as a fallback.
- Shared components: `AppCard`, `AppBadge`, `AppLogo`/`BrandMark`,
  `PageHeader`, `SectionHeader`, `EmptyState`.
- Responsive helpers and a wrap-based `ResponsiveGrid`.

Branding is painted where possible (`BrandMark` is a `CustomPainter`), so the
mark stays sharp at every scale. The raster icon is only used for platform
launchers.

### `apps/dry_coconut_erp` — application

Feature-first layout:

```
lib/
├── main.dart                 # bootstrap and failure handling
└── src/
    ├── app/                  # MaterialApp, router, not-found screen, startup error
    ├── core/                 # app metadata, Windows window setup
    ├── features/
    │   ├── dashboard/
    │   ├── modules/          # domain model, catalogue, list + detail pages
    │   ├── settings/         # settings domain, controller, page
    │   └── shell/            # adaptive shell, navigation, command palette
    └── localization/         # English + Marathi delegate
```

There are no repository interfaces with fake implementations in Phase 1. When
Phase 2 adds persistence, repositories belong behind the domain boundary and
the app will depend on abstractions, not Drift directly. Adding empty
repositories now would be architecture theatre, not working code.

## State management and persistence

Riverpod is used at the application edge:

- `sharedPreferencesProvider` is overridden during bootstrap with a successfully
  loaded instance. If storage cannot open, the app shows a startup error screen
  with retry and copyable details.
- `settingsControllerProvider` is a `Notifier` that loads theme and language,
  writes changes and reports storage failures as a typed exception.
- `themeModeProvider` and `localeProvider` are small derived providers.
- `appRouterProvider` owns one `GoRouter` for the app lifetime.

Settings are the only persisted state in Phase 1. Keys are
`settings.theme_mode` and `settings.language`. Reset removes both keys and returns
to system theme plus English. No business records exist yet, so reset is safe and
the UI says so.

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
| `≥ 1200` | 256 px labelled sidebar |

The sidebar is intentionally charcoal in both light and dark themes, giving the
ERP a stable anchor. Content surfaces follow the theme. Planned destinations show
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
| Charcoal | `#171A1C` |
| Deep charcoal | `#0F1214` |
| Coconut orange | `#F26B1D` |
| Deep orange (light primary) | `#C44E07` |
| Ivory canvas | `#F6F5F1` |
| Ink | `#191D1F` |
| Muted ink | `#697270` |
| Line | `#E5E1D8` |
| Dark canvas | `#0F1214` |
| Dark surface | `#171B1D` |
| Dark ink | `#F2F0E9` |

Both themes define the full Material 3 `ColorScheme` surfaces, controls, focus,
scrollbar and navigation tokens. No hard-coded colour is used in page layouts
except the fixed charcoal sidebar and the brand hero panel, which are deliberate
brand surfaces in both themes.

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
- Bootstrap catches preference-storage failure, logs it and shows a branded
  retry screen with copyable details.
- Settings writes fail visibly with a snackbar; the session state remains usable.
- Routing has a real not-found page inside the shell.
- Module detail pages handle unknown module IDs.
- No placeholder success messages or fabricated business calculations exist.

## Future persistence direction

Phase 2 will add SQLite via Drift as the local source of truth:

- Versioned schema migrations with forward-only steps and a documented rollback
  strategy.
- Repositories in the data layer implementing domain interfaces.
- A sync outbox for Supabase later; the app must remain fully usable offline.
- Weighted-average valuation calculated from stock movements, with the
  calculation tested against known purchase/sale/return scenarios.
- Role and permission checks duplicated server-side; the local database is not
  trusted for authorisation.

Supabase, Drift and sync dependencies are **not** added in Phase 1. The app has
no unused infrastructure placeholders and no fake repository implementations.

## Platform configuration

### Windows

- Native window title bar, 1360 × 860 initial size, 1024 × 680 minimum.
- `window_manager` centers the window and sets the minimum size; it does not
  replace the native title bar.
- Runner resources carry the branded icon and friendly product metadata.
- Release build is compiled by CI on `windows-latest`.

### Android

- Application ID `com.drycoconut.erp`, min SDK 24, target/compile SDK 36.
- Java/Kotlin 17.
- Adaptive and legacy launcher icons, Android 12 splash screen.
- Internet and network-state permissions are declared for future HTTPS sync;
  cleartext HTTP is disabled and Android backup is off.
- Debug APK is built by CI. Release signing uses `android/key.properties` when
  present and falls back to debug signing for local experiments; never distribute
  that fallback.

### Privacy and secrets

- No credentials, API keys or environment values are required in Phase 1.
- `.env`, `*.jks`, `*.keystore`, `key.properties` and local SDK state are ignored.
- Future Supabase keys will be supplied at build/run time, with row-level
  security enforced server-side.

## Testing strategy

| Layer | What is tested |
| --- | --- |
| `erp_core` unit tests | Money parsing/formatting/arithmetic, GST rounding and balance, GSTIN checksum, financial-year boundaries, permissions, `Result`. |
| `erp_ui` widget tests | Theme tokens, typography, breakpoints, brand mark, card interaction, badge rendering. |
| App tests | Dashboard honesty, module search/filter/detail, language switch, theme switch, persisted startup, settings reset, command palette keyboard flow, compact bottom navigation, not-found routing. |
| CI builds | Android debug APK and Windows release bundle compile from a clean checkout. |

Tests use the real bundled Manrope/Devanagari fonts so layout assertions are not
based on the test-only fallback font.

## Deliberate Phase 1 exclusions

- No database or migrations.
- No login, user records or approval workflow.
- No purchases, sales, stock, tax filing or financial statements.
- No cloud sync, backups or reports.
- No fake dashboard numbers or dummy business records.

When the user asks for Phase 2, the next delivery adds the offline database,
schema migrations, repositories and data-preserving persistence tests. Phase 1
stays frozen unless a defect is found.
