#!/usr/bin/env bash
set -euo pipefail

# Runs every Phase 2 gate locally: formatting, generated-code checks, analysis,
# and all test suites. Requires Flutter 3.35.1 (which provides Dart 3.9) and a
# host SQLite library for the erp_data tests.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

command -v flutter >/dev/null || {
  echo "flutter was not found on PATH. Install Flutter 3.35.1 first." >&2
  exit 1
}

echo "==> Resolving dependencies"
(cd packages/erp_core && dart pub get)
(cd packages/erp_data && dart pub get)
(cd packages/erp_ui && flutter pub get)
(cd apps/dry_coconut_erp && flutter pub get)

echo "==> Checking formatting"
dart format --output=none --set-exit-if-changed apps packages

echo "==> Verifying generated Drift code"
(cd packages/erp_data && dart run build_runner build --delete-conflicting-outputs)
git diff --exit-code -- packages/erp_data/lib/src/database/app_database.g.dart

echo "==> Analyzing erp_core"
(cd packages/erp_core && dart analyze)

echo "==> Analyzing erp_data"
(cd packages/erp_data && dart analyze)

echo "==> Analyzing erp_ui"
(cd packages/erp_ui && flutter analyze)

echo "==> Analyzing dry_coconut_erp"
(cd apps/dry_coconut_erp && flutter analyze)

echo "==> Testing erp_core"
(cd packages/erp_core && dart test)

echo "==> Testing erp_data"
(cd packages/erp_data && dart test)

echo "==> Testing erp_ui"
(cd packages/erp_ui && flutter test)

echo "==> Testing dry_coconut_erp"
(cd apps/dry_coconut_erp && flutter test)

echo "Phase 2 verification passed."
