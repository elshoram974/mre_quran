#!/usr/bin/env bash
# Uploads a release's symbols to Crashlytics, without which the stack traces of
# that build stay unreadable (DECISIONS.md D-005). The release workflows run it.
#
# Usage: tool/upload_dart_symbols.sh <android|ios> [folder]
#   android: the Dart symbols in build/symbols, sent with the Firebase CLI
#            (with npx where it is not installed). The R8 mapping is sent by the
#            Crashlytics Gradle plugin during the build.
#   ios:     the dSYMs of the Xcode archive, which hold the symbols of the Dart
#            and the native code, sent with the Crashlytics SDK's own tool.
set -euo pipefail
cd "$(dirname "$0")/.."

platform=${1:?usage: tool/upload_dart_symbols.sh <android|ios> [folder]}

if [[ "$platform" == ios ]]; then
  # The archive is named after the app (Mushafi), not after the Xcode target.
  dsyms=${2:-$(ls -d build/ios/archive/*.xcarchive/dSYMs 2>/dev/null | head -1 || true)}
  # Swift Package Manager checks the SDK out beside the build.
  upload=$(find build/ios/SourcePackages "$HOME/Library/Developer/Xcode/DerivedData" \
    -type f -path '*/firebase-ios-sdk/Crashlytics/upload-symbols' 2>/dev/null | head -1 || true)
  if [[ -z "$upload" || ! -d "$dsyms" ]]; then
    echo "Build the iOS release first: no upload-symbols tool or no dSYMs" >&2
    exit 1
  fi
  "$upload" -gsp ios/Runner/GoogleService-Info.plist -p ios "$dsyms"
  echo "dSYMs uploaded"
  exit 0
fi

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
