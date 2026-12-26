package org.bloodbit;

import android.app.Activity;
import java.nio.charset.StandardCharsets;

/** The shop of Google. `packages/window/android.c` calls this on the thread of the game. `android.sh` puts each part into the app only when the game has the file for it. */
final class Shop {
    /** Achievements, leaderboards and the cloud: `games/Games.java`. */
    interface Deeds {
        /** Waits a moment for the saves of another phone. */
        default void meet() {}
        default void award(String name) {}
        default void score(String board, long points) {}
        /** False: ask again later. */
        default boolean keep(String name, byte[] bytes) { return true; }
        default byte[] kept(String name) { return new byte[0]; }
        default void back() {}
    }

    /** Things for money: `billing/Billing.java`. */
    interface Sales {
        /** A name in each line, with ` again` behind it when it can be bought many times. */
        default void sell(String offers) {}
        default String price(String name) { return ""; }
        default boolean buy(String name) { return false; }
        /** Asks for all that the player has. */
        default void look() {}
        /** The next line of news: `bought NAME ID`, `restored NAME`, `failed NAME WHY` or `waits NAME`. */
        default String sale() { return ""; }
        default void settle(String id) {}
    }

    private static final int NONE = 0, GOOGLE = 3;
    private static final Deeds NO_DEEDS = new Deeds() {};
    private static final Sales NO_SALES = new Sales() {};
    private static Deeds deeds = NO_DEEDS;
    private static Sales sales = NO_SALES;

    private static <T> T part(Activity game, String name, Class<T> kind, T other) {
        try {
            return kind.cast(Class.forName("org.bloodbit." + name).getDeclaredConstructor(Activity.class).newInstance(game));
        } catch (ClassNotFoundException none) {
            return other;
        } catch (ReflectiveOperationException broken) {
            throw new IllegalStateException(name, broken);
        }
    }

    static void start(Activity game) {
        deeds = part(game, "Games", Deeds.class, NO_DEEDS);
        sales = part(game, "Billing", Sales.class, NO_SALES);
    }

    static void back() { deeds.back(); sales.look(); }

    private static String text(byte[] bytes) { return new String(bytes, StandardCharsets.UTF_8); }
    private static byte[] bytes(String text) { return text.getBytes(StandardCharsets.UTF_8); }

    static int open() {
        deeds.meet();
        return deeds == NO_DEEDS && sales == NO_SALES ? NONE : GOOGLE;
    }
    static int award(byte[] name) { deeds.award(text(name)); return 1; }
    static int score(byte[] board, int points) { deeds.score(text(board), points); return 1; }
    static int keep(byte[] name, byte[] bytes) { return deeds.keep(text(name), bytes) ? 1 : 0; }
    static byte[] kept(byte[] name) { return deeds.kept(text(name)); }
    static int sell(byte[] offers) { sales.sell(text(offers)); return 1; }
    static byte[] price(byte[] name) { return bytes(sales.price(text(name))); }
    static int buy(byte[] name) { return sales.buy(text(name)) ? 1 : 0; }
    static int restore() { sales.look(); return 1; }
    static byte[] sale() { return bytes(sales.sale()); }
    static int settle(byte[] id) { sales.settle(text(id)); return 1; }
}
