// The way from the game to `Asks.java`, and to `Shop.java` in place of the library of Steam in shop.c: only Java reaches these parts of Android.
#include <SDL3/SDL.h>
#include <dlfcn.h>
#include <jni.h>
#include <stdarg.h>
#include <stdint.h>
#include <string.h>

static jbyteArray bytes_of(JNIEnv* env, const void* bytes, uint64_t length) {
    jbyteArray made = (*env)->NewByteArray(env, (jsize)length);
    if (made) (*env)->SetByteArrayRegion(env, made, 0, (jsize)length, bytes);
    return made;
}

static jbyteArray word_of(JNIEnv* env, const char* text) { return bytes_of(env, text, strlen(text)); }

// A thread of the game finds only the classes of the system by name, so the class of the activity helps.
static jclass find(JNIEnv* env, const char* name) {
    jobject game = SDL_GetAndroidActivity();
    if (!game) return NULL;
    jclass own = (*env)->GetObjectClass(env, game);
    jmethodID loader_of = (*env)->GetMethodID(env, (*env)->FindClass(env, "java/lang/Class"), "getClassLoader", "()Ljava/lang/ClassLoader;");
    jobject loader = (*env)->CallObjectMethod(env, own, loader_of);
    jmethodID load = (*env)->GetMethodID(env, (*env)->GetObjectClass(env, loader), "loadClass", "(Ljava/lang/String;)Ljava/lang/Class;");
    return (*env)->CallObjectMethod(env, loader, load, (*env)->NewStringUTF(env, name));
}

static JNIEnv* enter(void) {
    JNIEnv* env = SDL_GetAndroidJNIEnv();
    return env && (*env)->PushLocalFrame(env, 16) == 0 ? env : NULL;
}

static void leave(JNIEnv* env) {
    if ((*env)->ExceptionCheck(env)) (*env)->ExceptionDescribe(env), (*env)->ExceptionClear(env);
    (*env)->PopLocalFrame(env, NULL);
}

uint32_t phone_ask(uint32_t what, const char* name, const char* title, const char* words, double seconds) {
    JNIEnv* env = enter();
    if (!env) return 0;
    jclass asks = find(env, "org.bloodbit.Asks");
    jmethodID ask = asks ? (*env)->GetStaticMethodID(env, asks, "ask", "(I[B[B[BD)Z") : NULL;
    const uint32_t done = ask && (*env)->CallStaticBooleanMethod(env, asks, ask, (jint)what, word_of(env, name), word_of(env, title), word_of(env, words), (jdouble)seconds);
    leave(env);
    return done;
}

// Android 11 is the first with these two, and the app starts on Android 9 too.
uint32_t phone_heat(void) {
    static void* (*open)(void);
    static int32_t (*status)(void*);
    static void* thermal;
    if (!open) {
        open = (void* (*)(void))dlsym(RTLD_DEFAULT, "AThermal_acquireManager");
        status = (int32_t (*)(void*))dlsym(RTLD_DEFAULT, "AThermal_getCurrentThermalStatus");
        if (open && status) thermal = open();
    }
    const int32_t heat = thermal ? status(thermal) : 0;
    return heat > 0 ? (uint32_t)heat : 0;
}

void phone_pace(void* surface, float frames) {
    int32_t (*set)(void*, float, int8_t) = (int32_t (*)(void*, float, int8_t))dlsym(RTLD_DEFAULT, "ANativeWindow_setFrameRate");
    if (set && surface) set(surface, frames, 0);
}

static jclass shop;

static int32_t told(JNIEnv* env, const char* method, const char* form, ...) {
    if (!env) return 0;
    jmethodID one = (*env)->GetStaticMethodID(env, shop, method, form);
    va_list given;
    va_start(given, form);
    const jint answer = one ? (*env)->CallStaticIntMethodV(env, shop, one, given) : 0;
    va_end(given);
    const int32_t broken = (*env)->ExceptionCheck(env);
    leave(env);
    return broken ? 0 : answer;
}

static uint64_t text_from(JNIEnv* env, const char* method, const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) {
    if (!env) return 0;
    jmethodID one = (*env)->GetStaticMethodID(env, shop, method, name ? "([B)[B" : "()[B");
    jbyteArray bytes = !one ? NULL : name ? (*env)->CallStaticObjectMethod(env, shop, one, bytes_of(env, name, length)) : (*env)->CallStaticObjectMethod(env, shop, one);
    const uint64_t size = bytes && !(*env)->ExceptionCheck(env) ? (uint64_t)(*env)->GetArrayLength(env, bytes) : 0;
    if (size > 0) (*env)->GetByteArrayRegion(env, bytes, 0, (jsize)(size < room ? size : room), (jbyte*)to);
    leave(env);
    return size;
}

static uint64_t fit(uint64_t size, uint64_t room) { return size < room ? size : room; }

/* 3: the shop of Google is there. */
int32_t window_shop_open(const uint8_t* path, uint64_t length) {
    (void)path, (void)length;
    JNIEnv* env = enter();
    if (!env) return 0;
    if (!shop) shop = (*env)->NewGlobalRef(env, find(env, "org.bloodbit.Shop"));
    leave(env);
    return shop ? told(enter(), "open", "()I") : 0;
}

uint64_t window_shop_trouble(uint8_t* text, uint64_t room) { (void)text, (void)room; return 0; }
void window_shop_turn(void) {}
void window_shop_close(void) {}

/* Google has no such statistics. The game keeps them, and their achievements come by `window_shop_award`. */
int32_t window_shop_count(const uint8_t* name, uint64_t length, double value) { (void)name, (void)length, (void)value; return 1; }

int32_t window_shop_award(const uint8_t* name, uint64_t length) {
    JNIEnv* env = enter();
    return env ? told(env, "award", "([B)I", bytes_of(env, name, length)) : 0;
}

/* The Play Console says for each leaderboard whether less is better. */
int32_t window_shop_score(const uint8_t* name, uint64_t length, int32_t points, uint32_t low) {
    (void)low;
    JNIEnv* env = enter();
    return env ? told(env, "score", "([BI)I", bytes_of(env, name, length), (jint)points) : 0;
}

int32_t window_shop_keep(const uint8_t* name, uint64_t length, const uint8_t* bytes, uint64_t count) {
    JNIEnv* env = enter();
    return env ? told(env, "keep", "([B[B)I", bytes_of(env, name, length), bytes_of(env, bytes, count)) : 0;
}

uint64_t window_shop_kept(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) { return text_from(enter(), "kept", name, length, to, room); }

void window_shop_sell(const uint8_t* names, uint64_t length) {
    JNIEnv* env = enter();
    if (env) told(env, "sell", "([B)I", bytes_of(env, names, length));
}

uint64_t window_shop_price(const uint8_t* name, uint64_t length, uint8_t* to, uint64_t room) { return fit(text_from(enter(), "price", name, length, to, room), room); }

int32_t window_shop_buy(const uint8_t* name, uint64_t length) {
    JNIEnv* env = enter();
    return env ? told(env, "buy", "([B)I", bytes_of(env, name, length)) : 0;
}

void window_shop_restore(void) { told(enter(), "restore", "()I"); }

uint64_t window_shop_sale(uint8_t* to, uint64_t room) { return fit(text_from(enter(), "sale", NULL, 0, to, room), room); }

void window_shop_settle(const uint8_t* id, uint64_t length) {
    JNIEnv* env = enter();
    if (env) told(env, "settle", "([B)I", bytes_of(env, id, length));
}
