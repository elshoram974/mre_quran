#!/usr/bin/env bash
# Writes the Maps keys file a CI build reads (docs/GOOGLE_MAPS_SETUP.md) from
# the secrets it has: ANDROID_MAPS_API_KEY and IOS_MAPS_API_KEY, either of which
# may be empty. Every job writes it through this one script, so a Shorebird
# patch carries the same bytes as the release it patches.
set -euo pipefail
cd "$(dirname "$0")/.."
printf '{\n  "androidApiKey": "%s",\n  "iosApiKey": "%s"\n}\n' \
  "${ANDROID_MAPS_API_KEY:-}" "${IOS_MAPS_API_KEY:-}" \
  > assets/config/google_maps.local.json
