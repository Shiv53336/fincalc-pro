#!/bin/bash
# Says what an APK is, and fails unless it is complete, signed and made for Android 16.
set -euo pipefail
apk=$1
tools=$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)
unzip -tq "$apk"
"${tools}zipalign" -c -P 16 4 "$apk" && echo "Fits phones with 16 KB memory pages."
"${tools}apksigner" verify --print-certs "$apk" | head -3
"${tools}aapt2" dump badging "$apk" > /tmp/badging.txt
grep -E "^(package|minSdkVersion|sdkVersion|targetSdkVersion|application-label:|native-code|uses-permission)" /tmp/badging.txt
grep -q "targetSdkVersion:'36'" /tmp/badging.txt
sha256sum "$apk"
ls -l "$apk"
