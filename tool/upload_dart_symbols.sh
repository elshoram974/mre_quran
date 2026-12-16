#!/usr/bin/env bash
# Uploads an obfuscated build's Dart symbols to Crashlytics, without which the
# Dart stack traces of that build stay unreadable (DECISIONS.md D-005).
#
# Usage: tool/upload_dart_symbols.sh <android|ios> [symbols folder]
# Uses the Firebase CLI when it is installed, else runs it with npx.
set -euo pipefail
cd "$(dirname "$0")/.."

platform=${1:?usage: tool/upload_dart_symbols.sh <android|ios> [symbols folder]}
symbols=${2:-build/symbols}

# The platform's app ID, as FlutterFire generated it.
app_id=$(awk "/static const FirebaseOptions $platform/,/\\);/" lib/firebase_options.dart |
  sed -n "s/.*appId: '\([^']*\)'.*/\1/p")
if [[ -z "$app_id" ]]; then
  echo "Could not read the $platform app ID from lib/firebase_options.dart" >&2
  exit 1
fi

if command -v firebase >/dev/null; then
  firebase crashlytics:symbols:upload --app="$app_id" "$symbols"
else
  npx --yes firebase-tools crashlytics:symbols:upload --app="$app_id" "$symbols"
fi
echo "Symbols uploaded for $app_id"
