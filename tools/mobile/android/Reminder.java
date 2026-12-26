package org.bloodbit;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;

/** Reminds the player at a time that the game said. Android forgets alarms when the phone starts again, so they are also kept in a file. */
public final class Reminder extends BroadcastReceiver {
    private static final String CHANNEL = "reminders", BETWEEN = "\n";

    private static SharedPreferences kept(Context context) { return context.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE); }

    private static PendingIntent alarm(Context context, String name) {
        Intent wish = new Intent(context, Reminder.class).setData(Uri.fromParts("reminder", name, null));
        return PendingIntent.getBroadcast(context, 0, wish, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    static void keep(Context context, String name, String title, String words, long at) {
        kept(context).edit().putString(name, at + BETWEEN + title.replace(BETWEEN, " ") + BETWEEN + words).apply();
        context.getSystemService(AlarmManager.class).setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, alarm(context, name));
    }

    static void forget(Context context, String name) {
        kept(context).edit().remove(name).apply();
        context.getSystemService(AlarmManager.class).cancel(alarm(context, name));
        context.getSystemService(NotificationManager.class).cancel(name, 0);
    }

    @Override public void onReceive(Context context, Intent wish) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(wish.getAction())) {
            for (String name : kept(context).getAll().keySet()) {
                String[] parts = kept(context).getString(name, "").split(BETWEEN, 3);
                if (parts.length == 3) keep(context, name, parts[1], parts[2], Long.parseLong(parts[0]));
            }
            return;
        }
        if (wish.getData() == null) return;
        String name = wish.getData().getSchemeSpecificPart();
        String[] parts = kept(context).getString(name, "").split(BETWEEN, 3);
        kept(context).edit().remove(name).apply();
        if (parts.length == 3 && !Game.inFront) show(context, name, parts[1], parts[2]);
    }

    private static void show(Context context, String name, String title, String words) {
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        CharSequence game = context.getApplicationInfo().loadLabel(context.getPackageManager());
        manager.createNotificationChannel(new NotificationChannel(CHANNEL, game, NotificationManager.IMPORTANCE_DEFAULT));
        Intent opens = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
        manager.notify(name, 0, new Notification.Builder(context, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle(title)
            .setContentText(words)
            .setStyle(new Notification.BigTextStyle().bigText(words))
            .setAutoCancel(true)
            .setContentIntent(PendingIntent.getActivity(context, 0, opens, PendingIntent.FLAG_IMMUTABLE))
            .build());
    }
}
