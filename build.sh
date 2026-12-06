#!/usr/bin/env bash
set -e
mkdir -p app/src/main/java/com/yandex/tv/live/playback build/obj build/dex build/apk

echo "PD94bWwgdmVyc2lvbj0iMS4wIiBlbmNvZGluZz0idXRmLTgiPz4KPG1hbmlmZXN0IHhtbG5zOmFuZHJvaWQ9Imh0dHA6Ly9zY2hlbWFzLmFuZHJvaWQuY29tL2Fway9yZXMvYW5kcm9pZCIKICAgIHBhY2thZ2U9InJ1LnR2LmZyZWVkb20ucmVkaXJlY3QiCiAgICBhbmRyb2lkOnZlcnNpb25Db2RlPSI3IgogICAgYW5kcm9pZDp2ZXJzaW9uTmFtZT0iNy4wIj4KICAgIDx1c2VzLXNkayBhbmRyb2lkOm1pblNka1ZlcnNpb249IjIxIiBhbmRyb2lkOnRhcmdldFNka1ZlcnNpb249IjI5IiAvPgogICAgPHVzZXMtcGVybWlzc2lvbiBhbmRyb2lkOm5hbWU9ImFuZHJvaWQucGVybWlzc2lvbi5LSUxMX0JBQ0tHUk9VTkRfUFJPQ0VTU0VTIiAvPgogICAgPGFwcGxpY2F0aW9uIGFuZHJvaWQ6bGFiZWw9IlRWIEZyZWVkb20iPgogICAgICAgIDxhY3Rpdml0eSBhbmRyb2lkOm5hbWU9ImNvbS55YW5kZXgudHYubGl2ZS5wbGF5YmFjay5DaGFubmVsUGxheWJhY2tBY3Rpdml0eSIgYW5kcm9pZDpleHBvcnRlZD0idHJ1ZSIgYW5kcm9pZDp0aGVtZT0iQGFuZHJvaWQ6c3R5bGUvVGhlbWUuVHJhbnNsdWNlbnQuTm9UaXRsZUJhciI+CiAgICAgICAgICAgIDxpbnRlbnQtZmlsdGVyIGFuZHJvaWQ6cHJpb3JpdHk9Ijk5OSI+CiAgICAgICAgICAgICAgICA8YWN0aW9uIGFuZHJvaWQ6bmFtZT0ieWFuZGV4LmludGVudC5hY3Rpb24uVFZfQ0hBTk5FTCIgLz4KICAgICAgICAgICAgICAgIDxhY3Rpb24gYW5kcm9pZDpuYW1lPSJ5YW5kZXguaW50ZW50LmFjdGlvbi5UVl9TT1VSQ0UiIC8+CiAgICAgICAgICAgICAgICA8YWN0aW9uIGFuZHJvaWQ6bmFtZT0iYW5kcm9pZC5pbnRlbnQuYWN0aW9uLk1BSU4iIC8+CiAgICAgICAgICAgICAgICA8Y2F0ZWdvcnkgYW5kcm9pZDpuYW1lPSJhbmRyb2lkLmludGVudC5jYXRlZ29yeS5IT01FIiAvPgogICAgICAgICAgICAgICAgPGNhdGVnb3J5IGFuZHJvaWQ6bmFtZT0iYW5kcm9pZC5pbnRlbnQuY2F0ZWdvcnkuREVGQVVMVCIgLz4KICAgICAgICAgICAgPC9pbnRlbnQtZmlsdGVyPgogICAgICAgIDwvYWN0aXZpdHk+CiAgICA8L2FwcGxpY2F0aW9uPgo8L21hbmlmZXN0Pgo=" | base64 -d > AndroidManifest.xml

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
import android.media.AudioFormat;
import android.media.AudioManager;
import android.media.AudioTrack;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import java.util.List;

public class ChannelPlaybackActivity extends Activity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Intent intent = getIntent();
        String action = intent != null ? intent.getAction() : "";
        boolean isHome = intent != null && intent.hasCategory(Intent.CATEGORY_HOME);

        // 1. Кнопка ВХОД (HDMI / AV)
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

        // 2. Забираем аудиофокус и подаём короткий тихий аудио-импульс,
        // чтобы плееры (Freedom, Zona и др.) принудительно остановили звук
        grabAudioFocusAndSilence();

        // 3. Кнопка ДОМОЙ: СНАЧАЛА переводим плеер в фон открытием лаунчера, ПОТОМ выгружаем процессы
        if (isHome) {
            try {
                Intent launcher = getPackageManager().getLaunchIntentForPackage("com.tvcleanzer.launcher");
                if (launcher != null) {
                    launcher.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                    startActivity(launcher);
                }
            } catch (Exception ignored) {}

            new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
                @Override
                public void run() {
                    killAllApps(true);
                    ChannelPlaybackActivity.this.finish();
                }
            }, 400);
            return;
        }

        // 4. Кнопка TV: сворачиваем текущий плеер, чистим память и запускаем Freedom
        try {
            Intent homeIntent = new Intent(Intent.ACTION_MAIN);
            homeIntent.addCategory(Intent.CATEGORY_HOME);
            homeIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            startActivity(homeIntent);
        } catch (Exception ignored) {}

        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                killAllApps(false);
            }
        }, 350);

        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                try {
                    Intent launch = ChannelPlaybackActivity.this.getPackageManager()
                            .getLaunchIntentForPackage("ru.vrn.androidfreedomtv");
                    if (launch != null) {
                        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                        ChannelPlaybackActivity.this.startActivity(launch);
                    }
                } catch (Exception ignored) {}
                ChannelPlaybackActivity.this.finish();
            }
        }, 750);
    }

    private void grabAudioFocusAndSilence() {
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

            // Короткий беззвучный буфер (80 мс) сбрасывает активную медиа-сессию Freedom
            int bufSize = AudioTrack.getMinBufferSize(44100, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT);
            if (bufSize > 0) {
                AudioTrack track = new AudioTrack(
                        AudioManager.STREAM_MUSIC, 44100,
                        AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT,
                        bufSize, AudioTrack.MODE_STATIC
                );
                byte[] silence = new byte[bufSize];
                track.write(silence, 0, silence.length);
                track.play();
                track.stop();
                track.release();
            }
        } catch (Exception ignored) {}
    }

    private void killAllApps(boolean includeFreedom) {
        try {
            ActivityManager actMgr = (ActivityManager) ChannelPlaybackActivity.this.getSystemService(Context.ACTIVITY_SERVICE);
            PackageManager pm = ChannelPlaybackActivity.this.getPackageManager();
            String selfPkg = ChannelPlaybackActivity.this.getPackageName();

            if (actMgr != null && pm != null) {
                List<ApplicationInfo> apps = pm.getInstalledApplications(0);
                for (ApplicationInfo app : apps) {
                    String pkg = app.packageName;
                    if ((app.flags & ApplicationInfo.FLAG_SYSTEM) != 0) continue;
                    if (pkg.equals(selfPkg)
                            || pkg.equals("com.tvcleanzer.launcher")
                            || pkg.equals("com.mgoogle.android.gms")) {
                        continue;
                    }
                    if (!includeFreedom && pkg.equals("ru.vrn.androidfreedomtv")) {
                        continue;
                    }
                    actMgr.killBackgroundProcesses(pkg);
                }
            }
        } catch (Exception ignored) {}
    }
}
EOF

BUILD_TOOLS=$(ls -d "$ANDROID_HOME/build-tools/"* | sort -V | tail -n 1)
PLATFORM=$(ls -d "$ANDROID_HOME/platforms/android-"* | sort -V | tail -n 1)/android.jar
javac -encoding UTF-8 -source 1.8 -target 1.8 -bootclasspath "$PLATFORM" -d build/obj app/src/main/java/com/yandex/tv/live/playback/ChannelPlaybackActivity.java
"$BUILD_TOOLS/d8" --min-api 21 --lib "$PLATFORM" --output build/dex build/obj/com/yandex/tv/live/playback/*.class
"$BUILD_TOOLS/aapt2" link -o build/apk/unsigned.apk -I "$PLATFORM" --manifest AndroidManifest.xml --min-sdk-version 21 --target-sdk-version 29
zip -uj build/apk/unsigned.apk build/dex/classes.dex
"$BUILD_TOOLS/zipalign" -f 4 build/apk/unsigned.apk build/apk/aligned.apk
keytool -genkeypair -v -keystore build/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=TV,O=TV,C=RU"
"$BUILD_TOOLS/apksigner" sign --ks build/debug.keystore --ks-pass pass:android --key-pass pass:android --out tv_freedom_redirect.apk build/apk/aligned.apk
