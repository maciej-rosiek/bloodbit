/* Achievements, statistics, leaderboards and files in the cloud of Steam. The library comes from the Steamworks SDK of the developer of a game and is opened while the program runs,
   so nothing of the SDK is here. Without the library beside the program nothing happens. */
#include <SDL3/SDL.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

typedef uint64_t Call;

static struct {
    SDL_SharedObject* library;
    void *stats, *storage, *utils;
    void (*run)(void);
    void (*shutdown)(void);
    bool (*set_award)(void*, const char*);
    bool (*store)(void*);
    bool (*set_whole)(void*, const char*, int32_t);
    bool (*set_real)(void*, const char*, float);
    Call (*find_board)(void*, const char*, int, int);
    Call (*put_score)(void*, uint64_t, int, int32_t, const int32_t*, int);
    bool (*done)(void*, Call, bool*);
    bool (*answer)(void*, Call, void*, int, int, bool*);
    bool (*write)(void*, const char*, const void*, int32_t);
    int32_t (*read)(void*, const char*, void*, int32_t);
    bool (*exists)(void*, const char*);
    int32_t (*size)(void*, const char*);
    bool changed;
} steam;

#define WAITING 32
static struct { Call call; int32_t points; } scores[WAITING];
static char trouble[1200];

#ifdef _WIN32
#pragma pack(push, 8)
#else
#pragma pack(push, 4)
#endif
typedef struct { uint64_t board; uint8_t found; } BoardFound;
#pragma pack(pop)
#define BOARD_FOUND 1104

static bool find(void* to, const char* name) {
    SDL_FunctionPointer found = SDL_LoadFunction(steam.library, name);
    memcpy(to, &found, sizeof found);
    return found != NULL;
}

/* The newest form of a part that the library has. */
static void* part(const char* name, int newest, int oldest) {
    for (int version = newest; version >= oldest; version--) {
        char whole[96];
        SDL_snprintf(whole, sizeof whole, "%s_v%03d", name, version);
        void* (*get)(void) = NULL;
        if (find(&get, whole)) return get();
    }
    return NULL;
}

static void spell(char* to, size_t room, const uint8_t* text, uint64_t length) {
    size_t count = length < room - 1 ? (size_t)length : room - 1;
    memcpy(to, text, count);
    to[count] = 0;
}

static int32_t no_shop(const char* why) {
    SDL_snprintf(trouble, sizeof trouble, "%s", why);
    if (steam.library) SDL_UnloadObject(steam.library);
    memset(&steam, 0, sizeof steam);
    return -1;
}

/* 1: Steam is there. 0: the library is not. -1: it is, but does not work; `window_shop_trouble` says why. */
int32_t window_shop_open(const uint8_t* path, uint64_t length) {
    char file[2048];
    spell(file, sizeof file, path, length);
    if (steam.library) return 1;
    if (!SDL_GetPathInfo(file, NULL)) return 0;
    steam.library = SDL_LoadObject(file);
    if (!steam.library) return no_shop(SDL_GetError());
    int (*open)(char*) = NULL;
    if (!find(&open, "SteamAPI_InitFlat")) return no_shop("the Steamworks library is older than version 1.58");
    char words[1024] = {0};
    if (open(words) != 0) return no_shop(words[0] ? words : "Steam does not answer");
    steam.stats = part("SteamAPI_SteamUserStats", 19, 13);
    steam.storage = part("SteamAPI_SteamRemoteStorage", 19, 14);
    steam.utils = part("SteamAPI_SteamUtils", 16, 9);
    bool whole = steam.stats && steam.storage && steam.utils
        && find(&steam.run, "SteamAPI_RunCallbacks") && find(&steam.shutdown, "SteamAPI_Shutdown")
        && find(&steam.set_award, "SteamAPI_ISteamUserStats_SetAchievement") && find(&steam.store, "SteamAPI_ISteamUserStats_StoreStats")
        && find(&steam.set_whole, "SteamAPI_ISteamUserStats_SetStatInt32") && find(&steam.set_real, "SteamAPI_ISteamUserStats_SetStatFloat")
        && find(&steam.find_board, "SteamAPI_ISteamUserStats_FindOrCreateLeaderboard") && find(&steam.put_score, "SteamAPI_ISteamUserStats_UploadLeaderboardScore")
        && find(&steam.done, "SteamAPI_ISteamUtils_IsAPICallCompleted") && find(&steam.answer, "SteamAPI_ISteamUtils_GetAPICallResult")
        && find(&steam.write, "SteamAPI_ISteamRemoteStorage_FileWrite") && find(&steam.read, "SteamAPI_ISteamRemoteStorage_FileRead")
        && find(&steam.exists, "SteamAPI_ISteamRemoteStorage_FileExists") && find(&steam.size, "SteamAPI_ISteamRemoteStorage_GetFileSize");
    return whole ? 1 : no_shop("the Steamworks library has other parts than bloodbit knows");
}

uint64_t window_shop_trouble(uint8_t* text, uint64_t room) {
    uint64_t length = strlen(trouble);
    memcpy(text, trouble, length < room ? length : room);
    return length;
}

/* Once a frame. */
void window_shop_turn(void) {
    if (!steam.library) return;
    steam.run();
    for (int i = 0; i < WAITING; i++) {
        bool failed = false;
        if (!scores[i].call || !steam.done(steam.utils, scores[i].call, &failed)) continue;
        BoardFound found = {0};
        if (!failed && steam.answer(steam.utils, scores[i].call, &found, sizeof found, BOARD_FOUND, &failed) && !failed && found.found)
            steam.put_score(steam.stats, found.board, 1, scores[i].points, NULL, 0);
        scores[i].call = 0;
    }
    if (steam.changed && steam.store(steam.stats)) steam.changed = false;
}

int32_t window_shop_award(const uint8_t* name, uint64_t length) {
    char word[256];
    spell(word, sizeof word, name, length);
    if (!steam.library || !steam.set_award(steam.stats, word)) return 0;
    steam.changed = true;
    return 1;
}

int32_t window_shop_count(const uint8_t* name, uint64_t length, double value) {
    char word[256];
    spell(word, sizeof word, name, length);
    if (!steam.library) return 0;
    if (!steam.set_whole(steam.stats, word, (int32_t)value) && !steam.set_real(steam.stats, word, (float)value)) return 0;
    steam.changed = true;
    return 1;
}

int32_t window_shop_score(const uint8_t* name, uint64_t length, int32_t points, uint32_t low) {
    char word[256];
    spell(word, sizeof word, name, length);
    if (!steam.library) return 0;
    for (int i = 0; i < WAITING; i++) {
        if (scores[i].call) continue;
        scores[i].call = steam.find_board(steam.stats, word, low ? 1 : 2, 1);
        scores[i].points = points;
        return scores[i].call != 0;
    }
    return 0;
}

int32_t window_shop_keep(const uint8_t* name, uint64_t length, const uint8_t* bytes, uint64_t count) {
    char word[256];
    spell(word, sizeof word, name, length);
    return steam.library && count > 0 && count < INT32_MAX && steam.write(steam.storage, word, bytes, (int32_t)count);
}

/* How many bytes the file has, 0 when it is not there. They go to `to` when it has the room for them. */
uint64_t window_shop_kept(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) {
    char word[256];
    spell(word, sizeof word, name, length);
    if (!steam.library || !steam.exists(steam.storage, word)) return 0;
    int32_t size = steam.size(steam.storage, word);
    if (size <= 0) return 0;
    if ((uint64_t)size <= room && steam.read(steam.storage, word, to, size) != size) return 0;
    return (uint64_t)size;
}

void window_shop_close(void) {
    if (!steam.library) return;
    if (steam.changed) steam.store(steam.stats);
    steam.run();
    steam.shutdown();
    SDL_UnloadObject(steam.library);
    memset(&steam, 0, sizeof steam);
}

/* Purchases of Steam are not here yet. */
void window_shop_sell(const uint8_t* names, uint64_t length) { (void)names, (void)length; }
uint64_t window_shop_price(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) { (void)name, (void)length, (void)to, (void)room; return 0; }
int32_t window_shop_buy(const uint8_t* name, uint64_t length) { (void)name, (void)length; return 0; }
void window_shop_restore(void) {}
uint64_t window_shop_sale(uint8_t* to, uint64_t room) { (void)to, (void)room; return 0; }
void window_shop_settle(const uint8_t* id, uint64_t length) { (void)id, (void)length; }
