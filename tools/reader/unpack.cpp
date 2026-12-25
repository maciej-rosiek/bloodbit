#include "raw.hpp"

#include <miniz.h>

#include <iostream>
#include <memory>

namespace fs = std::filesystem;

constexpr uint64_t MOST_UNPACKED = 4ull << 30;
constexpr mz_uint MOST_FILES = 20000;

static bool safe(const std::string& name) {
    if (name.empty() || name[0] == '/' || name.size() > 400 || name.find_first_of(":\\") != std::string::npos) return false;
    for (unsigned char c : name) if (c < 32 || c == '*' || c == '?' || c == '"' || c == '<' || c == '>' || c == '|') return false;
    for (const fs::path& piece : fs::u8path(name)) if (piece == ".." || piece == ".") return false;
    return true;
}

void unpack(const fs::path& from, const fs::path& to) {
    const Bytes bytes = read_file(from);
    mz_zip_archive archive{};
    if (!mz_zip_reader_init_mem(&archive, bytes.data(), bytes.size(), 0)) throw Failure("this is no ZIP file, or it is broken");
    const std::unique_ptr<mz_zip_archive, mz_bool (*)(mz_zip_archive*)> keep(&archive, mz_zip_reader_end);
    const mz_uint count = mz_zip_reader_get_num_files(&archive);
    if (count > MOST_FILES) throw Failure("more than 20000 files in the ZIP file");
    uint64_t whole = 0;
    for (mz_uint i = 0; i < count; i++) {
        mz_zip_archive_file_stat file;
        if (!mz_zip_reader_file_stat(&archive, i, &file)) throw Failure("this ZIP file is broken");
        whole += file.m_uncomp_size;
        if (file.m_uncomp_size > MOST_BYTES || whole > MOST_UNPACKED) throw Failure("the ZIP file grows to more than 4 GB, or one file in it to more than 1 GB");
    }
    fs::create_directories(to);
    mz_uint skipped = 0;
    for (mz_uint i = 0; i < count; i++) {
        mz_zip_archive_file_stat file;
        if (!mz_zip_reader_file_stat(&archive, i, &file)) throw Failure("this ZIP file is broken");
        const bool link = (file.m_external_attr >> 28) == 0xA;
        if (file.m_is_directory) continue;
        if (!safe(file.m_filename) || link || file.m_is_encrypted || !file.m_is_supported) { skipped++; continue; }
        const fs::path place = to / fs::u8path(file.m_filename);
        fs::create_directories(place.parent_path());
        Bytes made(size_t(file.m_uncomp_size));
        if (!made.empty() && !mz_zip_reader_extract_to_mem(&archive, i, made.data(), made.size(), 0)) throw Failure("the ZIP file is broken at " + std::string(file.m_filename));
        write_file(place, made);
    }
    if (skipped > 0) std::cout << "note left out " << skipped << " files with a bad name, a link or a password\n";
}
