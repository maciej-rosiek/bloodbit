package org.bloodbit;

import android.content.pm.ApplicationInfo;
import android.os.Bundle;
import java.io.*;
import org.libsdl.app.SDLActivity;

public final class Game extends SDLActivity {
    static volatile boolean inFront;

    @Override protected void onResume() { super.onResume(); inFront = true; Shop.back(); }
    @Override protected void onPause() { inFront = false; super.onPause(); }

    private void unpack(String path) throws IOException {
        File target = new File(getFilesDir(), path);
        String[] children = getAssets().list(path);
        if (children.length != 0) {
            if (!target.isDirectory() && !target.mkdirs()) throw new IOException(path);
            for (String child : children) unpack(path + "/" + child);
        } else {
            try (InputStream input = getAssets().open(path);
                 OutputStream output = new FileOutputStream(target)) {
                byte[] buffer = new byte[65536];
                int count;
                while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
            }
        }
    }

    /** `adb shell am start --es BLOODBIT_MEASURE 1` is an environment variable of the game. Other apps can start this one too, so an app for players does not listen. */
    private void takeVariables() {
        Bundle given = getIntent().getExtras();
        if (given == null || (getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) == 0) return;
        for (String name : given.keySet()) {
            String value = given.getString(name);
            if (name.startsWith("BLOODBIT_") && value != null) nativeSetenv(name, value);
        }
    }

    @Override protected void onCreate(Bundle state) {
        try {
            unpack("game");
        } catch (IOException error) {
            throw new IllegalStateException("Cannot unpack game", error);
        }
        super.onCreate(state);
        takeVariables();
        Shop.start(this);
    }
}
