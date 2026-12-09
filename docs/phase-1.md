# Phase 1 delivery and smoke test

Phase 1 is the verified foundation of the Dry Coconut ERP. It is complete when
the automated gates pass **and** the manual checks below hold on both Windows
and Android. Phase 2 must not begin until that is true.

## What is in scope

- Monorepo architecture and pinned toolchain.
- Brand theme, typography, shared components and responsive grids.
- Adaptive shell for desktop, tablet/medium window and phone.
- GoRouter navigation with a real not-found page.
- Riverpod application state and persisted settings.
- English and Marathi localisation, including the full module catalogue.
- Dashboard that reports honest zero activity instead of sample numbers.
- Thirty-module catalogue with search, availability filters and delivery plans.
- Settings: theme, language, workspace details, confirmed preference reset.
- Command palette with `Ctrl+K` / `Cmd+K`.
- Domain primitives: money, GST, GSTIN, financial year, permissions, results.
- Windows and Android platform branding, icons and splash.
- CI that verifies formatting, analysis, tests and both platform builds.

## What is explicitly not in scope

No database, no migrations, no login, no customers, no products, no purchases,
no sales, no inventory, no GST filing, no accounting entries, no reports, no
sync and no backup. Nothing in the app fabricates business data.

## Automated verification

From the repository root with Flutter 3.35.1 on `PATH`:

```bash
./scripts/verify.sh
```

This resolves dependencies, checks formatting, analyzes all three packages and
runs every test suite. Then build both targets:

```bash
cd apps/dry_coconut_erp
flutter build apk --debug
flutter build windows --release
```

Expected artifacts:

- `build/app/outputs/flutter-apk/app-debug.apk`
- `build/windows/x64/runner/Release/dry_coconut_erp.exe`

The same steps run in `.github/workflows/phase1-verification.yml`.

## Manual smoke test — Windows

1. Launch the app at 1360 × 860. The window is centered, uses the native title
   bar and cannot shrink below 1024 × 680.
2. The dashboard opens on `/dashboard`. The financial year is the current
   April–March year. All six KPI cards show `—` and “No posted activity”.
3. Resize the window. At ≥ 1200 px the charcoal sidebar is labelled; between
   840 and 1199 px it becomes an icon rail; below 840 px it becomes a bottom
   navigation bar.
4. Open `Module catalogue`. All 30 modules are listed. Search `gst`; only
   matching modules remain. Filter `Available`; only Dashboard remains.
5. Open `Purchases`. The page states Phase 5, explains that it is planned, and
   offers a link back to the catalogue. It shows no fake purchase data.
6. Press `Ctrl+K`. Type `sales`, press Enter. The Sales delivery plan opens.
7. Open `Settings`. Switch to Dark, then Marathi. The whole shell, including
   navigation and dashboard, updates immediately.
8. Close and relaunch. Dark theme and Marathi are still selected.
9. In Settings choose Reset preferences and confirm. Theme returns to System,
   language returns to English, and both preference keys are cleared.
10. Press `Ctrl+K` and choose `Go to settings`; repeat with other actions. No
    route crashes or blank pages.
11. Navigate to an unknown path (for example via a deep link
    `dry-coconut-erp://missing`). The shell shows “Page not found” with a
    working dashboard button.

## Manual smoke test — Android

Repeat the checks that apply to a phone/tablet:

1. Launch on a phone. Safe areas are respected, no content sits under the
   status or navigation bars, and bottom navigation is visible.
2. Rotate to landscape and back. Layout remains usable and scrollable.
3. Rotate a tablet or use a large window. Navigation moves to the icon rail or
   labelled sidebar as width allows.
4. Repeat catalogue search, module detail, language switch, dark mode and the
   restart-persistence check.
5. Confirm the app launches with no network connection and that no permission
   prompt appears in Phase 1.
6. Confirm the launcher icon, app label and splash screen show the brand mark.

## Verification status

Automated verification runs on Flutter 3.35.1 in GitHub Actions
(`.github/workflows/phase1-verification.yml`). The latest run on `main` passed
every gate:

| Gate | Result |
| --- | --- |
| Dart 3.9 formatting (`--set-exit-if-changed`) | Passed |
| `dart analyze` — `erp_core` | Passed |
| `flutter analyze` — `erp_ui` | Passed |
| `flutter analyze` — `dry_coconut_erp` | Passed |
| `dart test` — `erp_core` (24 tests) | Passed |
| `flutter test` — `erp_ui` | Passed |
| `flutter test` — `dry_coconut_erp` | Passed |
| `flutter build apk --debug` | Passed |
| `flutter build windows --release` | Passed |

CI uploads `dry-coconut-erp-android-debug` and
`dry-coconut-erp-windows-release` as downloadable artifacts. The Windows job is
pinned to `windows-2022` so Flutter 3.35.1 selects the Visual Studio 2022 CMake
generator; the Android job uses JDK 17.

The pure domain package is also re-verified locally with Dart (`dart analyze`
clean, `dart test` 24/24). A Flutter host is required for the app and design
suites, so those are verified in CI rather than on this machine.

## Automated acceptance

These behaviours are covered by the unit and widget suites and the CI builds:

- [x] Formatting, analysis and every test suite pass on Flutter 3.35.1.
- [x] Android debug APK builds.
- [x] Windows release bundle builds.
- [x] Dashboard shows no fabricated figures.
- [x] All 30 modules open an honest plan.
- [x] English and Marathi both render with bundled fonts.
- [x] Theme and language survive restart; reset clears them.
- [x] Desktop, rail and compact navigation layouts render without exceptions.
- [x] Command palette opens, filters and navigates by keyboard.
- [x] Unknown routes show the not-found page inside the shell.
- [x] Startup preference failure shows the retry screen with details.
- [x] No secret, keystore or `.env` file is tracked by Git.

## Manual checks on target hardware

The automated gates cannot prove native launch behaviour on real hardware.
Before starting Phase 2, complete the smoke tests above and confirm:

- [ ] `./scripts/verify.sh` exits 0 on a machine with Flutter 3.35.1.
- [ ] The Android debug APK installs and launches on a phone/tablet.
- [ ] The Windows release folder launches on Windows 10/11.
- [ ] Language and theme survive a real process restart on both platforms.
- [ ] Launcher icon, splash screen and label look correct on both platforms.

## Recovery notes

- Settings live under the platform preference store. Resetting preferences is
  safe in Phase 1 because no business records exist.
- If the Windows build reports a missing Visual Studio workload, install
  “Desktop development with C++” for VS 2022.
- If Gradle reports a JDK mismatch, select JDK 17 for the Flutter project.
- Do not run `flutter clean` to “fix” a data issue. Phase 1 stores no business
  data, but later phases will, and `flutter clean` must never be treated as a
  migration strategy.
