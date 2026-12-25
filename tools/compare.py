"""Compares pictures with those of docs/pictures: `python tools/compare.py dist/pictures`. Fails when one is missing or differs by more than cards differ.
`python tools/compare.py --screen dist/pictures/window.png cube` looks for the two main colours of an example in a picture of a whole screen."""
import collections
import concurrent.futures
import itertools
import pathlib
import struct
import sys
import zlib

MEAN = 1.5
FAR = 32
FAR_PART = 0.01
NEAR_COLOUR = 10
SCREEN_PART = 0.15


def rows(path):
    data = path.read_bytes()
    at, packed = 8, b""
    while at < len(data):
        size, kind = struct.unpack(">I4s", data[at:at + 8])
        body = data[at + 8:at + 8 + size]
        if kind == b"IHDR":
            width, height, depth, colour = struct.unpack(">IIBB", body[:10])
            assert depth == 8 and colour in (2, 6), path
            count = 3 if colour == 2 else 4
        if kind == b"IDAT":
            packed += body
        at += size + 12
    raw = zlib.decompress(packed)
    line = width * count
    above = bytearray(line)
    for y in range(height):
        start = y * (line + 1)
        kind, now = raw[start], bytearray(raw[start + 1:start + 1 + line])
        if kind == 1:
            for i in range(count, line):
                now[i] = now[i] + now[i - count] & 255
        elif kind == 2:
            now = bytearray(a + b & 255 for a, b in zip(now, above))
        elif kind == 3:
            for i in range(line):
                now[i] = now[i] + ((now[i - count] if i >= count else 0) + above[i]) // 2 & 255
        elif kind == 4:
            for i in range(line):
                a, b = (now[i - count], above[i]) if i >= count else (0, above[i])
                c = above[i - count] if i >= count else 0
                p = a + b - c
                near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))
                now[i] = now[i] + near[2] & 255
        above = now
        yield bytes(now[i] for i in range(line) if i % count < 3) if count == 4 else bytes(now)


def compare(ours, theirs):
    total = far = seen = 0
    for a, b in itertools.zip_longest(rows(ours), rows(theirs), fillvalue=b""):
        assert len(a) == len(b), f"{theirs} has another size"
        seen += len(a)
        if a != b:
            apart = [abs(x - y) for x, y in zip(a, b)]
            total += sum(apart)
            far += sum(1 for one in apart if one > FAR)
    return total / seen, far / seen


def colours(path):
    seen = collections.Counter()
    for row in list(rows(path))[::4]:
        seen.update(zip(row[::12], row[1::12], row[2::12]))
    return seen


def on_screen(screen, name):
    seen = colours(screen)
    main = colours(pathlib.Path(f"docs/pictures/{name}.png"))
    good = True
    for _ in range(2):
        colour = main.most_common(1)[0][0]
        near = [one for one in main if all(abs(a - b) <= NEAR_COLOUR * 2 for a, b in zip(one, colour))]
        for one in near:
            del main[one]
        part = sum(count for one, count in seen.items() if all(abs(a - b) <= NEAR_COLOUR for a, b in zip(one, colour))) / seen.total()
        print(f"{name}: {part:.0%} of the screen has the colour {colour}")
        good = good and part >= SCREEN_PART
    return good


def judged(folder, name):
    path = folder / f"{name}.png"
    if not path.exists():
        return False, f"{name}: no picture"
    mean, far = compare(pathlib.Path(f"docs/pictures/{name}.png"), path)
    good = mean <= MEAN and far <= FAR_PART
    return good, f"{name}: {mean:.3f} of 255 apart in the middle, {far:.3%} far apart{'' if good else ', TOO MUCH'}"


def main():
    if sys.argv[1] == "--screen":
        return on_screen(pathlib.Path(sys.argv[2]), sys.argv[3])
    names = sys.argv[2:] or [path.stem for path in sorted(pathlib.Path("docs/pictures").glob("*.png"))]
    with concurrent.futures.ProcessPoolExecutor() as pool:
        answers = list(pool.map(judged, [pathlib.Path(sys.argv[1])] * len(names), names))
    for _, words in answers:
        print(words)
    return all(good for good, _ in answers)


if __name__ == "__main__":
    sys.exit(0 if main() else 1)
