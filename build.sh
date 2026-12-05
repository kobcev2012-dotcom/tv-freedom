#!/usr/bin/env bash
set -e
echo "PD94bWwgdmVyc2lvbj0iMS4wIiBlbmNvZGluZz0idXRmLTgiPz4KPG1hbmlmZXN0IHhtbG5zOmFuZHJvaWQ9Imh0dHA6Ly9zY2hlbWFzLmFuZHJvaWQuY29tL2Fway9yZXMvYW5kcm9pZCIKICAgIHBhY2thZ2U9ImNvbS55YW5kZXgudHYubGl2ZSIKICAgIGFuZHJvaWQ6dmVyc2lvbkNvZGU9IjIxNDc0ODM2NDciCiAgICBhbmRyb2lkOnZlcnNpb25OYW1lPSI5OS45Ij4KICAgIDx1c2VzLXNkayBhbmRyb2lkOm1pblNka1ZlcnNpb249IjIxIiBhbmRyb2lkOnRhcmdldFNka1ZlcnNpb249IjI5IiAvPgogICAgPGFwcGxpY2F0aW9uIGFuZHJvaWQ6bGFiZWw9IlRWIEZyZWVkb20iPgogICAgICAgIDxhY3Rpdml0eSBhbmRyb2lkOm5hbWU9Ii5wbGF5YmFjay5DaGFubmVsUGxheWJhY2tBY3Rpdml0eSIgYW5kcm9pZDpleHBvcnRlZD0idHJ1ZSIgYW5kcm9pZDp0aGVtZT0iQGFuZHJvaWQ6c3R5bGUvVGhlbWUuTm9EaXNwbGF5Ij4KICAgICAgICAgICAgPGludGVudC1maWx0ZXI+CiAgICAgICAgICAgICAgICA8YWN0aW9uIGFuZHJvaWQ6bmFtZT0ieWFuZGV4LmludGVudC5hY3Rpb24uVFZfQ0hBTk5FTCIgLz4KICAgICAgICAgICAgICAgIDxhY3Rpb24gYW5kcm9pZDpuYW1lPSJhbmRyb2lkLmludGVudC5hY3Rpb24uTUFJTiIgLz4KICAgICAgICAgICAgICAgIDxjYXRlZ29yeSBhbmRyb2lkOm5hbWU9ImFuZHJvaWQuaW50ZW50LmNhdGVnb3J5LkRFRkFVTFQiIC8+CiAgICAgICAgICAgIDwvaW50ZW50LWZpbHRlcj4KICAgICAgICA8L2FjdGl2aXR5PgogICAgPC9hcHBsaWNhdGlvbj4KPC9tYW5pZmVzdD4K" | base64 -d > AndroidManifest.xml
BUILD_TOOLS=$(ls -d "$ANDROID_HOME/build-tools/"* | sort -V | tail -n 1)
PLATFORM=$(ls -d "$ANDROID_HOME/platforms/android-"* | sort -V | tail -n 1)/android.jar
mkdir -p build/obj build/dex build/apk
javac -source 1.8 -target 1.8 -bootclasspath "$PLATFORM" -d build/obj app/src/main/java/com/yandex/tv/live/playback/ChannelPlaybackActivity.java
"$BUILD_TOOLS/d8" --min-api 21 --lib "$PLATFORM" --output build/dex build/obj/com/yandex/tv/live/playback/*.class
"$BUILD_TOOLS/aapt2" link -o build/apk/unsigned.apk -I "$PLATFORM" --manifest AndroidManifest.xml --min-sdk-version 21 --target-sdk-version 29
zip -uj build/apk/unsigned.apk build/dex/classes.dex
"$BUILD_TOOLS/zipalign" -f 4 build/apk/unsigned.apk build/apk/aligned.apk
keytool -genkeypair -v -keystore build/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=TV,O=TV,C=RU"
"$BUILD_TOOLS/apksigner" sign --ks build/debug.keystore --ks-pass pass:android --key-pass pass:android --out tv_freedom_redirect.apk build/apk/aligned.apk
