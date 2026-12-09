#!/usr/bin/env bash
# Generates the Android project for the Flutter app (android/ is not committed)
# and applies the few settings the app needs. Run from flutter-app/.
set -euo pipefail
cd "$(dirname "$0")/.."

flutter create --platforms=android --org com.pointofsale --project-name pos_app . >/dev/null
rm -f test/widget_test.dart

manifest=android/app/src/main/AndroidManifest.xml
# Network access (Firebase sign-in and Supabase).
grep -q 'android.permission.INTERNET' "$manifest" ||
  sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$manifest"
# Name shown under the app icon.
sed -i 's#android:label="[^"]*"#android:label="POS Flutter"#' "$manifest"

# Sign every build with the same key, so a new APK installs over the old one.
mkdir -p "$HOME/.android"
cp tool/debug.keystore "$HOME/.android/debug.keystore"
echo "Android project ready (application id com.pointofsale.pos_app)."
