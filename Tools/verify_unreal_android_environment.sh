#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Usage: %s <UE-5.6-root> <Android-SDK-root>\n' "$0" >&2
    exit 64
}

fail() {
    printf 'ERROR: %s\n' "$1" >&2
    exit 1
}

[[ $# -eq 2 ]] || usage

engine_root=$1
android_sdk=$2

[[ -d "$engine_root" ]] || fail "Unreal Engine directory does not exist."
[[ -d "$android_sdk" ]] || fail "Android SDK directory does not exist."

build_version="$engine_root/Engine/Build/Build.version"
uat_script="$engine_root/Engine/Build/BatchFiles/RunUAT.sh"
[[ -f "$build_version" ]] || fail "Unreal Engine Build.version was not found."
[[ -x "$uat_script" ]] || fail "Unreal Engine RunUAT.sh is missing or not executable."

python3 - "$build_version" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as build_file:
    version = json.load(build_file)

actual = (version.get("MajorVersion"), version.get("MinorVersion"))
if actual != (5, 6):
    print(
        f"ERROR: Unreal Engine 5.6 is required; found {actual[0]}.{actual[1]}.",
        file=sys.stderr,
    )
    sys.exit(1)
PY

[[ -d "$android_sdk/platform-tools" ]] || fail "Android SDK platform-tools are missing."
[[ -x "$android_sdk/platform-tools/adb" ]] || fail "Android SDK adb is missing or not executable."
[[ -d "$android_sdk/platforms/android-34" ]] || fail "Android SDK platform 34 is required."
[[ -d "$android_sdk/build-tools" ]] || fail "Android SDK build-tools are missing."
[[ -d "$android_sdk/ndk" ]] || fail "Android NDK is missing."
command -v java >/dev/null 2>&1 || fail "Java is not available on PATH."

printf 'Unreal Engine 5.6: ready\n'
printf 'Android SDK platform 34, build-tools, NDK, and adb: ready\n'
printf 'Java: available\n'
printf 'Next: open SudanLife.uproject, configure Android SDK in Unreal, compile, and package ARM64.\n'
