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
"$adb" root > /dev/null; sleep 3; "$adb" wait-for-device
"$adb" shell setprop persist.sys.timezone Asia/Kolkata
ADB="$adb" python3 .github/try-on-android.py "$apk"
