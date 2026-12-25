/// Damages real files in thousands of ways and reads them. Data or an error is good; a crash or a hang is a fault.
#include "raw.hpp"

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <iostream>
#include <random>

#include <csignal>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>

namespace fs = std::filesystem;

constexpr unsigned MOST_SECONDS = 20;

static std::string task_of(const std::string& kind) {
    for (const char* one : {".glb", ".gltf", ".fbx", ".obj", ".stl", ".ply"}) if (kind == one) return "model";
    for (const char* one : {".wav", ".mp3", ".flac"}) if (kind == one) return "sound";
    for (const char* one : {".ttf", ".otf"}) if (kind == one) return "font";
    for (const char* one : {".hdr", ".exr"}) if (kind == one) return "light";
    return kind == ".zip" ? "unpack" : "picture";
}

static Bytes damaged(const Bytes& whole, uint64_t seed) {
    std::mt19937_64 chance(seed);
    const auto below = [&](size_t end) { return size_t(chance() % end); };
    Bytes made = whole;
    const uint8_t extremes[] = {0, 1, 127, 128, 254, 255};
    for (size_t faults = 1 + below(8); faults > 0 && !made.empty(); faults--) {
        const size_t at = below(below(2) == 0 ? std::min<size_t>(made.size(), 512) : made.size()), end = std::min(made.size(), at + 1 + below(64));
        switch (below(8)) {
            case 0: if (below(4) == 0) made.resize(at); break;
            case 1: made.erase(made.begin() + std::ptrdiff_t(at), made.begin() + std::ptrdiff_t(end)); break;
            case 2: { const Bytes piece(made.begin() + std::ptrdiff_t(at), made.begin() + std::ptrdiff_t(end)); made.insert(made.begin() + std::ptrdiff_t(at), piece.begin(), piece.end()); break; }
            case 3: case 4: made[at] = extremes[below(6)]; break;
            case 5: for (size_t i = at; i < std::min(made.size(), at + 4); i++) made[i] = 255; break;
            case 6: made[at] ^= uint8_t(1u << below(8)); break;
            default: made[at] = uint8_t(below(256));
        }
    }
    return made;
}

struct Seen { uint64_t next, good; };

/// Reads the files from `seen.next` on in a process of its own, until all are done or one ends the process.
static int child(const fs::path& file, const Bytes& whole, uint64_t count, const fs::path& folder, Seen* seen) {
    const pid_t made = fork();
    if (made == 0) {
        const std::string task = task_of(file.extension().u8string());
        const fs::path from = file.parent_path() / ("." + folder.filename().u8string() + file.extension().u8string()), to = folder / "made";
        if (!std::freopen("/dev/null", "w", stdout)) _exit(9);
#ifndef __SANITIZE_ADDRESS__
        const rlimit room{rlim_t(4) << 30, rlim_t(4) << 30};
        setrlimit(RLIMIT_AS, &room);
#endif
        for (; seen->next < count; seen->next++) {
            write_file(from, damaged(whole, seen->next));
            alarm(MOST_SECONDS);
            try { read_task(task, from, to, 64, file.parent_path()); seen->good++; } catch (const std::exception&) {}
            alarm(0);
        }
        fs::remove(from);
        _exit(0);
    }
    int state = 0;
    waitpid(made, &state, 0);
    return state;
}

int main(int count, char** words) {
    if (count < 4) { std::fputs("bloodbit-break COUNT EMPTY_FOLDER FILE...\n", stderr); return 2; }
    const uint64_t each = std::strtoull(words[1], nullptr, 10);
    const fs::path folder = words[2];
    int faults = 0;
    void* const shared = mmap(nullptr, sizeof(Seen), PROT_READ | PROT_WRITE, MAP_SHARED | MAP_ANONYMOUS, -1, 0);
    if (shared == MAP_FAILED) return 2;
    for (int i = 3; i < count; i++) {
        const fs::path file = words[i];
        const Bytes whole = read_file(file);
        Seen* const seen = new (shared) Seen{0, 0};
        int own = 0;
        while (seen->next < each) {
            std::cout.flush();
            const int state = child(file, whole, each, folder, seen);
            if (WIFEXITED(state) && WEXITSTATUS(state) == 0) break;
            const std::string kept = "broken-" + std::to_string(seen->next) + file.extension().u8string();
            write_file(folder / kept, damaged(whole, seen->next));
            std::cout << file.filename().u8string() << ": " << (WIFSIGNALED(state) ? WTERMSIG(state) == SIGALRM ? "hangs" : strsignal(WTERMSIG(state)) : "ends") << " at " << kept << "\n";
            seen->next++;
            if (++own >= 20) break;
        }
        std::cout << file.filename().u8string() << ": " << seen->next << " broken files, " << seen->good << " gave data, " << own << " faults" << std::endl;
        faults += own;
    }
    return faults > 0 ? 1 : 0;
}
