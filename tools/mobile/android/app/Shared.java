package org.bloodbit;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;

/** Lets another app read the one picture that the player shares. */
public final class Shared extends ContentProvider {
    private static File picture(Context game) { return new File(game.getFilesDir(), "shared.png"); }

    static Uri address(Context game, String path) {
        if (!new File(path).renameTo(picture(game))) android.util.Log.i("bloodbit", "no picture to share: " + path);
        return Uri.parse("content://" + game.getPackageName() + ".shared/" + System.currentTimeMillis() + ".png");
    }

    @Override public boolean onCreate() { return true; }
    @Override public String getType(Uri address) { return "image/png"; }
    @Override public ParcelFileDescriptor openFile(Uri address, String mode) throws FileNotFoundException {
        return ParcelFileDescriptor.open(picture(getContext()), ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri address, String[] wished, String where, String[] values, String order) {
        MatrixCursor facts = new MatrixCursor(new String[] {OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE});
        facts.addRow(new Object[] {address.getLastPathSegment(), picture(getContext()).length()});
        return facts;
    }
    @Override public Uri insert(Uri address, ContentValues values) { return null; }
    @Override public int delete(Uri address, String where, String[] values) { return 0; }
    @Override public int update(Uri address, ContentValues values, String where, String[] others) { return 0; }
}
