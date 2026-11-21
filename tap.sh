#!/bin/zsh
# Safe input for testing BLACKOUT on the phone: every action first checks that BLACKOUT is the app
# in front. Anything else on screen (Phantom, other apps, the home screen) and it refuses.
#   ./tap.sh tap X Y | ./tap.sh swipe X1 Y1 X2 Y2 MS | ./tap.sh shot FILE | ./tap.sh launch
A=~/.bubblewrap/android_sdk/platform-tools/adb
front() { $A shell dumpsys window | grep -m1 mCurrentFocus; }
case "$1" in
  launch) $A shell am start -n fun.playblackout.app/com.godot.game.GodotAppLauncher >/dev/null 2>&1; exit 0;;
  shot) $A exec-out screencap -p > "$2"; exit 0;;
esac
if ! front | grep -q "fun.playblackout.app"; then echo "REFUSED: BLACKOUT is not in front ($(front))"; exit 1; fi
case "$1" in
  tap) $A shell input tap "$2" "$3";;
  swipe) $A shell input swipe "$2" "$3" "$4" "$5" "${6:-300}";;
esac
echo ok
