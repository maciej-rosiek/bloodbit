package org.bloodbit;

import android.app.Activity;
import android.util.Log;
import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.ConsumeParams;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;
import com.android.billingclient.api.UnfetchedProduct;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Queue;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentLinkedQueue;

/** Purchases with Google Play. Google gives the money back after three days when nobody settles a sale. */
final class Billing implements Shop.Sales {
    private static final String KIND = BillingClient.ProductType.INAPP, AGAIN = " again";

    private final Activity game;
    private final BillingClient client;
    private final Queue<String> news = new ConcurrentLinkedQueue<>();
    private final Set<String> names = ConcurrentHashMap.newKeySet(), again = ConcurrentHashMap.newKeySet();
    private final Map<String, ProductDetails> goods = new ConcurrentHashMap<>();
    private final Map<String, String> open = new ConcurrentHashMap<>();
    private volatile String asked = "";

    Billing(Activity game) {
        this.game = game;
        client = BillingClient.newBuilder(game)
            .setListener(this::answered)
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .enableAutoServiceReconnection()
            .build();
    }

    private static boolean good(BillingResult result) { return result.getResponseCode() == BillingClient.BillingResponseCode.OK; }

    @Override public void sell(String offers) {
        for (String line : offers.split("\n")) {
            if (line.isEmpty()) continue;
            String name = line.endsWith(AGAIN) ? line.substring(0, line.length() - AGAIN.length()) : line;
            names.add(name);
            if (!name.equals(line)) again.add(name);
        }
        if (names.isEmpty()) return;
        if (client.isReady()) { ask(); return; }
        client.startConnection(new BillingClientStateListener() {
            @Override public void onBillingSetupFinished(BillingResult result) {
                if (good(result)) ask();
                else Log.i("bloodbit", "no Google Play for purchases: " + result.getDebugMessage());
            }
            @Override public void onBillingServiceDisconnected() {}
        });
    }

    private void ask() {
        List<QueryProductDetailsParams.Product> wished = new ArrayList<>();
        for (String name : names) wished.add(QueryProductDetailsParams.Product.newBuilder().setProductId(name).setProductType(KIND).build());
        client.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(wished).build(), (result, found) -> {
            for (ProductDetails one : found.getProductDetailsList()) goods.put(one.getProductId(), one);
            for (UnfetchedProduct one : found.getUnfetchedProductList()) Log.w("bloodbit", "Google Play does not sell: " + one.getProductId());
        });
        look();
    }

    @Override public String price(String name) {
        ProductDetails one = goods.get(name);
        ProductDetails.OneTimePurchaseOfferDetails offer = one == null ? null : one.getOneTimePurchaseOfferDetails();
        return offer == null ? "" : offer.getFormattedPrice();
    }

    @Override public boolean buy(String name) {
        ProductDetails one = goods.get(name);
        if (one == null) return false;
        asked = name;
        BillingFlowParams wish = BillingFlowParams.newBuilder()
            .setProductDetailsParamsList(List.of(BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(one).build()))
            .build();
        game.runOnUiThread(() -> {
            BillingResult result = client.launchBillingFlow(game, wish);
            if (!good(result)) failed(result);
        });
        return true;
    }

    private void answered(BillingResult result, List<Purchase> all) {
        if (good(result) && all != null) take(all);
        else failed(result);
    }

    private void failed(BillingResult result) {
        switch (result.getResponseCode()) {
            case BillingClient.BillingResponseCode.USER_CANCELED -> news.add("failed " + asked);
            case BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> look();
            default -> news.add("failed " + asked + " " + result.getDebugMessage());
        }
    }

    private void take(List<Purchase> all) {
        for (Purchase one : all) {
            for (String name : one.getProducts()) {
                if (one.getPurchaseState() == Purchase.PurchaseState.PENDING) news.add("waits " + name);
                else if (one.getPurchaseState() != Purchase.PurchaseState.PURCHASED) continue;
                else if (one.isAcknowledged() && !again.contains(name)) news.add("restored " + name);
                else if (open.put(one.getPurchaseToken(), name) == null) news.add("bought " + name + " " + one.getPurchaseToken());
            }
        }
    }

    @Override public void look() {
        if (names.isEmpty() || !client.isReady()) return;
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(KIND).build(), (result, all) -> { if (good(result)) take(all); });
    }

    @Override public String sale() {
        String next = news.poll();
        return next == null ? "" : next;
    }

    @Override public void settle(String id) {
        String name = open.get(id);
        if (name == null) return;
        if (again.contains(name)) client.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(id).build(), (result, token) -> settled(result, token));
        else client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(id).build(), result -> settled(result, id));
    }

    /** One that failed comes again with the next look. */
    private void settled(BillingResult result, String id) {
        open.remove(id);
        if (!good(result)) Log.w("bloodbit", "Google Play did not settle a sale: " + result.getDebugMessage());
    }
}
