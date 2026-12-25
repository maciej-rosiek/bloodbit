#include "raw.hpp"

#define STB_IMAGE_IMPLEMENTATION
#define STBI_NO_STDIO
#define STBI_MAX_DIMENSIONS 16384
#include <stb_image.h>
#define BCDEC_IMPLEMENTATION
#include <bcdec.h>
#include <basisu_transcoder.h>
#include <exr.h>
#include <webp/decode.h>
#include <zstd.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <memory>

namespace {
bool starts(const Bytes& bytes, const char* sign, size_t length, size_t at = 0) { return bytes.size() >= at + length && std::memcmp(bytes.data() + at, sign, length) == 0; }

const char KTX2[] = "\xABKTX 20\xBB\r\n\x1A\n";

void check_size(uint64_t width, uint64_t height) {
    if (width == 0 || height == 0) throw Failure("it has no pixels");
    if (width > MOST_SIDE || height > MOST_SIDE || width * height > (1ull << 27)) throw Failure("it is larger than 16384 pixels or 134 megapixels");
}

Picture sized(uint64_t width, uint64_t height) {
    check_size(width, height);
    Picture made;
    made.width = made.first_width = uint32_t(width);
    made.height = made.first_height = uint32_t(height);
    made.pixels.resize(size_t(width * height * 4));
    return made;
}

/// Light of any strength as colours of a screen, with the curve of Reinhard for what is brighter than white.
void take_light(Picture& to, const float* from, size_t channels) {
    to.wide_range = true;
    to.light.resize(size_t(to.width) * to.height * 3);
    for (size_t i = 0; i < to.light.size() / 3; i++) for (size_t k = 0; k < 3; k++) { const float value = from[i * channels + (channels >= 3 ? k : 0)]; to.light[i * 3 + k] = value > 0 ? std::min(value, 65000.0f) : 0; }
    for (size_t i = 0; i < size_t(to.width) * to.height; i++) {
        for (size_t k = 0; k < 3; k++) {
            float value = from[i * channels + (channels >= 3 ? k : 0)];
            if (!(value > 0)) value = 0;
            value = value * (1 + value / 16) / (1 + value);
            value = value <= 0.0031308f ? value * 12.92f : 1.055f * std::pow(value, 1 / 2.4f) - 0.055f;
            to.pixels[i * 4 + k] = uint8_t(std::clamp(value, 0.0f, 1.0f) * 255 + 0.5f);
        }
        to.pixels[i * 4 + 3] = 255;
    }
}

enum class Blocks { Bc1, Bc2, Bc3, Bc4, Bc5, Bc7 };

Picture unpack_blocks(const uint8_t* from, uint64_t size, uint32_t width, uint32_t height, Blocks kind) {
    Picture made = sized(width, height);
    const uint64_t across = (uint64_t(width) + 3) / 4, down = (uint64_t(height) + 3) / 4, step = kind == Blocks::Bc1 || kind == Blocks::Bc4 ? 8 : 16;
    if (size < across * down * step) throw Failure("it is cut off");
    for (uint64_t y = 0; y < down; y++) {
        for (uint64_t x = 0; x < across; x++, from += step) {
            uint8_t block[64];
            for (int i = 0; i < 16; i++) { block[i * 4] = block[i * 4 + 1] = 0; block[i * 4 + 2] = block[i * 4 + 3] = 255; }
            uint8_t narrow[32];
            switch (kind) {
                case Blocks::Bc1: bcdec_bc1(from, block, 16); break;
                case Blocks::Bc2: bcdec_bc2(from, block, 16); break;
                case Blocks::Bc3: bcdec_bc3(from, block, 16); break;
                case Blocks::Bc7: bcdec_bc7(from, block, 16); break;
                case Blocks::Bc4:
                    bcdec_bc4(from, narrow, 4);
                    for (int i = 0; i < 16; i++) block[i * 4] = block[i * 4 + 1] = block[i * 4 + 2] = narrow[i];
                    break;
                case Blocks::Bc5:
                    bcdec_bc5(from, narrow, 8);
                    for (int i = 0; i < 16; i++) {
                        const float a = narrow[i * 2] / 127.5f - 1, b = narrow[i * 2 + 1] / 127.5f - 1;
                        block[i * 4] = narrow[i * 2];
                        block[i * 4 + 1] = narrow[i * 2 + 1];
                        block[i * 4 + 2] = uint8_t((std::sqrt(std::max(0.0f, 1 - a * a - b * b)) + 1) * 127.5f);
                    }
                    break;
            }
            for (uint32_t row = 0; row < 4 && y * 4 + row < height; row++) {
                const size_t count = std::min<size_t>(4, width - size_t(x) * 4);
                std::memcpy(&made.pixels[((size_t(y) * 4 + row) * width + size_t(x) * 4) * 4], &block[row * 16], count * 4);
            }
        }
    }
    return made;
}

/// Blocks with light of any strength.
Picture unpack_light(const uint8_t* from, uint64_t size, uint32_t width, uint32_t height, bool below_zero) {
    Picture made = sized(width, height);
    const size_t across = (size_t(width) + 3) / 4, down = (size_t(height) + 3) / 4, row = across * 12;
    if (size < uint64_t(across) * down * 16) throw Failure("it is cut off");
    std::vector<float> wide(row * down * 4), light(size_t(width) * height * 3);
    for (size_t y = 0; y < down; y++) for (size_t x = 0; x < across; x++, from += 16) bcdec_bc6h_float(from, &wide[y * 4 * row + x * 12], int(row), below_zero);
    for (size_t y = 0; y < height; y++) std::copy_n(&wide[y * row], size_t(width) * 3, &light[y * width * 3]);
    take_light(made, light.data(), 3);
    return made;
}

Picture read_dds(const Bytes& bytes) {
    if (bytes.size() < 128) throw Failure("it is cut off");
    const auto word = [&](size_t at) { uint32_t value; std::memcpy(&value, &bytes[at], 4); return value; };
    const uint32_t height = word(12), width = word(16), flags = word(80), code = word(84);
    size_t at = 128;
    const auto named = [&](const char* name) { return std::memcmp(&code, name, 4) == 0; };
    int kind = -1;
    if (flags & 4) {
        if (named("DX10")) {
            if (bytes.size() < 148) throw Failure("it is cut off");
            const uint32_t format = word(128);
            at = 148;
            if (format >= 70 && format <= 72) kind = int(Blocks::Bc1);
            if (format >= 73 && format <= 75) kind = int(Blocks::Bc2);
            if (format >= 76 && format <= 78) kind = int(Blocks::Bc3);
            if (format == 79 || format == 80) kind = int(Blocks::Bc4);
            if (format == 82 || format == 83) kind = int(Blocks::Bc5);
            if (format >= 97 && format <= 99) kind = int(Blocks::Bc7);
            if (format >= 94 && format <= 96) return unpack_light(&bytes[at], bytes.size() - at, width, height, format == 96);
            if (format >= 27 && format <= 29) kind = 100;
            if (format == 87 || format == 91) kind = 101;
        } else if (named("DXT1")) kind = int(Blocks::Bc1);
        else if (named("DXT2") || named("DXT3")) kind = int(Blocks::Bc2);
        else if (named("DXT4") || named("DXT5")) kind = int(Blocks::Bc3);
        else if (named("ATI1") || named("BC4U")) kind = int(Blocks::Bc4);
        else if (named("ATI2") || named("BC5U")) kind = int(Blocks::Bc5);
    } else if (word(88) == 32) {
        kind = word(92) == 0xff ? 100 : 101;
    }
    if (kind < 0) throw Failure("this kind of DDS has no reader");
    if (kind < 100) return unpack_blocks(&bytes[at], bytes.size() - at, width, height, Blocks(kind));
    Picture made = sized(width, height);
    if (bytes.size() - at < made.pixels.size()) throw Failure("it is cut off");
    std::memcpy(made.pixels.data(), &bytes[at], made.pixels.size());
    if (kind == 101) for (size_t i = 0; i < made.pixels.size(); i += 4) std::swap(made.pixels[i], made.pixels[i + 2]);
    return made;
}

Picture read_ktx2(const Bytes& bytes) {
    static const bool ready = [] { basist::basisu_transcoder_init(); return true; }();
    (void)ready;
    if (bytes.size() < 104) throw Failure("it is cut off");
    uint32_t head[9];
    std::memcpy(head, &bytes[12], sizeof head);
    const uint32_t format = head[0], width = head[2], height = std::max(head[3], 1u), squeezed = head[8];
    if (format == 0) {
        basist::ktx2_transcoder reader;
        if (!reader.init(bytes.data(), uint32_t(bytes.size())) || !reader.start_transcoding()) throw Failure("this KTX2 file is broken");
        Picture made = sized(reader.get_width(), reader.get_height());
        if (reader.is_hdr()) throw Failure("KTX2 with light of any strength has no reader");
        if (!reader.transcode_image_level(0, 0, 0, made.pixels.data(), uint32_t(made.pixels.size() / 4), basist::transcoder_texture_format::cTFRGBA32)) throw Failure("this KTX2 file is broken");
        return made;
    }
    uint64_t level[3];
    std::memcpy(level, &bytes[80], sizeof level);
    check_size(width, height);
    if (level[0] > bytes.size() || level[1] > bytes.size() - level[0]) throw Failure("it is cut off");
    Bytes pixels(bytes.begin() + std::ptrdiff_t(level[0]), bytes.begin() + std::ptrdiff_t(level[0] + level[1]));
    if (squeezed == 2) {
        if (level[2] > uint64_t(width) * height * 4 + 64) throw Failure("it has a wrong size");
        Bytes wide(static_cast<size_t>(level[2]));
        const size_t made = ZSTD_decompress(wide.data(), wide.size(), pixels.data(), pixels.size());
        if (ZSTD_isError(made) || made != wide.size()) throw Failure("this KTX2 file is broken");
        pixels = std::move(wide);
    } else if (squeezed != 0) {
        throw Failure("this kind of KTX2 has no reader");
    }
    const auto blocks = [&](Blocks kind) { return unpack_blocks(pixels.data(), pixels.size(), width, height, kind); };
    if (format >= 131 && format <= 134) return blocks(Blocks::Bc1);
    if (format == 135 || format == 136) return blocks(Blocks::Bc2);
    if (format == 137 || format == 138) return blocks(Blocks::Bc3);
    if (format == 139) return blocks(Blocks::Bc4);
    if (format == 141) return blocks(Blocks::Bc5);
    if (format == 143 || format == 144) return unpack_light(pixels.data(), pixels.size(), width, height, format == 144);
    if (format == 145 || format == 146) return blocks(Blocks::Bc7);
    if (format != 37 && format != 43) throw Failure("this kind of KTX2 has no reader");
    Picture made = sized(width, height);
    if (pixels.size() < made.pixels.size()) throw Failure("it is cut off");
    std::copy_n(pixels.begin(), made.pixels.size(), made.pixels.begin());
    return made;
}

Picture read_exr(const Bytes& bytes) {
    exr_image image{};
    if (exr_load_from_memory(bytes.data(), bytes.size(), nullptr, &image) != EXR_SUCCESS || image.num_parts < 1) throw Failure("this EXR file cannot be read");
    const std::unique_ptr<exr_image, decltype(&exr_image_free)> keep(&image, exr_image_free);
    const exr_part& part = image.parts[0];
    float* numbers = nullptr;
    int width = 0, height = 0, channels = 4;
    const bool chroma = exr_part_is_luminance_chroma(&part) != 0;
    const exr_result result = chroma ? exr_part_yc_to_rgba_float(nullptr, &part, &numbers, &width, &height) : exr_part_to_rgba_float(nullptr, &part, &numbers, &width, &height, &channels);
    if (result != EXR_SUCCESS) throw Failure("this EXR file cannot be read");
    const std::unique_ptr<float, decltype(&std::free)> free_numbers(numbers, std::free);
    Picture made = sized(uint64_t(width), uint64_t(height));
    std::vector<float> light(size_t(width) * size_t(height) * 3);
    for (size_t k = 0; k < 3; k++) {
        size_t from = k;
        if (!chroma) {
            from = 0;
            for (int c = 0; c < part.header.num_channels; c++) {
                const std::string name = part.header.channels[c].name;
                if (name.substr(name.find_last_of('.') + 1) == std::string(1, "RGB"[k])) from = size_t(c);
            }
        }
        for (size_t i = 0; i < light.size() / 3; i++) light[i * 3 + k] = numbers[i * size_t(channels) + from];
    }
    take_light(made, light.data(), 3);
    return made;
}

Picture read_webp(const Bytes& bytes) {
    int width = 0, height = 0;
    if (!WebPGetInfo(bytes.data(), bytes.size(), &width, &height)) throw Failure("this WebP file is broken");
    Picture made = sized(uint64_t(width), uint64_t(height));
    if (!WebPDecodeRGBAInto(bytes.data(), bytes.size(), made.pixels.data(), made.pixels.size(), width * 4)) throw Failure("this WebP file is broken");
    return made;
}

Picture read_other(const Bytes& bytes) {
    int width = 0, height = 0, channels = 0;
    const int size = int(bytes.size());
    if (!stbi_info_from_memory(bytes.data(), size, &width, &height, &channels)) throw Failure("no reader knows this picture");
    Picture made = sized(uint64_t(width), uint64_t(height));
    if (stbi_is_hdr_from_memory(bytes.data(), size)) {
        const std::unique_ptr<float, decltype(&stbi_image_free)> light(stbi_loadf_from_memory(bytes.data(), size, &width, &height, &channels, 3), stbi_image_free);
        if (!light) throw Failure("this HDR file is broken");
        take_light(made, light.get(), 3);
        return made;
    }
    const std::unique_ptr<uint8_t, decltype(&stbi_image_free)> pixels(stbi_load_from_memory(bytes.data(), size, &width, &height, &channels, 4), stbi_image_free);
    if (!pixels) throw Failure(std::string("this picture is broken: ") + stbi_failure_reason());
    std::copy_n(pixels.get(), made.pixels.size(), made.pixels.begin());
    return made;
}

uint32_t good_side(uint32_t side, uint32_t most) {
    uint32_t good = 4;
    while (good * 2 <= most && good * 3 / 2 <= side) good *= 2;
    return good;
}
}

Picture read_picture(const Bytes& bytes, const std::string& name) {
    Picture made;
    if (starts(bytes, KTX2, 12)) made = read_ktx2(bytes);
    else if (starts(bytes, "DDS ", 4)) made = read_dds(bytes);
    else if (starts(bytes, "\x76\x2f\x31\x01", 4)) made = read_exr(bytes);
    else if (starts(bytes, "RIFF", 4) && starts(bytes, "WEBP", 4, 8)) made = read_webp(bytes);
    else made = read_other(bytes);
    made.name = name;
    return made;
}

namespace {
struct Share { uint32_t first; std::vector<float> parts; };

/// For each new pixel the old ones that it covers, or the two beside it when the picture grows.
std::vector<Share> shares(uint32_t from, uint32_t to) {
    std::vector<Share> made(to);
    const double step = double(from) / to;
    for (uint32_t i = 0; i < to; i++) {
        double low = i * step, high = (i + 1) * step;
        if (step < 1) {
            const double middle = (low + high) / 2;
            low = std::clamp(middle - 0.5, 0.0, double(from) - 1);
            high = std::min(low + 1, double(from));
        }
        made[i].first = uint32_t(low);
        for (uint32_t k = made[i].first; k < from && k < high; k++) made[i].parts.push_back(float((std::min(high, k + 1.0) - std::max(low, double(k))) / (high - low)));
    }
    return made;
}
}

/// Sides that are powers of two and not longer than `most`; the new pixels are means of the old ones, taken as light when they are colours.
void fit_picture(Picture& picture, uint32_t most, bool light) {
    const uint32_t width = good_side(picture.width, most), height = good_side(picture.height, most);
    if (width == picture.width && height == picture.height) return;
    float open[256];
    for (int i = 0; i < 256; i++) open[i] = light ? std::pow(float(i) / 255, 2.2f) : float(i) / 255;
    const std::vector<Share> across = shares(picture.width, width), down = shares(picture.height, height);
    std::vector<float> rows(size_t(width) * picture.height * 4);
    for (size_t y = 0; y < picture.height; y++) {
        for (size_t x = 0; x < width; x++) {
            float* to = &rows[(y * width + x) * 4];
            for (size_t k = 0; k < across[x].parts.size(); k++) {
                const uint8_t* from = &picture.pixels[(y * picture.width + across[x].first + k) * 4];
                for (int c = 0; c < 3; c++) to[c] += open[from[c]] * across[x].parts[k];
                to[3] += float(from[3]) / 255 * across[x].parts[k];
            }
        }
    }
    Bytes pixels(size_t(width) * height * 4);
    for (size_t y = 0; y < height; y++) {
        for (size_t x = 0; x < width; x++) {
            float sum[4]{};
            for (size_t k = 0; k < down[y].parts.size(); k++) for (size_t c = 0; c < 4; c++) sum[c] += rows[((down[y].first + k) * width + x) * 4 + c] * down[y].parts[k];
            for (size_t c = 0; c < 4; c++) pixels[(y * width + x) * 4 + c] = uint8_t(std::clamp((light && c < 3 ? std::pow(sum[c], 1 / 2.2f) : sum[c]) * 255 + 0.5f, 0.0f, 255.0f));
        }
    }
    picture.pixels = std::move(pixels);
    picture.width = width;
    picture.height = height;
}

namespace {
/// One of the four parts of a line in the Radiance form: equal bytes as a count and the byte, others as they are.
void pack_line(Bytes& to, const std::vector<uint8_t>& line) {
    for (size_t at = 0; at < line.size();) {
        size_t same = 1;
        while (at + same < line.size() && same < 127 && line[at + same] == line[at]) same++;
        if (same > 2) {
            to.push_back(uint8_t(128 + same));
            to.push_back(line[at]);
            at += same;
            continue;
        }
        size_t end = at + 1;
        while (end < line.size() && end - at < 128 && !(end + 2 < line.size() && line[end] == line[end + 1] && line[end] == line[end + 2])) end++;
        to.push_back(uint8_t(end - at));
        to.insert(to.end(), line.begin() + std::ptrdiff_t(at), line.begin() + std::ptrdiff_t(end));
        at = end;
    }
}
}

/// A Radiance file (`.hdr`) with the light of a picture, halved until it is not wider than `most`.
Bytes write_light(const Picture& picture, uint32_t most) {
    if (!picture.wide_range) throw Failure("it has no light brighter than white");
    std::vector<float> light = picture.light;
    size_t width = picture.first_width, height = picture.first_height;
    while (width > most && width >= 16 && height >= 2) {
        const size_t wide = width / 2, high = height / 2;
        std::vector<float> less(wide * high * 3);
        for (size_t y = 0; y < high; y++) for (size_t x = 0; x < wide; x++) for (size_t k = 0; k < 3; k++) {
            const float* from = &light[(y * 2 * width + x * 2) * 3 + k];
            less[(y * wide + x) * 3 + k] = (from[0] + from[3] + from[width * 3] + from[width * 3 + 3]) / 4;
        }
        light = std::move(less);
        width = wide;
        height = high;
    }
    if (width < 8) throw Failure("it is narrower than 8 pixels");
    const std::string head = "#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y " + std::to_string(height) + " +X " + std::to_string(width) + "\n";
    Bytes to(head.begin(), head.end());
    std::vector<uint8_t> parts[4];
    for (std::vector<uint8_t>& part : parts) part.resize(width);
    for (size_t y = 0; y < height; y++) {
        for (size_t x = 0; x < width; x++) {
            const float* from = &light[(y * width + x) * 3];
            const float brightest = std::max({from[0], from[1], from[2]});
            int power = 0;
            const float much = brightest < 1e-32f ? 0 : std::frexp(brightest, &power) * 256 / brightest;
            for (size_t k = 0; k < 3; k++) parts[k][x] = uint8_t(std::min(from[k] * much, 255.0f));
            parts[3][x] = much == 0 ? 0 : uint8_t(power + 128);
        }
        to.insert(to.end(), {2, 2, uint8_t(width >> 8), uint8_t(width & 255)});
        for (const std::vector<uint8_t>& part : parts) pack_line(to, part);
    }
    return to;
}
