package org.bloodbit;

import android.os.Bundle;
import java.io.*;
import org.libsdl.app.SDLActivity;

public final class Game extends SDLActivity {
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

    @Override protected void onCreate(Bundle state) {
        try {
            unpack("game");
        } catch (IOException error) {
            throw new IllegalStateException("Cannot unpack game", error);
        }
        super.onCreate(state);
    }
}
