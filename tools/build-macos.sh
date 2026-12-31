#!/usr/bin/env bash
# Build local playtest packages from one checkout. Uses the existing Godot
# debug certificate. Do not distribute this build as a store-signed app.
set -euo pipefail
cd "$(dirname "$0")/.."
repo="$PWD"
gd=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
support="$HOME/Library/Application Support/Godot"
export JAVA_HOME=${JAVA_HOME:-"$support/java-sdk-17"}
sdk=${ANDROID_HOME:-"$support/android-sdk"}
bt="$sdk/build-tools/${BUILD_TOOLS_VERSION:-36.1.0}"
ks=${ASHLINE_DEBUG_KEYSTORE:-"$support/keystores/debug.keystore"}
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)
test -n "$version"
for key in application/short_version application/version version/name; do
  grep -Fqx "$key=\"$version\"" game/export_presets.cfg
done
for file in "$gd" "$bt/zipalign" "$bt/apksigner" "$bt/aapt" "$JAVA_HOME/bin/java" "$ks"; do
  test -r "$file" || { echo "Missing $file" >&2; exit 1; }
done
dest=${1:-"build/$version"}
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
name=Ashline-$version
for suffix in Windows-x64.zip macOS.zip Android.apk; do
  test ! -e "$dest/$name-$suffix" || { echo "Choose a new destination to preserve existing builds" >&2; exit 1; }
done
workspace=$(mktemp -d "$dest/build.XXXXXXXX")
export ASHLINE_TEST_DIR="$workspace"
echo "Build logs in $workspace"
mkdir -p "$workspace"/{Windows,Mac,check}
check_log() {
  if grep -E 'SCRIPT ERROR:|^ERROR:|^Failed loading' "$1" | grep -v 'ret != noErr'; then
    echo "See $1" >&2
    return 1
  fi
}
export_game() {
  local preset="$1" base="$2"
  echo "Exporting $preset"
  "$gd" --headless --path game --export-release "$preset" "$workspace/$base" --log-file "$workspace/$preset.log" > "$workspace/$preset.out" 2>&1 || { tail -24 "$workspace/$preset.out"; return 1; }
  check_log "$workspace/$preset.out"
}
"$gd" --headless --editor --path game --quit --log-file "$workspace/import.log" >"$workspace/import.out" 2>&1
check_log "$workspace/import.out"
export_game 'Windows Desktop' Windows/Ashline.exe
export_game 'macOS' Mac/Ashline.app
export_game 'Android' unsigned.apk
cd "$workspace"
# The preset deliberately leaves the PCK separate. Never zip only the exe.
test -s Windows/Ashline.exe && test -s Windows/Ashline.pck || exit 1
(cd Windows && zip -q -X "../$name-Windows-x64.zip" Ashline.exe Ashline.pck)
ditto -c -k --keepParent Mac/Ashline.app "$name-macOS.zip"
"$bt/zipalign" -P 16 -f 4 unsigned.apk aligned.apk
"$bt/apksigner" sign --ks "$ks" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --v4-signing-enabled false --out "$name-Android.apk" aligned.apk
"$bt/apksigner" verify --verbose --print-certs "$name-Android.apk" > certificate.txt
"$bt/zipalign" -c -P 16 4 "$name-Android.apk"
"$bt/aapt" dump badging "$name-Android.apk" > badging.txt
grep -F "versionName='$version'" badging.txt
code=$(sed -n 's/^version\/code=//p' "$repo/game/export_presets.cfg")
grep -Fq "versionCode='$code'" badging.txt
grep -F "native-code:" badging.txt | grep -F arm64-v8a | grep -F armeabi-v7a
"$bt/aapt" dump permissions "$name-Android.apk" > permissions.txt
grep -F 'android.permission.VIBRATE' permissions.txt
if grep -F 'android.permission.INTERNET' permissions.txt; then
  echo "Offline playtest must not request network access" >&2
  exit 1
fi
if [ -n "${ASHLINE_PREVIOUS_APK:-}" ]; then
  "$bt/apksigner" verify --print-certs "$ASHLINE_PREVIOUS_APK" > previous.txt
  diff <(grep 'certificate SHA-256 digest:' previous.txt) <(grep 'certificate SHA-256 digest:' certificate.txt)
  grep -q 'certificate SHA-256 digest:' certificate.txt
  echo "Same certificate as previous APK"
fi
# Verify the files as unpacked by a player. The PCK smoke test runs on
# macOS, so it cannot validate native Windows graphics or drivers.
unzip -q "$name-Windows-x64.zip" -d check
ditto -x -k "$name-macOS.zip" check
cd check
test -s Ashline.pck && test -s Ashline.exe || exit 1
file Ashline.exe | grep -E 'PE32.*x86-64'
codesign --verify --deep --strict --verbose=2 Ashline.app
bin=$(plutil -extract CFBundleExecutable raw Ashline.app/Contents/Info.plist)
test "$(plutil -extract CFBundleShortVersionString raw Ashline.app/Contents/Info.plist)" = "$version"
lipo -archs "Ashline.app/Contents/MacOS/$bin"
"$gd" --headless --main-pack "$PWD/Ashline.pck" --quit-after 20 --log-file "$workspace/windows-boot.log" > ../windows-boot.out 2>&1
check_log ../windows-boot.out
"Ashline.app/Contents/MacOS/$bin" --headless --quit-after 20 --log-file "$workspace/mac-boot.log" > ../mac-boot.out 2>&1
check_log ../mac-boot.out
cmp Ashline.pck Ashline.app/Contents/Resources/*.pck
(
  cd "$repo"
  runtime=()
  while IFS= read -r file; do runtime+=("$file"); done < <(find game/src -type f -name '*.gd')
  "$gd" --headless --path game --script "$repo/tools/verify-packages.gd" --log-file "$workspace/parity.log" -- "$workspace/check/Ashline.pck" "$workspace/$name-Android.apk" "${runtime[@]}" > "$workspace/parity.out" 2>&1
  check_log "$workspace/parity.out"
  grep -F 'Identical runtime scripts' "$workspace/parity.out"
)
cd ..
for artifact in "$name-Windows-x64.zip" "$name-macOS.zip" "$name-Android.apk"; do
  unzip -tq "$artifact" >/dev/null
  cp "$artifact" "$dest/"
done
echo "Verified archives in $dest"
