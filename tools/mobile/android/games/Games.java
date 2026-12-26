package org.bloodbit;

import android.app.Activity;
import android.util.Log;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;
import com.google.android.gms.games.SnapshotsClient;
import com.google.android.gms.games.snapshot.Snapshot;
import com.google.android.gms.games.snapshot.SnapshotMetadata;
import com.google.android.gms.games.snapshot.SnapshotMetadataBuffer;
import com.google.android.gms.games.snapshot.SnapshotMetadataChange;
import com.google.android.gms.tasks.Task;
import com.google.android.gms.tasks.Tasks;
import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;

/** Play Games. What the player did before Google knew the player waits here. */
final class Games implements Shop.Deeds {
    private enum State { ASKS, STRANGER, READY }

    private static final long FIRST_WAIT_SECONDS = 2, WAIT_SECONDS = 20;

    private final Activity game;
    private final ExecutorService line = Executors.newSingleThreadExecutor();
    private final CountDownLatch met = new CountDownLatch(1);
    private final Map<String, byte[]> cloud = new ConcurrentHashMap<>();
    private final Set<String> awards = new HashSet<>(), unknown = new HashSet<>();
    private final Map<String, Long> scores = new HashMap<>();
    private volatile State state = State.ASKS;

    Games(Activity game) {
        this.game = game;
        PlayGamesSdk.initialize(game);
        ask();
    }

    private static <T> T wait(Task<T> task) throws ExecutionException, InterruptedException, TimeoutException { return Tasks.await(task, WAIT_SECONDS, TimeUnit.SECONDS); }

    private SnapshotsClient saves() { return PlayGames.getSnapshotsClient(game); }

    private void ask() {
        state = State.ASKS;
        line.execute(() -> {
            try {
                if (wait(PlayGames.getGamesSignInClient(game).isAuthenticated()).isAuthenticated()) {
                    send();
                    readCloud();
                    state = State.READY;
                } else state = State.STRANGER;
            } catch (ExecutionException | TimeoutException | IOException | RuntimeException none) {
                Log.i("bloodbit", "no Play Games: " + none.getMessage());
                state = State.STRANGER;
            } catch (InterruptedException end) {
                Thread.currentThread().interrupt();
            } finally {
                met.countDown();
            }
        });
    }

    private void readCloud() throws ExecutionException, InterruptedException, TimeoutException, IOException {
        List<String> names = new ArrayList<>();
        SnapshotMetadataBuffer all = wait(saves().load(true)).get();
        if (all == null) return;
        try {
            for (SnapshotMetadata one : all) names.add(one.getUniqueName());
        } finally {
            all.release();
        }
        for (String name : names) {
            Snapshot one = open(name);
            cloud.put(name, one.getSnapshotContents().readFully());
            wait(saves().discardAndClose(one));
        }
    }

    private Snapshot open(String name) throws ExecutionException, InterruptedException, TimeoutException {
        return wait(saves().open(name, true, SnapshotsClient.RESOLUTION_POLICY_MOST_RECENTLY_MODIFIED)).getData();
    }

    @Override public void meet() {
        try {
            met.await(FIRST_WAIT_SECONDS, TimeUnit.SECONDS);
        } catch (InterruptedException end) {
            Thread.currentThread().interrupt();
        }
    }

    @Override public void back() { if (state != State.ASKS) ask(); }

    /** The names of the Play Console: `achievement_NAME` and `leaderboard_NAME` in `games-ids.xml`. */
    private String id(String name) {
        int number = game.getResources().getIdentifier(name, "string", game.getPackageName());
        if (number != 0) return game.getString(number);
        if (unknown.add(name)) Log.w("bloodbit", "games-ids.xml has no " + name);
        return "";
    }

    @Override public synchronized void award(String name) {
        String id = id("achievement_" + name);
        if (id.isEmpty()) return;
        awards.add(id);
        if (state == State.READY) send();
    }

    /** The Play Console says for each leaderboard whether less is better, and Google keeps the best one. */
    @Override public synchronized void score(String board, long points) {
        String id = id("leaderboard_" + board);
        if (id.isEmpty()) return;
        scores.put(id, points);
        if (state == State.READY) send();
    }

    private synchronized void send() {
        for (String id : awards) PlayGames.getAchievementsClient(game).unlock(id);
        for (Map.Entry<String, Long> one : scores.entrySet()) PlayGames.getLeaderboardsClient(game).submitScore(one.getKey(), one.getValue());
        awards.clear();
        scores.clear();
    }

    @Override public byte[] kept(String name) { return cloud.getOrDefault(name, new byte[0]); }

    @Override public boolean keep(String name, byte[] bytes) {
        if (state != State.READY) return state == State.STRANGER;
        cloud.put(name, bytes);
        line.execute(() -> {
            try {
                Snapshot one = open(name);
                one.getSnapshotContents().writeBytes(bytes);
                wait(saves().commitAndClose(one, SnapshotMetadataChange.EMPTY_CHANGE));
            } catch (ExecutionException | TimeoutException | RuntimeException failed) {
                Log.w("bloodbit", "the cloud did not take " + name + " with " + bytes.length + " bytes: " + failed.getMessage());
            } catch (InterruptedException end) {
                Thread.currentThread().interrupt();
            }
        });
        return true;
    }
}
