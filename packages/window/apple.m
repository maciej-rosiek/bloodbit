/* Game Center, iCloud and purchases, in place of the library of Steam in shop.c. Only Objective-C reaches these parts of iOS, so this is not Blood.
   `BloodbitShop` in Info.plist says what the profile of the app allows: `tools/bit pack NAME ios` writes it. Without it there is no Game Center and no iCloud. Purchases need no such right.
   StoreKit 1, because StoreKit 2 has no Objective-C. */
#import <CoreHaptics/CoreHaptics.h>
#import <GameKit/GameKit.h>
#import <StoreKit/StoreKit.h>
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#include <stdint.h>
#include <string.h>

static bool games, cloud;
static NSMutableSet<NSString*>* awards;
static NSMutableDictionary<NSString*, NSNumber*>* scores;

static NSString* word_of(const uint8_t* text, uint64_t length) {
    return [[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] ?: @"";
}

static UIViewController* front(void) {
    for (UIScene* scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow* window in ((UIWindowScene*)scene).windows) {
            UIViewController* top = window.rootViewController;
            while (top.presentedViewController) top = top.presentedViewController;
            if (top) return top;
        }
    }
    return nil;
}

/* What the player did before Game Center knew the player waits here. What does not arrive comes back. */
static void send_waiting(void) {
    if (!games || !GKLocalPlayer.localPlayer.authenticated) return;
    if (awards.count > 0) {
        NSSet<NSString*>* sent = [awards copy];
        [awards removeAllObjects];
        NSMutableArray<GKAchievement*>* all = [NSMutableArray new];
        for (NSString* name in sent) {
            GKAchievement* one = [[GKAchievement alloc] initWithIdentifier:name];
            one.percentComplete = 100;
            one.showsCompletionBanner = NO; // The game shows it itself.
            [all addObject:one];
        }
        [GKAchievement reportAchievements:all withCompletionHandler:^(NSError* error) {
            if (error) dispatch_async(dispatch_get_main_queue(), ^{ NSLog(@"Game Center did not take achievements: %@", error.localizedDescription); [awards unionSet:sent]; });
        }];
    }
    NSDictionary<NSString*, NSNumber*>* results = [scores copy];
    [scores removeAllObjects];
    for (NSString* board in results) {
        [GKLeaderboard submitScore:results[board].integerValue context:0 player:GKLocalPlayer.localPlayer leaderboardIDs:@[board] completionHandler:^(NSError* error) {
            if (error) dispatch_async(dispatch_get_main_queue(), ^{ NSLog(@"Game Center did not take a score: %@", error.localizedDescription); if (!scores[board]) scores[board] = results[board]; });
        }];
    }
}

static void meet_cloud(void) {
    NSUbiquitousKeyValueStore* store = NSUbiquitousKeyValueStore.defaultStore;
    __block bool news = false;
    id ear = [NSNotificationCenter.defaultCenter addObserverForName:NSUbiquitousKeyValueStoreDidChangeExternallyNotification object:store queue:nil usingBlock:^(NSNotification* note) { (void)note; news = true; }];
    [store synchronize];
    // On a new phone the saves of the old one come a moment after the first start.
    NSDate* end = [NSDate dateWithTimeIntervalSinceNow:2];
    while (!news && NSFileManager.defaultManager.ubiquityIdentityToken && store.dictionaryRepresentation.count == 0 && end.timeIntervalSinceNow > 0)
        [NSRunLoop.mainRunLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    [NSNotificationCenter.defaultCenter removeObserver:ear];
}

/* 2: the shop of Apple is there. */
int32_t window_shop_open(const uint8_t* path, uint64_t length) {
    (void)path, (void)length;
    @autoreleasepool {
        NSArray* wished = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodbitShop"];
        if (![wished isKindOfClass:NSArray.class]) return 2;
        games = [wished containsObject:@"games"], cloud = [wished containsObject:@"cloud"];
        awards = [NSMutableSet new], scores = [NSMutableDictionary new];
        if (cloud) meet_cloud();
        if (games) GKLocalPlayer.localPlayer.authenticateHandler = ^(UIViewController* ask, NSError* error) {
            if (ask) [front() presentViewController:ask animated:YES completion:nil];
            else if (error) NSLog(@"no Game Center: %@", error.localizedDescription);
        };
        return 2;
    }
}

uint64_t window_shop_trouble(uint8_t* text, uint64_t room) { (void)text, (void)room; return 0; }

/* Once a frame. What failed waits some seconds. */
void window_shop_turn(void) {
    static CFTimeInterval next;
    if ((awards.count == 0 && scores.count == 0) || CACurrentMediaTime() < next) return;
    if (!GKLocalPlayer.localPlayer.authenticated) return;
    next = CACurrentMediaTime() + 5;
    @autoreleasepool { send_waiting(); }
}

int32_t window_shop_award(const uint8_t* name, uint64_t length) {
    @autoreleasepool { if (games) [awards addObject:word_of(name, length)]; }
    return 1;
}

/* Game Center has no statistics. The game keeps them, and their achievements come by `window_shop_award`. */
int32_t window_shop_count(const uint8_t* name, uint64_t length, double value) { (void)name, (void)length, (void)value; return 1; }

/* App Store Connect says for each leaderboard whether less is better. */
int32_t window_shop_score(const uint8_t* name, uint64_t length, int32_t points, uint32_t low) {
    @autoreleasepool {
        if (!games) return 1;
        NSString* board = word_of(name, length);
        NSNumber* old = scores[board];
        if (!old || (low ? points < old.intValue : points > old.intValue)) scores[board] = @(points);
        return 1;
    }
}

/* iCloud keeps up to one megabyte for a game. */
int32_t window_shop_keep(const uint8_t* name, uint64_t length, const uint8_t* bytes, uint64_t count) {
    if (!cloud) return 1;
    if (count > 1000000) { NSLog(@"a save of %llu bytes is too large for iCloud, which takes one megabyte", count); return 1; }
    @autoreleasepool {
        [NSUbiquitousKeyValueStore.defaultStore setData:[NSData dataWithBytes:bytes length:count] forKey:word_of(name, length)];
        [NSUbiquitousKeyValueStore.defaultStore synchronize];
        return 1;
    }
}

uint64_t window_shop_kept(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) {
    if (!cloud) return 0;
    @autoreleasepool {
        NSData* data = [NSUbiquitousKeyValueStore.defaultStore dataForKey:word_of(name, length)];
        if (data.length <= room) memcpy(to, data.bytes, data.length);
        return data.length;
    }
}

/* Purchases. The game reads what happened as lines: "bought NAME ID", "restored NAME", "failed NAME WHY", "waits NAME".
   All of it is on the main thread, as the game is. */
static NSMutableArray<NSString*>* news;
static NSMutableDictionary<NSString*, SKProduct*>* goods;
static NSMutableDictionary<NSString*, SKPaymentTransaction*>* open_sales;
static NSSet<NSString*>* names_wished;

@interface Seller : NSObject <SKProductsRequestDelegate, SKPaymentTransactionObserver>
@property SKProductsRequest* question;
@end

@implementation Seller
- (void)ask {
    if (self.question || names_wished.count == 0) return;
    self.question = [[SKProductsRequest alloc] initWithProductIdentifiers:names_wished];
    self.question.delegate = self;
    [self.question start];
}

- (void)productsRequest:(SKProductsRequest*)request didReceiveResponse:(SKProductsResponse*)response {
    (void)request;
    NSArray<SKProduct*>* found = response.products;
    NSArray<NSString*>* unknown = response.invalidProductIdentifiers;
    dispatch_async(dispatch_get_main_queue(), ^{
        for (SKProduct* one in found) goods[one.productIdentifier] = one;
        if (unknown.count > 0) NSLog(@"the App Store does not sell: %@", [unknown componentsJoinedByString:@", "]);
        self.question = nil;
    });
}

/* Without a network: again in half a minute. */
- (void)request:(SKRequest*)request didFailWithError:(NSError*)error {
    (void)request;
    NSString* why = error.localizedDescription;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSLog(@"no prices from the App Store: %@", why);
        self.question = nil;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{ if (goods.count == 0) [self ask]; });
    });
}

- (void)paymentQueue:(SKPaymentQueue*)queue updatedTransactions:(NSArray<SKPaymentTransaction*>*)all {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (SKPaymentTransaction* one in all) {
            NSString* name = one.payment.productIdentifier;
            switch (one.transactionState) {
                case SKPaymentTransactionStatePurchased:
                    if (!one.transactionIdentifier) break;
                    open_sales[one.transactionIdentifier] = one;
                    [news addObject:[NSString stringWithFormat:@"bought %@ %@", name, one.transactionIdentifier]];
                    break;
                case SKPaymentTransactionStateRestored:
                    [news addObject:[@"restored " stringByAppendingString:name]];
                    [queue finishTransaction:one];
                    break;
                case SKPaymentTransactionStateFailed: {
                    bool changed_mind = [one.error.domain isEqualToString:SKErrorDomain] && one.error.code == SKErrorPaymentCancelled;
                    [news addObject:[NSString stringWithFormat:@"failed %@ %@", name, changed_mind ? @"" : one.error.localizedDescription ?: @""]];
                    [queue finishTransaction:one];
                    break;
                }
                case SKPaymentTransactionStateDeferred: [news addObject:[@"waits " stringByAppendingString:name]]; break;
                case SKPaymentTransactionStatePurchasing: break;
            }
        }
    });
}

- (void)paymentQueue:(SKPaymentQueue*)queue restoreCompletedTransactionsFailedWithError:(NSError*)error {
    (void)queue;
    NSLog(@"the App Store did not restore purchases: %@", error.localizedDescription);
}
@end

static Seller* seller;

/* The names of all offers, one in a line. A game that starts again asks once more, and that changes nothing. */
void window_shop_sell(const uint8_t* names, uint64_t length) {
    @autoreleasepool {
        names_wished = [NSSet setWithArray:[word_of(names, length) componentsSeparatedByString:@"\n"]];
        if (!seller) {
            news = [NSMutableArray new], goods = [NSMutableDictionary new], open_sales = [NSMutableDictionary new];
            seller = [Seller new];
            [SKPaymentQueue.defaultQueue addTransactionObserver:seller];
        }
        if (goods.count == 0) [seller ask];
    }
}

static uint64_t text_to(NSString* text, uint8_t* to, uint64_t room) {
    NSData* data = [text dataUsingEncoding:NSUTF8StringEncoding];
    uint64_t length = data.length < room ? data.length : room;
    memcpy(to, data.bytes, length);
    return length;
}

uint64_t window_shop_price(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) {
    @autoreleasepool {
        SKProduct* one = goods[word_of(name, length)];
        if (!one || !SKPaymentQueue.canMakePayments) return 0;
        NSNumberFormatter* money = [NSNumberFormatter new];
        money.numberStyle = NSNumberFormatterCurrencyStyle;
        money.locale = one.priceLocale;
        return text_to([money stringFromNumber:one.price] ?: @"", to, room);
    }
}

int32_t window_shop_buy(const uint8_t* name, uint64_t length) {
    @autoreleasepool {
        SKProduct* one = goods[word_of(name, length)];
        if (!one || !SKPaymentQueue.canMakePayments) return 0;
        [SKPaymentQueue.defaultQueue addPayment:[SKPayment paymentWithProduct:one]];
        return 1;
    }
}

void window_shop_restore(void) { @autoreleasepool { if (seller) [SKPaymentQueue.defaultQueue restoreCompletedTransactions]; } }

uint64_t window_shop_sale(uint8_t* to, uint64_t room) {
    if (news.count == 0) return 0;
    @autoreleasepool {
        NSString* line = news[0];
        [news removeObjectAtIndex:0];
        return text_to(line, to, room);
    }
}

/* Until this call the App Store tells the sale again at each start. */
void window_shop_settle(const uint8_t* id, uint64_t length) {
    @autoreleasepool {
        NSString* key = word_of(id, length);
        if (!open_sales[key]) return;
        [SKPaymentQueue.defaultQueue finishTransaction:open_sales[key]];
        [open_sales removeObjectForKey:key];
    }
}

void window_shop_close(void) {
    @autoreleasepool {
        if (seller) [SKPaymentQueue.defaultQueue removeTransactionObserver:seller];
        send_waiting();
    }
}

/* What a game asks of iOS, with the numbers of `window.Ask`. */
void phone_shake(float low, float high, float seconds) {
    @autoreleasepool {
        static CHHapticEngine* engine;
        if (!CHHapticEngine.capabilitiesForHardware.supportsHaptics) return;
        if (!engine) {
            engine = [[CHHapticEngine alloc] initAndReturnError:nil];
            engine.playsHapticsOnly = YES;
            engine.autoShutdownEnabled = YES;
        }
        const float hard = low > high ? low : high;
        if (hard <= 0 || ![engine startAndReturnError:nil]) return;
        NSArray* parts = @[
            [[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticIntensity value:hard],
            [[CHHapticEventParameter alloc] initWithParameterID:CHHapticEventParameterIDHapticSharpness value:high / (low + high)],
        ];
        CHHapticEvent* shake = [[CHHapticEvent alloc] initWithEventType:CHHapticEventTypeHapticContinuous parameters:parts relativeTime:0 duration:seconds];
        CHHapticPattern* pattern = [[CHHapticPattern alloc] initWithEvents:@[shake] parameters:@[] error:nil];
        [[engine createPlayerWithPattern:pattern error:nil] startAtTime:0 error:nil];
    }
}

static uint32_t share(NSString* picture, NSString* words) {
    UIViewController* top = front();
    if (!top) return 0;
    NSMutableArray* things = [NSMutableArray new];
    if (words.length) [things addObject:words];
    UIImage* image = picture.length ? [UIImage imageWithContentsOfFile:picture] : nil;
    if (image) [things addObject:image];
    UIActivityViewController* sheet = [[UIActivityViewController alloc] initWithActivityItems:things applicationActivities:nil];
    // An iPad wants to know where the sheet comes from.
    sheet.popoverPresentationController.sourceView = top.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 1, 1);
    [top presentViewController:sheet animated:YES completion:nil];
    return 1;
}

static void remind(NSString* name, NSString* title, NSString* words, double seconds) {
    UNUserNotificationCenter* center = UNUserNotificationCenter.currentNotificationCenter;
    UNMutableNotificationContent* says = [UNMutableNotificationContent new];
    says.title = title;
    says.body = words;
    says.sound = UNNotificationSound.defaultSound;
    UNTimeIntervalNotificationTrigger* when = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:seconds > 1 ? seconds : 1 repeats:NO];
    [center requestAuthorizationWithOptions:UNAuthorizationOptionAlert | UNAuthorizationOptionSound completionHandler:^(BOOL agreed, NSError* error) {
        (void)error;
        if (agreed) [center addNotificationRequest:[UNNotificationRequest requestWithIdentifier:name content:says trigger:when] withCompletionHandler:nil];
    }];
}

/* The answer is that of `curl`: three digits, and 000 when nobody answered. */
static void send(NSString* address, NSString* report, NSString* answer) {
    NSMutableURLRequest* wish = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:address]];
    wish.HTTPMethod = @"POST";
    wish.timeoutInterval = 60;
    [wish setValue:@"text/plain; charset=utf-8" forHTTPHeaderField:@"Content-Type"];
    [[NSURLSession.sharedSession uploadTaskWithRequest:wish fromFile:[NSURL fileURLWithPath:report] completionHandler:^(NSData* data, NSURLResponse* said, NSError* error) {
        (void)data;
        if (error) NSLog(@"the report did not go out: %@", error.localizedDescription);
        const NSInteger number = [said isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse*)said).statusCode : 0;
        [[NSString stringWithFormat:@"%03ld", (long)number] writeToFile:answer atomically:NO encoding:NSUTF8StringEncoding error:nil];
    }] resume];
}

// The numbers of Android: its 3 and Apple's "serious" are where the system makes the phone slower.
uint32_t phone_heat(void) {
    switch (NSProcessInfo.processInfo.thermalState) {
        case NSProcessInfoThermalStateNominal: return 0;
        case NSProcessInfoThermalStateFair: return 1;
        case NSProcessInfoThermalStateSerious: return 3;
        case NSProcessInfoThermalStateCritical: return 4;
    }
    return 0;
}

uint32_t phone_ask(uint32_t what, const char* name, const char* title, const char* words, double seconds) {
    enum { SHARE = 1, REVIEW, REMIND, FORGET, SEND };
    @autoreleasepool {
        if (what == SHARE) return share(@(name), @(words));
        if (what == REVIEW) {
            UIWindowScene* scene = front().view.window.windowScene;
            if (scene) [SKStoreReviewController requestReviewInScene:scene];
            return scene != nil;
        }
        if (what == REMIND) remind(@(name), @(title), @(words), seconds);
        if (what == FORGET) [UNUserNotificationCenter.currentNotificationCenter removePendingNotificationRequestsWithIdentifiers:@[@(name)]];
        if (what == SEND) send(@(name), @(title), @(words));
        return what <= SEND;
    }
}
