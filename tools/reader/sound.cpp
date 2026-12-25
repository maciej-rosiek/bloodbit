#include "raw.hpp"

#define DR_MP3_IMPLEMENTATION
#define DR_MP3_NO_STDIO
#include <dr_mp3.h>
#define DR_FLAC_IMPLEMENTATION
#define DR_FLAC_NO_STDIO
#include <dr_flac.h>
#define DR_WAV_IMPLEMENTATION
#define DR_WAV_NO_STDIO
#include <dr_wav.h>
#define STB_VORBIS_NO_STDIO
#define STB_VORBIS_NO_PUSHDATA_API
#include <stb_vorbis.c>
#include <vorbis/vorbisenc.h>

#include <algorithm>
#include <cmath>
#include <iostream>
#include <memory>

namespace fs = std::filesystem;

namespace {
struct Sound {
    unsigned channels = 0, rate = 0;
    uint64_t frames = 0;
    std::vector<float> numbers;
};

void take(Sound& to, float* from, void (*release)(void*)) {
    const std::unique_ptr<float, void (*)(void*)> keep(from, release);
    if (!from || to.frames == 0 || to.channels == 0) throw Failure("this sound is broken or empty");
    if (to.frames > MOST_BYTES / to.channels / 4) throw Failure("this sound is too long");
    to.numbers.assign(from, from + to.frames * to.channels);
}

void check_ogg(const Bytes& bytes) {
    int wrong = 0;
    stb_vorbis* reader = stb_vorbis_open_memory(bytes.data(), int(bytes.size()), &wrong, nullptr);
    if (!reader) throw Failure("this Ogg file has no Vorbis sound (Opus has no reader)");
    const stb_vorbis_info info = stb_vorbis_get_info(reader);
    const float seconds = stb_vorbis_stream_length_in_seconds(reader);
    stb_vorbis_close(reader);
    std::cout << "seconds " << seconds << "\nchannels " << info.channels << "\nrate " << info.sample_rate << "\n";
}

Bytes pack_ogg(const Sound& sound) {
    vorbis_info info;
    vorbis_info_init(&info);
    if (vorbis_encode_init_vbr(&info, long(sound.channels), long(sound.rate), 0.5f) != 0) throw Failure("no Ogg file can have " + std::to_string(sound.rate) + " numbers a second");
    vorbis_comment comment;
    vorbis_comment_init(&comment);
    vorbis_dsp_state state;
    vorbis_block block;
    vorbis_analysis_init(&state, &info);
    vorbis_block_init(&state, &block);
    ogg_stream_state stream;
    ogg_stream_init(&stream, 1);
    Bytes made;
    ogg_page page;
    const auto keep_page = [&] {
        made.insert(made.end(), page.header, page.header + page.header_len);
        made.insert(made.end(), page.body, page.body + page.body_len);
    };
    ogg_packet packets[3];
    vorbis_analysis_headerout(&state, &comment, &packets[0], &packets[1], &packets[2]);
    for (ogg_packet& packet : packets) ogg_stream_packetin(&stream, &packet);
    while (ogg_stream_flush(&stream, &page)) keep_page();
    for (uint64_t at = 0; at <= sound.frames;) {
        const uint64_t count = std::min<uint64_t>(1024, sound.frames - at);
        if (count > 0) {
            float** room = vorbis_analysis_buffer(&state, int(count));
            for (uint64_t i = 0; i < count; i++) for (unsigned c = 0; c < sound.channels; c++) room[c][i] = sound.numbers[(at + i) * sound.channels + c];
        }
        vorbis_analysis_wrote(&state, int(count));
        while (vorbis_analysis_blockout(&state, &block) == 1) {
            vorbis_analysis(&block, nullptr);
            vorbis_bitrate_addblock(&block);
            ogg_packet packet;
            while (vorbis_bitrate_flushpacket(&state, &packet)) {
                ogg_stream_packetin(&stream, &packet);
                while (ogg_stream_pageout(&stream, &page)) keep_page();
            }
        }
        if (count == 0) break;
        at += count;
    }
    while (ogg_stream_flush(&stream, &page)) keep_page();
    ogg_stream_clear(&stream);
    vorbis_block_clear(&block);
    vorbis_dsp_clear(&state);
    vorbis_comment_clear(&comment);
    vorbis_info_clear(&info);
    return made;
}
}

void read_sound(const fs::path& from, const fs::path& to) {
    const Bytes bytes = read_file(from);
    if (bytes.size() < 12) throw Failure("this sound is broken or empty");
    const std::string sign(bytes.begin(), bytes.begin() + 4);
    if (sign == "OggS") {
        check_ogg(bytes);
        write_file(to, bytes);
        return;
    }
    Sound sound;
    if (sign == "fLaC") {
        drflac_uint64 frames = 0;
        float* made = drflac_open_memory_and_read_pcm_frames_f32(bytes.data(), bytes.size(), &sound.channels, &sound.rate, &frames, nullptr);
        sound.frames = frames;
        take(sound, made, [](void* p) { drflac_free(p, nullptr); });
    } else if (sign == "RIFF" || sign == "RIFX" || sign == "FORM") {
        drwav_uint64 frames = 0;
        float* made = drwav_open_memory_and_read_pcm_frames_f32(bytes.data(), bytes.size(), &sound.channels, &sound.rate, &frames, nullptr);
        sound.frames = frames;
        take(sound, made, [](void* p) { drwav_free(p, nullptr); });
    } else {
        drmp3_config config{};
        drmp3_uint64 frames = 0;
        float* made = drmp3_open_memory_and_read_pcm_frames_f32(bytes.data(), bytes.size(), &config, &frames, nullptr);
        sound.channels = config.channels;
        sound.rate = config.sampleRate;
        sound.frames = frames;
        take(sound, made, [](void* p) { drmp3_free(p, nullptr); });
    }
    if (sound.channels > 2) {
        std::vector<float> two(sound.frames * 2);
        for (uint64_t i = 0; i < sound.frames; i++) for (unsigned c = 0; c < 2; c++) two[i * 2 + c] = sound.numbers[i * sound.channels + c];
        sound.numbers = std::move(two);
        sound.channels = 2;
        std::cout << "note kept only 2 channels\n";
    }
    for (float& value : sound.numbers) value = std::isfinite(value) ? std::clamp(value, -1.0f, 1.0f) : 0;
    write_file(to, pack_ogg(sound));
    std::cout << "seconds " << double(sound.frames) / sound.rate << "\nchannels " << sound.channels << "\nrate " << sound.rate << "\n";
}
