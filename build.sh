#!/usr/bin/env bash
set -e
mkdir -p app/src/main/java/com/yandex/tv/live/playback build/obj build/dex build/apk

cat << 'EOF' > AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://android.com"
    package="ru.tv.freedom.redirect"
    android:versionCode="4"
    android:versionName="4.0">

    <uses-sdk android:minSdkVersion="21" android:targetSdkVersion="29" />
    <uses-permission android:name="android.permission.KILL_BACKGROUND_PROCESSES" />

    <application android:label="TV Freedom">
        <activity
            android:name="com.yandex.tv.live.playback.ChannelPlaybackActivity"
            android:exported="true"
            android:theme="@android:style/Theme.Translucent.NoTitleBar">
            <intent-filter android:priority="999">
                <action android:name="yandex.intent.action.TV_CHANNEL" />
                <action android:name="yandex.intent.action.TV_SOURCE" />
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.DEFAULT" />
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

cat << 'EOF' > app/src/main/java/com/yandex/tv/live/playback/ChannelPlaybackActivity.java
package com.yandex.tv.live.playback;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.media.AudioAttributes;
import android.media.AudioFocusRequest;
import android.media.AudioManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import java.util.List;

public class ChannelPlaybackActivity extends Activity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        String action = getIntent() != null ? getIntent().getAction() : "";

        try {
            if ("yandex.intent.action.TV_SOURCE".equals(action)) {
                Intent wake = getPackageManager().getLaunchIntentForPackage("com.mediatek.wwtv.tvcenter");
                if (wake != null) {
                    wake.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                    startActivity(wake);
                }
                Intent src = new Intent();
                src.setComponent(new ComponentName(
                        "com.mediatek.wwtv.tvcenter",
                        "com.mediatek.wwtv.tvcenter.nav.inputpanel.InputsPanelActivity"
                ));
                src.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                startActivity(src);
                finish();
                return;
            }
        } catch (Exception ignored) {}

        // 1. Забираем аудиофокус, чтобы плеер Zona остановил воспроизведение
        try {
            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    AudioFocusRequest req = new AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                            .setAudioAttributes(new AudioAttributes.Builder()
                                    .setUsage(AudioAttributes.USAGE_MEDIA)
                                    .setContentType(AudioAttributes.CONTENT_TYPE_MOVIE)
                                    .build())
                            .build();
                    am.requestAudioFocus(req);
                } else {
                    am.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN);
                }
            }
        } catch (Exception ignored) {}

        // 2. Сворачиваем текущий плеер на главный экран
        try {
            Intent homeIntent = new Intent(Intent.ACTION_MAIN);
            homeIntent.addCategory(Intent.CATEGORY_HOME);
            homeIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(homeIntent);
        } catch (Exception ignored) {}

        // 3. Очищаем фоновые процессы и пытаемся остановить плееры
        new Thread(new Runnable() {
            @Override
            public void run() {
                String[] heavyPlayers = {
                    "mobi.zona", "top.rootu.lampa", "de.benzac.msx",
                    "ru.rutube.app", "com.vk.tv", "com.mxtech.videoplayer.ad",
                    "com.yandex.tv.ytplayer"
                };
                for (String pkg : heavyPlayers) {
                    try {
                        Runtime.getRuntime().exec(new String[]{"am", "force-stop", pkg}).waitFor();
                    } catch (Exception ignored) {}
                }

                try {
                    ActivityManager actMgr = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE);
                    PackageManager pm = getPackageManager();
                    if (actMgr != null && pm != null) {
                        List<ApplicationInfo> apps = pm.getInstalledApplications(0);
                        for (ApplicationInfo app : apps) {
                            String pkg = app.packageName;
                            if ((app.flags & ApplicationInfo.FLAG_SYSTEM) != 0) continue;
                            if (pkg.equals(getPackageName())
                                    || pkg.equals("ru.vrn.androidfreedomtv")
                                    || pkg.equals("com.tvcleanzer.launcher")
                                    || pkg.equals("com.mgoogle.android.gms")) {
                                continue;
                            }
                            actMgr.killBackgroundProcesses(pkg);
                        }
                    }
                } catch (Exception ignored) {}
            }
        }).start();

        // 4. Через 750 мс запускаем Телевидение Freedom
        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent launch = getPackageManager().getLaunchIntentForPackage("ru.vrn.androidfreedomtv");
                    if (launch != null) {
                        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                        startActivity(launch);
                    }
                } catch (Exception ignored) {}
                finish();
            }
        }, 750);
    }
}
EOF

BUILD_TOOLS=$(ls -d "$ANDROID_HOME/build-tools/"* | sort -V | tail -n 1)
PLATFORM=$(ls -d "$ANDROID_HOME/platforms/android-"* | sort -V | tail -n 1)/android.jar
javac -source 1.8 -target 1.8 -bootclasspath "$PLATFORM" -d build/obj app/src/main/java/com/yandex/tv/live/playback/ChannelPlaybackActivity.java
"$BUILD_TOOLS/d8" --min-api 21 --lib "$PLATFORM" --output build/dex build/obj/com/yandex/tv/live/playback/*.class
"$BUILD_TOOLS/aapt2" link -o build/apk/unsigned.apk -I "$PLATFORM" --manifest AndroidManifest.xml --min-sdk-version 21 --target-sdk-version 29
zip -uj build/apk/unsigned.apk build/dex/classes.dex
"$BUILD_TOOLS/zipalign" -f 4 build/apk/unsigned.apk build/apk/aligned.apk
keytool -genkeypair -v -keystore build/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=TV,O=TV,C=RU"
"$BUILD_TOOLS/apksigner" sign --ks build/debug.keystore --ks-pass pass:android --key-pass pass:android --out tv_freedom_redirect.apk build/apk/aligned.apk
