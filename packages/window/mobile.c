// SDL owns the process entry point. Blood expects argv and the environment.
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <stdlib.h>
#include <unistd.h>
#ifdef SDL_PLATFORM_ANDROID
#include <android/log.h>
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#endif

extern int bloodbit_game(int, char **, char **);
extern char **environ;

#ifdef SDL_PLATFORM_ANDROID
static char last_words[512];
static int spoken[2];

// Android throws away what a program writes, so it goes to the log of the system. SDL_Log writes to both.
// It reads without a FILE: the end of a program flushes all of them, and would wait for ever for one that this thread holds.
static void *pass_words(void *nothing) {
    (void)nothing;
    char line[sizeof(last_words)];
    size_t length = 0;
    char part[512];
    for (ssize_t count; (count = read(spoken[0], part, sizeof(part))) > 0;) {
        for (ssize_t i = 0; i < count; i++) {
            bool ends = part[i] == '\n';
            if (!ends) line[length++] = part[i];
            if (!length || (!ends && length < sizeof(line) - 1)) continue;
            line[length] = 0;
            length = 0;
            __android_log_write(ANDROID_LOG_INFO, "bloodbit", line);
            memcpy(last_words, line, sizeof(line));
        }
    }
    return NULL;
}

static void take_words(void) {
    pthread_t thread;
    if (pipe(spoken)) return;
    setvbuf(stdout, NULL, _IOLBF, 0);
    dup2(spoken[1], STDOUT_FILENO);
    dup2(spoken[1], STDERR_FILENO);
    close(spoken[1]);
    pthread_create(&thread, NULL, pass_words, NULL);
    pthread_detach(thread);
}
#endif

int main(int argc, char **argv) {
#ifdef SDL_PLATFORM_ANDROID
    take_words();
    const char *home = SDL_GetAndroidInternalStoragePath();
    if (!home || chdir(home) || chdir("game")) return 1;
    setenv("XDG_DATA_HOME", home, 1);
#else
    const char *base = SDL_GetBasePath();
    if (!base || chdir(base) || chdir("game")) return 1;
    char *home = SDL_GetPrefPath("bloodbit", "game");
    if (!home) return 1;
    setenv("XDG_DATA_HOME", home, 1);
    SDL_free(home);
#if TARGET_OS_SIMULATOR
    // The card of the simulator stops the game when MoltenVK writes a set of bindings into a Metal argument buffer.
    setenv("MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS", "0", 1);
#endif
#endif
    setenv("BLOODBIT_RESOURCES", ".", 1);
    int status = bloodbit_game(argc, argv, environ);
    SDL_Log("bloodbit exited with %d", status);
#ifdef SDL_PLATFORM_ANDROID
    if (status) {
        SDL_Delay(100);
        // 4 is gpu.Error.code for a card that no game can use.
        bool no_card = status == 4;
        SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, no_card ? "This phone cannot run the game" : "The game cannot go on",
            no_card ? "Its graphics card or its version of Android is too old: the game needs Vulkan 1.2." : last_words, NULL);
    }
#endif
    return status;
}
