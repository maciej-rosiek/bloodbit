#include "raw.hpp"

#include <algorithm>
#include <cstdio>
#include <iostream>

#ifndef _WIN32
#include <sys/resource.h>
#endif

namespace fs = std::filesystem;

static const char* const USAGE =
    "bloodbit-read model   FILE TO MOST_PIXELS FOLDER\n"
    "bloodbit-read picture FILE TO MOST_PIXELS\n"
    "bloodbit-read light   FILE TO.hdr MOST_PIXELS\n"
    "bloodbit-read sound   FILE TO.ogg\n"
    "bloodbit-read font    FILE TO.ttf\n"
    "bloodbit-read unpack  FILE.zip FOLDER\n";

static void limit_myself() {
#ifndef _WIN32
    const rlimit none{0, 0}, seconds{180, 180}, room{rlim_t(8) << 30, rlim_t(8) << 30};
    setrlimit(RLIMIT_CORE, &none);
    setrlimit(RLIMIT_CPU, &seconds);
#ifndef __APPLE__
    setrlimit(RLIMIT_AS, &room);
#endif
#endif
}

static uint32_t side_of(const char* text) { return uint32_t(std::clamp(std::atoi(text), 4, int(MOST_SIDE))); }

int main(int count, char** words) {
    limit_myself();
    const std::string task = count > 3 ? words[1] : "";
    try {
        const fs::path from = count > 3 ? fs::u8path(words[2]) : "", to = count > 3 ? fs::u8path(words[3]) : "";
        const bool model = task == "model" && count == 6, picture = (task == "picture" || task == "light") && count == 5;
        if (model || picture || task == "sound" || task == "font" || task == "unpack") {
            read_task(task, from, to, model || picture ? side_of(words[4]) : 0, model ? fs::u8path(words[5]) : "");
        } else {
            std::fputs(USAGE, stderr);
            return 2;
        }
        return 0;
    } catch (const std::bad_alloc&) {
        std::cerr << "it needs more memory than a file may have\n";
    } catch (const std::exception& wrong) {
        std::cerr << wrong.what() << "\n";
    }
    return 1;
}
