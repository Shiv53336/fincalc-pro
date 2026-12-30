#!/bin/bash
# Installs the app on an Android 16 emulator, opens it and fails if it stops.
# Pictures go to shots/. Uses only what is on GitHub's machine and Android's own tools.
set -euo pipefail
apk=$1
id=com.fincalcpro.app.test
image="system-images;android-36;google_apis;x86_64"
sdk="$ANDROID_HOME/cmdline-tools/latest/bin"
mkdir -p shots
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules > /dev/null
sudo udevadm control --reload-rules && sudo udevadm trigger --name-match=kvm
# No licence is accepted here: this stops if one is missing on GitHub's machine.
"$sdk/sdkmanager" --install emulator platform-tools "$image" < /dev/null > /tmp/sdk.txt 2>&1 || { tail -20 /tmp/sdk.txt; exit 1; }
echo no | "$sdk/avdmanager" create avd -n phone -k "$image" -d pixel_6 --force > /dev/null
"$ANDROID_HOME/emulator/emulator" -avd phone -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > /tmp/emulator.txt 2>&1 &
adb="$ANDROID_HOME/platform-tools/adb"
timeout 400 "$adb" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'
"$adb" shell settings put global window_animation_scale 0
sleep 15
echo "Android $("$adb" shell getprop ro.build.version.release)"
"$adb" install "$apk"
"$adb" logcat -c
open_app() { "$adb" shell am start -W -n "$id/com.fincalcpro.app.MainActivity" "$@"; sleep 12; }
shot() { "$adb" exec-out screencap -p > "shots/$1.png"; }
alive() { "$adb" shell pidof "$id" > /dev/null || { echo "::error::The app stopped: $1"; "$adb" logcat -d -b crash | tail -60; exit 1; }; }
open_app; alive "on opening"; shot 1-first-open
"$adb" shell cmd uimode night yes; sleep 4; alive "in dark mode"; shot 2-dark
"$adb" shell cmd uimode night no; "$adb" shell settings put system font_scale 1.5; sleep 5; alive "with large text"; shot 3-large-text
"$adb" shell settings put system font_scale 1.0; sleep 3
# Installing the same app again keeps what was stored.
"$adb" install -r "$apk"; open_app; alive "after updating"; shot 4-after-update
"$adb" logcat -d > shots/log.txt
if grep -E "FATAL EXCEPTION|Unhandled Exception|MissingPluginException" shots/log.txt; then echo "::error::The app reported an error."; exit 1; fi
echo "It opened, stayed open and updated."
