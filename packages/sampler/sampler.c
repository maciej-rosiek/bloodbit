#ifdef __linux__
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <string.h>

#if defined(__linux__) || defined(__APPLE__)
#include <dlfcn.h>
#include <pthread.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/time.h>
#include <ucontext.h>
#ifdef __linux__
#include <elf.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

#define ROOM (1u << 20)
#define DEEP 48

static uint64_t *notes;
static uint32_t used;
static pthread_t asked;
static uintptr_t top;
static struct sigaction before;

static void registers(void *context, uintptr_t *at, uintptr_t *frame, uintptr_t *stack) {
    ucontext_t *all = context;
#if defined(__linux__) && defined(__x86_64__)
    *at = (uintptr_t)all->uc_mcontext.gregs[REG_RIP];
    *frame = (uintptr_t)all->uc_mcontext.gregs[REG_RBP];
    *stack = (uintptr_t)all->uc_mcontext.gregs[REG_RSP];
#elif defined(__linux__) && defined(__aarch64__)
    *at = all->uc_mcontext.pc;
    *frame = all->uc_mcontext.regs[29];
    *stack = all->uc_mcontext.sp;
#elif defined(__APPLE__) && defined(__x86_64__)
    *at = all->uc_mcontext->__ss.__rip;
    *frame = all->uc_mcontext->__ss.__rbp;
    *stack = all->uc_mcontext->__ss.__rsp;
#elif defined(__APPLE__)
    *at = __darwin_arm_thread_state64_get_pc(all->uc_mcontext->__ss);
    *frame = __darwin_arm_thread_state64_get_fp(all->uc_mcontext->__ss);
    *stack = __darwin_arm_thread_state64_get_sp(all->uc_mcontext->__ss);
#else
    *at = *frame = *stack = 0;
#endif
}

static void note(int number, siginfo_t *info, void *context) {
    (void)number;
    (void)info;
    uint32_t start = __atomic_fetch_add(&used, DEEP + 2, __ATOMIC_RELAXED);
    if (start + DEEP + 2 > ROOM) return;
    uintptr_t at, frame, stack;
    registers(context, &at, &frame, &stack);
    int mine = pthread_equal(pthread_self(), asked);
    uint32_t count = 0;
    notes[start + 2 + count++] = at;
    while (mine && count < DEEP && frame >= stack && frame + 16 <= top && frame % 8 == 0) {
        uintptr_t next = ((uintptr_t *)frame)[0];
        notes[start + 2 + count++] = ((uintptr_t *)frame)[1] - 1;
        if (next <= frame) break;
        frame = next;
    }
    notes[start] = (uint64_t)mine;
    notes[start + 1] = count;
}

int32_t sampler_start(uint32_t each) {
    if (!notes) notes = malloc(ROOM * sizeof *notes);
    if (!notes) return 0;
    used = 0;
    asked = pthread_self();
#ifdef __linux__
    pthread_attr_t shape;
    void *low;
    size_t size;
    if (pthread_getattr_np(asked, &shape)) return 0;
    pthread_attr_getstack(&shape, &low, &size);
    pthread_attr_destroy(&shape);
    top = (uintptr_t)low + size;
#else
    top = (uintptr_t)pthread_get_stackaddr_np(asked);
#endif
    struct sigaction wish = {0};
    wish.sa_sigaction = note;
    wish.sa_flags = SA_SIGINFO | SA_RESTART;
    sigemptyset(&wish.sa_mask);
    if (sigaction(SIGPROF, &wish, &before)) return 0;
    struct itimerval pace = {{0, (int)each}, {0, (int)each}};
    return setitimer(ITIMER_PROF, &pace, 0) == 0;
}

/* The next signal can be on its way, so it is ignored from here on, and not given back to the old handler, which would end the program. */
uint64_t sampler_stop(void) {
    struct itimerval none = {{0, 0}, {0, 0}};
    setitimer(ITIMER_PROF, &none, 0);
    signal(SIGPROF, SIG_IGN);
    uint32_t end = __atomic_load_n(&used, __ATOMIC_RELAXED);
    return (end < ROOM ? end : ROOM) / (DEEP + 2);
}

/* Of one sample: whether it is of the thread that asked, and the addresses, the innermost first. */
uint64_t sampler_read(uint64_t index, uint32_t *mine, uint64_t *to, uint64_t room) {
    uint64_t *from = notes + index * (DEEP + 2);
    uint64_t count = from[1] < room ? from[1] : room;
    *mine = (uint32_t)from[0];
    memcpy(to, from + 2, count * sizeof *to);
    return count;
}

void sampler_free(void) {
    free(notes);
    notes = 0;
}

#ifdef __linux__
static struct { char path[512]; const uint8_t *bytes; size_t size; } files[64];
static int known;

static const uint8_t *file_of(const char *path, size_t *size) {
    for (int i = 0; i < known; i++) if (!strcmp(files[i].path, path)) { *size = files[i].size; return files[i].bytes; }
    if (known == 64) return 0;
    int file = open(path, O_RDONLY);
    if (file < 0) file = open("/proc/self/exe", O_RDONLY);
    struct stat facts;
    const uint8_t *bytes = 0;
    if (file >= 0 && !fstat(file, &facts)) {
        void *all = mmap(0, (size_t)facts.st_size, PROT_READ, MAP_PRIVATE, file, 0);
        if (all != MAP_FAILED) bytes = all;
    }
    if (file >= 0) close(file);
    strncpy(files[known].path, path, sizeof files[known].path - 1);
    files[known].bytes = bytes;
    files[known].size = bytes ? (size_t)facts.st_size : 0;
    *size = files[known].size;
    known++;
    return bytes;
}

static const char *symbol_in(const char *path, uintptr_t base, uintptr_t at) {
    size_t size;
    const uint8_t *bytes = file_of(path, &size);
    if (!bytes || size < sizeof(Elf64_Ehdr) || memcmp(bytes, ELFMAG, SELFMAG)) return 0;
    const Elf64_Ehdr *head = (const Elf64_Ehdr *)bytes;
    uint64_t place = head->e_type == ET_EXEC ? at : at - base;
    if (head->e_shoff + (uint64_t)head->e_shnum * sizeof(Elf64_Shdr) > size) return 0;
    const Elf64_Shdr *parts = (const Elf64_Shdr *)(bytes + head->e_shoff);
    for (int i = 0; i < head->e_shnum; i++) {
        if (parts[i].sh_type != SHT_SYMTAB || parts[i].sh_offset + parts[i].sh_size > size) continue;
        const Elf64_Sym *all = (const Elf64_Sym *)(bytes + parts[i].sh_offset);
        const Elf64_Shdr *names = &parts[parts[i].sh_link];
        for (uint64_t k = 0; k < parts[i].sh_size / sizeof *all; k++) {
            if (ELF64_ST_TYPE(all[k].st_info) == STT_FUNC && place >= all[k].st_value && place < all[k].st_value + all[k].st_size) return (const char *)bytes + names->sh_offset + all[k].st_name;
        }
    }
    return 0;
}
#endif

/* The name of the function at an address, or the file it is in between < and >. */
uint64_t sampler_name(uint64_t at, uint8_t *to, uint64_t room) {
    Dl_info found;
    if (!dladdr((void *)(uintptr_t)at, &found) || !found.dli_fname) return 0;
    const char *name = found.dli_sname;
#ifdef __linux__
    const char *better = symbol_in(found.dli_fname, (uintptr_t)found.dli_fbase, (uintptr_t)at);
    if (better) name = better;
#endif
    const char *file = strrchr(found.dli_fname, '/');
    file = file ? file + 1 : found.dli_fname;
    int lonely = !name || strncmp(name, "blood$", 6) != 0;
    const char *text = lonely ? file : name;
    uint64_t length = strlen(text);
    if (length + 2 > room) length = room - 2;
    if (!lonely) { memcpy(to, text, length); return length; }
    to[0] = '<';
    memcpy(to + 1, text, length);
    to[length + 1] = '>';
    return length + 2;
}

/* The files that were read for the names. */
void sampler_forget(void) {
#ifdef __linux__
    for (int i = 0; i < known; i++) if (files[i].bytes) munmap((void *)files[i].bytes, files[i].size);
    known = 0;
#endif
}
#else
int32_t sampler_start(uint32_t each) { (void)each; return 0; }
uint64_t sampler_stop(void) { return 0; }
uint64_t sampler_read(uint64_t index, uint32_t *mine, uint64_t *to, uint64_t room) { (void)index; (void)to; (void)room; *mine = 0; return 0; }
void sampler_free(void) {}
uint64_t sampler_name(uint64_t at, uint8_t *to, uint64_t room) { (void)at; (void)to; (void)room; return 0; }
void sampler_forget(void) {}
#endif
