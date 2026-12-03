#!/usr/bin/env bash
set -euo pipefail

MANIFEST_MAIN="android/app/src/main/AndroidManifest.xml"

if grep -q "android.permission.INTERNET" "$MANIFEST_MAIN"; then
  echo "FAIL: NFR-08 violation — INTERNET permission found in $MANIFEST_MAIN"
  exit 1
fi

echo "PASS: No INTERNET permission in $MANIFEST_MAIN"

