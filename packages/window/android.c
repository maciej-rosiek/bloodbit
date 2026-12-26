// The way from the game to `Asks.java`: only Java reaches these parts of Android.
#include <SDL3/SDL.h>
#include <jni.h>
#include <stdint.h>
#include <string.h>

static jbyteArray bytes_of(JNIEnv* env, const char* text) {
    const jsize length = (jsize)strlen(text);
    jbyteArray made = (*env)->NewByteArray(env, length);
    if (made) (*env)->SetByteArrayRegion(env, made, 0, length, (const jbyte*)text);
    return made;
}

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

uint32_t phone_ask(uint32_t what, const char* name, const char* title, const char* words, double seconds) {
    JNIEnv* env = SDL_GetAndroidJNIEnv();
    if (!env || (*env)->PushLocalFrame(env, 16)) return 0;
    jclass asks = find(env, "org.bloodbit.Asks");
    jmethodID ask = asks ? (*env)->GetStaticMethodID(env, asks, "ask", "(I[B[B[BD)Z") : NULL;
    const uint32_t done = ask && (*env)->CallStaticBooleanMethod(env, asks, ask, (jint)what, bytes_of(env, name), bytes_of(env, title), bytes_of(env, words), (jdouble)seconds);
    if ((*env)->ExceptionCheck(env)) (*env)->ExceptionDescribe(env), (*env)->ExceptionClear(env);
    (*env)->PopLocalFrame(env, NULL);
    return done;
}
