package com.yandex.tv.live.playback;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

public class ChannelPlaybackActivity extends Activity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // 1. Сворачиваем текущий плеер в фон
        Intent homeIntent = new Intent(Intent.ACTION_MAIN);
        homeIntent.addCategory(Intent.CATEGORY_HOME);
        homeIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(homeIntent);

        // 2. Через 250 мс убиваем фоновые процессы плееров, удерживающих видеодекодер
        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                ActivityManager am = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE);
                if (am != null) {
                    // Завершаем известные видеоплееры (они уже в фоне, поэтому система разрешит их закрыть)
                    String[] players = {
                        "ru.zona.tv",
                        "com.zona",
                        "ru.yourok.num",
                        "tv.lampa",
                        "org.xbmc.kodi",
                        "org.videolan.vlc",
                        "com.mxtech.videoplayer.ad",
                        "com.mxtech.videoplayer.pro",
                        "com.google.android.youtube.tv"
                    };
                    for (String pkg : players) {
                        am.killBackgroundProcesses(pkg);
                    }
                }
            }
        }, 250);

        // 3. Через 600 мс (когда декодер полностью свободен) запускаем Телевидение Freedom
        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                Intent launch = getPackageManager().getLaunchIntentForPackage("ru.vrn.androidfreedomtv");
                if (launch != null) {
                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                    startActivity(launch);
                }
                finish();
            }
        }, 600);
    }
}
