#!/usr/bin/env bash
# Builds an Android release candidate on this machine, obfuscated, and uploads
# its Dart symbols to Crashlytics. Releases that reach testers are built by CI
# with Shorebird (docs/RELEASE.md).
#
# Needs the Firebase CLI, signed in (`firebase login`).
# Usage: tool/build_android_release.sh
set -euo pipefail
cd "$(dirname "$0")/.."

flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
tool/upload_dart_symbols.sh android
echo "Built build/app/outputs/bundle/release/app-release.aab"
