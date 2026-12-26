/* Game Center and iCloud, in place of the library of Steam in shop.c. Only Objective-C reaches these parts of iOS, so this is not Blood.
   `BloodbitShop` in Info.plist says what the profile of the app allows: `tools/bit pack NAME ios` writes it. Without it nothing here asks the player for anything. */
#import <GameKit/GameKit.h>
#import <UIKit/UIKit.h>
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

/* 2: the shop of Apple is there. 0: the app may use none of it. */
int32_t window_shop_open(const uint8_t* path, uint64_t length) {
    (void)path, (void)length;
    @autoreleasepool {
        NSArray* wished = [NSBundle.mainBundle objectForInfoDictionaryKey:@"BloodbitShop"];
        if (![wished isKindOfClass:NSArray.class]) return 0;
        games = [wished containsObject:@"games"], cloud = [wished containsObject:@"cloud"];
        if (!games && !cloud) return 0;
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
    return games;
}

/* Game Center has no statistics. The game keeps them, and their achievements come by `window_shop_award`. */
int32_t window_shop_count(const uint8_t* name, uint64_t length, double value) { (void)name, (void)length, (void)value; return games; }

/* App Store Connect says for each leaderboard whether less is better. */
int32_t window_shop_score(const uint8_t* name, uint64_t length, int32_t points, uint32_t low) {
    @autoreleasepool {
        if (!games) return 0;
        NSString* board = word_of(name, length);
        NSNumber* old = scores[board];
        if (!old || (low ? points < old.intValue : points > old.intValue)) scores[board] = @(points);
        return 1;
    }
}

/* iCloud keeps up to one megabyte for a game. */
int32_t window_shop_keep(const uint8_t* name, uint64_t length, const uint8_t* bytes, uint64_t count) {
    if (!cloud) return 0;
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

void window_shop_close(void) { @autoreleasepool { send_waiting(); } }
