package com.yandex.tv.live.playback;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

public class ChannelPlaybackActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        Intent launch = getPackageManager().getLaunchIntentForPackage("ru.vrn.androidfreedomtv");
        if (launch != null) {
            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            startActivity(launch);
        }
        finish();
    }
  
}
