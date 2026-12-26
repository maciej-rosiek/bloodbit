// SDL owns the process entry point. Blood expects argv and the environment.
#include <SDL3/SDL.h>
#include <SDL3/SDL_main.h>
#include <stdlib.h>
#include <unistd.h>

extern int bloodbit_game(int, char **, char **);
extern char **environ;

int main(int argc, char **argv) {
#ifdef SDL_PLATFORM_ANDROID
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
    return status;
}
