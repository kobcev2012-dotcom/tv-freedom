#!/usr/bin/env bash
set -e

BUILD_TOOLS=$(ls -d "$ANDROID_HOME/build-tools/"* | sort -V | tail -n 1)
PLATFORM=$(ls -d "$ANDROID_HOME/platforms/android-"* | sort -V | tail -n 1)/android.jar

mkdir -p build/obj build/dex build/apk app/src/main

cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://android.com"
    package="com.yandex.tv.live"
    android:versionCode="2147483647"
    android:versionName="99.9">
    <uses-sdk android:minSdkVersion="21" android:targetSdkVersion="29" />
    <application android:label="TV Freedom">
        <activity
            android:name=".playback.ChannelPlaybackActivity"
            android:exported="true"
            android:theme="@android:style/Theme.NoDisplay">
            <intent-filter>
                <action android:name="yandex.intent.action.TV_CHANNEL" />
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.DEFAULT" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

javac -source 1.8 -target 1.8 \
  -bootclasspath "$PLATFORM" \
  -d build/obj \
  app/src/main/java/com/yandex/tv/live/playback/ChannelPlaybackActivity.java

"$BUILD_TOOLS/d8" --min-api 21 --lib "$PLATFORM" --output build/dex build/obj/com/yandex/tv/live/playback/*.class

"$BUILD_TOOLS/aapt2" link \
  -o build/apk/unsigned.apk \
  -I "$PLATFORM" \
  --manifest app/src/main/AndroidManifest.xml \
  --min-sdk-version 21 \
  --target-sdk-version 29

cd build/dex
zip -uj ../apk/unsigned.apk classes.dex
cd ../..

"$BUILD_TOOLS/zipalign" -f 4 build/apk/unsigned.apk build/apk/aligned.apk

keytool -genkeypair -v \
  -keystore build/debug.keystore \
  -storepass android -keypass android \
  -alias androiddebugkey \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=TVRedirect,O=Android,C=RU"

"$BUILD_TOOLS/apksigner" sign \
  --ks build/debug.keystore \
  --ks-pass pass:android \
  --key-pass pass:android \
  --out tv_freedom_redirect.apk \
  build/apk/al
  igned.apk
