package org.bloodbit;

import android.Manifest;
import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.util.Log;
import com.google.android.play.core.review.ReviewManager;
import com.google.android.play.core.review.ReviewManagerFactory;
import java.io.File;
import java.io.IOException;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import org.libsdl.app.SDLActivity;

/** What a game asks of Android. `packages/window/android.c` calls this, with the numbers of `window.Ask`. */
final class Asks {
    private static final int SHARE = 1, REVIEW = 2, REMIND = 3, FORGET = 4, SEND = 5;

    private static String text(byte[] bytes) { return new String(bytes, StandardCharsets.UTF_8); }

    static boolean ask(int what, byte[] name, byte[] title, byte[] words, double seconds) {
        Activity game = (Activity) SDLActivity.getContext();
        if (game == null) return false;
        game.runOnUiThread(() -> {
            switch (what) {
                case SHARE -> share(game, text(name), text(words));
                case REVIEW -> review(game);
                case REMIND -> {
                    if (Build.VERSION.SDK_INT >= 33 && game.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
                        game.requestPermissions(new String[] {Manifest.permission.POST_NOTIFICATIONS}, 0);
                    Reminder.keep(game, text(name), text(title), text(words), System.currentTimeMillis() + (long) (seconds * 1000));
                }
                case FORGET -> Reminder.forget(game, text(name));
                case SEND -> new Thread(() -> send(text(name), new File(text(title)), new File(text(words)))).start();
            }
        });
        return true;
    }

    /** The answer is that of `curl`: three digits, and 000 when nobody answered. */
    private static void send(String address, File report, File answer) {
        String number = "000";
        try {
            HttpURLConnection line = (HttpURLConnection) new URL(address).openConnection();
            line.setConnectTimeout(30000);
            line.setReadTimeout(30000);
            line.setRequestMethod("POST");
            line.setRequestProperty("Content-Type", "text/plain; charset=utf-8");
            line.setDoOutput(true);
            line.setFixedLengthStreamingMode(report.length());
            try (OutputStream output = line.getOutputStream()) { Files.copy(report.toPath(), output); }
            number = String.valueOf(line.getResponseCode());
            line.disconnect();
        } catch (IOException | RuntimeException failed) {
            Log.w("bloodbit", "the report did not go out: " + failed);
        }
        try {
            Files.write(answer.toPath(), number.getBytes(StandardCharsets.UTF_8));
        } catch (IOException failed) {
            Log.w("bloodbit", "no answer kept: " + failed);
        }
    }

    private static void share(Activity game, String picture, String words) {
        Intent wish = new Intent(Intent.ACTION_SEND).setType(picture.isEmpty() ? "text/plain" : "image/png");
        if (!words.isEmpty()) wish.putExtra(Intent.EXTRA_TEXT, words);
        if (!picture.isEmpty()) {
            Uri address = Shared.address(game, picture);
            wish.putExtra(Intent.EXTRA_STREAM, address).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            wish.setClipData(ClipData.newRawUri("", address));
        }
        game.startActivity(Intent.createChooser(wish, null));
    }

    private static void review(Activity game) {
        ReviewManager manager = ReviewManagerFactory.create(game);
        manager.requestReviewFlow().addOnCompleteListener(answer -> {
            if (answer.isSuccessful()) manager.launchReviewFlow(game, answer.getResult());
            else Log.i("bloodbit", "no review: " + answer.getException());
        });
    }
}
