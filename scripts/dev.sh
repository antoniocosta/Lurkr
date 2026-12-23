#!/usr/bin/env bash
# Dev helper. Uses the SDK/JDK/emulator from android-dev-toolkit
# (default ~/dev/android-dev-toolkit; override with TOOLKIT=/path).
#
#   scripts/dev.sh build        assembleDebug
#   scripts/dev.sh install      installDebug on the emulator (emulator-5554)
#   scripts/dev.sh run          install + launch the app
#   scripts/dev.sh test         JVM unit tests
#   scripts/dev.sh phone        release build (R8) installed on the test phone (TEST_PHONE) for user 0
#   scripts/dev.sh log          logcat for the app only
#   scripts/dev.sh approve      approve all of Lurkr's links (what "Open by default → Add links" does)
#   scripts/dev.sh links        show Lurkr's link approval state
#   scripts/dev.sh open URL     open a link the way another app would (to test the viewer)
#   scripts/dev.sh view URL     send a link straight to Lurkr (its router)
#   scripts/dev.sh devtools     forward the viewer's WebView DevTools to localhost:9222 (debug builds)
#
# DEVICE=phone runs any of these on the test phone (TEST_PHONE in ~/.config/android-dev-toolkit/env) instead of the emulator (e.g. DEVICE=phone scripts/dev.sh run).
set -euo pipefail
cd "$(dirname "$0")/.."
TOOLKIT="${TOOLKIT:-$HOME/dev/android-dev-toolkit}"
[ -f "$TOOLKIT/setup/env.sh" ] || { echo "android-dev-toolkit not found at $TOOLKIT (set TOOLKIT=)" >&2; exit 1; }
. "$TOOLKIT/setup/env.sh"

# Point Gradle at the toolkit SDK (local.properties is gitignored)
grep -qs "^sdk.dir=$ANDROID_SDK_ROOT\$" local.properties || echo "sdk.dir=$ANDROID_SDK_ROOT" > local.properties
if [ "${DEVICE:-emulator}" = phone ]; then
  ANDROID_SERIAL=$(test_phone) || exit 1   # the configured TEST_PHONE (toolkit env.sh), never a protected device
  export ANDROID_SERIAL
  emu_adb() { adb "$@"; }
else
  export ANDROID_SERIAL="$EMU_SERIAL"
fi
PKG=net.uncorp.lurkr

# one Gradle build at a time on this machine (the toolkit's lock), when it is there
gradle() { if [ -x "$TOOLKIT/tools/glock.sh" ]; then "$TOOLKIT/tools/glock.sh" gradle ./gradlew "$@"; else ./gradlew "$@"; fi; }

case "${1:-build}" in
  build)   gradle assembleDebug ;;
  install) gradle installDebug ;;
  run)     gradle installDebug && emu_adb shell am start -n "$PKG/.MainActivity" ;;
  test)    gradle testDebugUnitTest ;;
  phone)   gradle assembleRelease
           phone=$(test_phone) || exit 1   # the configured TEST_PHONE (toolkit env.sh), never a protected device
           adb -s "$phone" install -r --user 0 app/build/outputs/apk/release/app-release.apk ;;
  log)     emu_adb logcat --pid="$(emu_adb shell pidof -s $PKG | tr -d '\r')" ;;
  approve) emu_adb shell pm set-app-links-user-selection --user 0 --package "$PKG" true all ;;
  links)   emu_adb shell pm get-app-links --user 0 "$PKG" ;;
  open)    emu_adb shell am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d "'${2:?URL}'" ;;
  view)    emu_adb shell am start -n "$PKG/.RouterActivity" -a android.intent.action.VIEW -d "'${2:?URL}'" ;;
  devtools) pid=$(emu_adb shell pidof -s $PKG | tr -d '\r')
           emu_adb forward tcp:9222 "localabstract:webview_devtools_remote_$pid" && echo "http://localhost:9222/json" ;;
  *)       sed -n '2,19p' "$0"; exit 1 ;;
esac
