$ErrorActionPreference = "Stop"

# Runs the Windows desktop target with the pinned Flutter toolchain.
# Open a PowerShell terminal at the repository root.

$root = Split-Path -Parent $PSScriptRoot
Set-Location (Join-Path $root "apps\dry_coconut_erp")

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw "flutter was not found on PATH. Install Flutter 3.35.1 first."
}

flutter pub get
flutter run -d windows
