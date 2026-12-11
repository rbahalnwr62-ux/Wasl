#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_SDK="${ANDROID_SDK:-/usr/lib/android-sdk}"
PLATFORM="$ANDROID_SDK/platforms/android-23"
BUILD_TOOLS="$ANDROID_SDK/build-tools/debian"
WORK="$ROOT/build/android"

mkdir -p "$WORK/gen" "$WORK/classes"
rm -rf "$WORK/classes"/* "$WORK/classes.dex" "$WORK/SudanLife-unsigned.apk" "$WORK/SudanLife-aligned.apk" "$ROOT/build/SudanLife.apk" "$ROOT/build/SudanLife.apk.idsig"

javac \
  -source 8 -target 8 \
  -bootclasspath "$PLATFORM/android.jar" \
  -d "$WORK/classes" \
  "$ROOT/android/app/src/main/java/com/wasl/sudanlife/MainActivity.java"

"$BUILD_TOOLS/dx" --dex --output="$WORK/classes.dex" "$WORK/classes"

"$BUILD_TOOLS/aapt" package \
  -f -M "$ROOT/android/app/src/main/AndroidManifest.xml" \
  -I "$PLATFORM/android.jar" \
  -S "$ROOT/android/app/src/main/res" \
  -F "$WORK/SudanLife-unsigned.apk"

(cd "$WORK" && "$BUILD_TOOLS/aapt" add -f "$WORK/SudanLife-unsigned.apk" classes.dex)
"$BUILD_TOOLS/aapt" remove "$WORK/SudanLife-unsigned.apk" classes.dex
(cd "$WORK" && zip -0 -q "$WORK/SudanLife-unsigned.apk" classes.dex)

"$BUILD_TOOLS/zipalign" -f 4 \
  "$WORK/SudanLife-unsigned.apk" \
  "$WORK/SudanLife-aligned.apk"

KEYSTORE="$WORK/debug.keystore"
if [[ ! -f "$KEYSTORE" ]]; then
  keytool -genkeypair -noprompt \
    -keystore "$KEYSTORE" \
    -storepass android -keypass android \
    -alias androiddebugkey \
    -keyalg RSA -keysize 2048 \
    -validity 10000 \
    -dname "CN=Android Debug,O=SUDAN LIFE,C=SD"
fi

"$BUILD_TOOLS/apksigner" sign \
  --ks "$KEYSTORE" \
  --ks-key-alias androiddebugkey \
  --ks-pass pass:android \
  --key-pass pass:android \
  --out "$ROOT/build/SudanLife.apk" \
  "$WORK/SudanLife-aligned.apk"

"$BUILD_TOOLS/aapt" dump badging "$ROOT/build/SudanLife.apk" | head -8
