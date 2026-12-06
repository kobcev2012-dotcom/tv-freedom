package com.yandex.tv.live.playback;

import android.app.Activity;
import android.app.ActivityManager;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;

import java.util.List;

public class ChannelPlaybackActivity extends Activity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // 1. Сворачиваем активное видеоприложение на главный экран,
        // чтобы Android перевёл его в фон и разрешил завершить процесс
        Intent homeIntent = new Intent(Intent.ACTION_MAIN);
        homeIntent.addCategory(Intent.CATEGORY_HOME);
        homeIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        startActivity(homeIntent);

        // 2. Через 250 мс закрываем ВСЕ сторонние фоновые приложения
        new Handler(Looper.getMainLooper()).postDelayed(new Runnable() {
            @Override
            public void run() {
                killAllUserApps();
            }
        }, 250);

        // 3. Через 600 мс запускаем Телевидение Freedom на полностью свободном декодере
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

    private void killAllUserApps() {
        ActivityManager am = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE);
        PackageManager pm = getPackageManager();
        if (am == null || pm == null) return;

        List<ApplicationInfo> packages = pm.getInstalledApplications(0);
        for (ApplicationInfo app : packages) {
            String pkg = app.packageName;

            // Пропускаем системные процессы Android/MediaTek
            if ((app.flags & ApplicationInfo.FLAG_SYSTEM) != 0) {
                continue;
            }

            // Не трогаем саму заглушку, Телевидение Freedom, лаунчер и microG
            if (pkg.equals(getPackageName())
                    || pkg.equals("ru.vrn.androidfreedomtv")
                    || pkg.equals("ru.tv.freedom.redirect")
                    || pkg.equals("com.tvcleanzer.launcher")
                    || pkg.equals("com.mgoogle.android.gms")) {
                continue;
            }

            am.killBackgroundProcesses(pkg);
        }
    }
}
