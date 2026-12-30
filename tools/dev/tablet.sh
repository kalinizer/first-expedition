#!/bin/bash
# tablet.sh install|run|look: the "Android test" build on a device over USB. It is an app of its own and leaves the real one alone.
#   tablet.sh build                          makes ../builds/android/FirstExpedition-test.apk (needs the Android SDK, see docs/DEVICE_PROFILING.md)
#   tablet.sh install                        the device may ask for a tap
#   tablet.sh run <levels> <places> <secs> [tries]   tests/DeviceRun.gd on the device, prints its DEVICE lines
#   tablet.sh look <file.png>                what the test app shows; nothing if another app is in front
cd "$(dirname "$0")/../.." || exit 2
P=local.firstexpedition.test; APK=../builds/android/FirstExpedition-test.apk
front() { adb shell dumpsys activity activities | grep -m1 -E "topResumedActivity|mResumedActivity" | grep -q "$P/"; }
case "$1" in
	build) mkdir -p ../builds/android; "${GODOT:-godot}" --headless --path . --export-debug "Android test" "$APK" ;;
	install) adb install -r "$APK" ;;
	run)
		adb shell am force-stop $P; adb logcat -c
		adb shell "run-as $P sh -c 'mkdir -p files; echo $2 $3 ${4:-20} $5 > files/device_run.txt'"
		adb shell am start -n $P/com.godot.game.GodotAppLauncher >/dev/null
		timeout "${T:-600}" adb logcat -v raw -s godot:V | while IFS= read -r l; do
			case "$l" in *"DEVICE done"*) echo "$l"; break ;; *DEVICE*|*ERROR*|*"at: "*) echo "$l" ;; esac
		done ;;
	look) front && adb exec-out screencap -p > "$2" || echo "The test app is not in front." ;;
	*) sed -n 2,7p "$0"; exit 2 ;;
esac
