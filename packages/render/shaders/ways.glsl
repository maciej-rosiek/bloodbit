// A picture of all ways around a point: an octahedron folded flat. A rim of one pixel goes on over the edge, so that no edge is seen.
// The light at once, then the same through rougher and rougher surfaces, and at last what falls on a matt one: place and size of each square.
const vec2 ENGINE_AROUND_SIZE = vec2(768.0, 512.0);
const vec3 ENGINE_AROUND_TILES[6] = vec3[6](vec3(0.0, 0.0, 512.0), vec3(512.0, 0.0, 256.0), vec3(512.0, 256.0, 128.0), vec3(512.0, 384.0, 64.0), vec3(512.0, 448.0, 32.0), vec3(544.0, 448.0, 32.0));

vec3 engine_way_at(vec2 pixel, float size) {
    vec2 at = (pixel - size * 0.5) / (size * 0.5 - 1.0);
    if (abs(at.x) > 1.0) at = vec2(sign(at.x) * 2.0 - at.x, -at.y);
    if (abs(at.y) > 1.0) at = vec2(-at.x, sign(at.y) * 2.0 - at.y);
    vec3 way = vec3(at.x, 1.0 - abs(at.x) - abs(at.y), at.y);
    if (way.y < 0.0) way.xz = (1.0 - abs(way.zx)) * vec2(way.x >= 0.0 ? 1.0 : -1.0, way.z >= 0.0 ? 1.0 : -1.0);
    return normalize(way);
}

vec2 engine_pixel_of(vec3 way, float size) {
    way /= abs(way.x) + abs(way.y) + abs(way.z);
    vec2 at = way.y >= 0.0 ? way.xz : (1.0 - abs(way.zx)) * vec2(way.x >= 0.0 ? 1.0 : -1.0, way.z >= 0.0 ? 1.0 : -1.0);
    return size * 0.5 + at * (size * 0.5 - 1.0);
}

// Where a way lies in a picture twice as wide as high.
vec2 engine_panorama_at(vec3 way, float turn) { return vec2(atan(way.x, -way.z) / 6.283185307 + 0.5 + turn, acos(clamp(way.y, -1.0, 1.0)) / 3.141592654); }
