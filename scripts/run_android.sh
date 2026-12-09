#!/usr/bin/env bash
set -euo pipefail

# Runs the Android target. Pass a device id as the first argument when more
# than one Android device or emulator is attached.
#
#   ./scripts/run_android.sh
#   ./scripts/run_android.sh emulator-5554

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE="${1:-}"

command -v flutter >/dev/null || {
  echo "flutter was not found on PATH. Install Flutter 3.35.1 first." >&2
  exit 1
}

cd "$ROOT/apps/dry_coconut_erp"
flutter pub get

if [[ -n "$DEVICE" ]]; then
  flutter run -d "$DEVICE"
else
  flutter run -d android
fi
