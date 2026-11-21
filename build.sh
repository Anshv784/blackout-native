#!/bin/zsh
# Build the Android APK (and optionally install it on the connected phone): ./build.sh [install]
set -e
cd "$(dirname "$0")/godot"
pkill -f GradleDaemon 2>/dev/null || true
export JAVA_TOOL_OPTIONS="-Djava.net.preferIPv4Stack=true"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=~/.config/blackout/blackout-dappstore.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=blackout
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(sed -n 's/^password: //p' ~/.config/blackout/android-keystore.txt)"
perl -e 'alarm 1500; exec @ARGV' godot --headless --path . --export-release "Android" ../build/blackout.apk > ../build/export.log 2>&1 || true
grep -qiE "BUILD FAILED|ERROR: Project export" ../build/export.log && { grep -iE "wrong|error" ../build/export.log | head; exit 1; }
echo "built $(ls -la ../build/blackout.apk | awk '{print $5}') bytes"
if [ "$1" = "install" ]; then ~/.bubblewrap/android_sdk/platform-tools/adb install -r ../build/blackout.apk | tail -1; fi
