"""Compares the length of our examples with the same ones in three.js (`compare/three`).

python3 tools/sizes.py --check    fails when an example is longer than in three.js, or more than 10 % longer than in docs/sizes.md
python3 tools/sizes.py --write    writes docs/sizes.md again; say in the commit why an example grew
"""
import re
import sys
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent
TABLE = HOME / "docs/sizes.md"
GROWTH = 1.10
HEAD = """# How long a game is

Characters of each example here and in three.js, without comments and without the spaces before a line. `tools/check.sh` fails when an example is
longer than its twin, or more than 10 % longer than in this table. `python3 tools/sizes.py --write` writes the table again.

The twins are in `compare/three`, written for three.js 0.187.0. All ran in a browser and show the same scene. `hero` needs `Knight.glb` beside it, from
https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 (CC0); it is not in this repository, because the engine reads its own form.
Examples without a twin use what three.js alone does not have: bodies, voxels, entities, particles, words in the world, pictures of pixels, or drawing that the card decides.

**Length that comes from the language**, in these 15 examples:

- `bloodbit.` before each type and function: 5 % of all characters. Blood has no way to use the names of another package without it.
- The function `main`, about 115 characters in each game: only `main` may allow the use of C libraries, so the engine cannot do it.

| Example | bloodbit | three.js | Part |
| --- | ---: | ---: | ---: |
"""


def length(path: Path) -> int:
    lines = (line.strip() for line in path.read_text(encoding="utf-8").splitlines())
    return sum(len(line) + 1 for line in lines if line and not line.startswith("//"))


def main() -> int:
    sizes = {twin.stem: (length(HOME / f"examples/{twin.stem}/{twin.stem}.blood"), length(twin)) for twin in sorted((HOME / "compare/three").glob("*.js"))}
    if "--write" in sys.argv:
        rows = [*sizes.items(), ("**all**", tuple(map(sum, zip(*sizes.values()))))]
        TABLE.write_text(HEAD + "".join(f"| {name} | {ours} | {theirs} | {ours * 100 // theirs} % |\n" for name, (ours, theirs) in rows), encoding="utf-8")
    known = {name: int(ours) for name, ours in re.findall(r"^\| (\w+) \| (\d+) \|", TABLE.read_text(encoding="utf-8"), re.M)}
    faults = [f"{name}: {ours} characters, but {theirs} in three.js" for name, (ours, theirs) in sizes.items() if ours > theirs]
    faults += [f"{name}: {ours} characters, it was {known.get(name, 0)}. Make it shorter, or run `python3 tools/sizes.py --write` and say in the commit why." for name, (ours, _) in sizes.items() if ours > known.get(name, 0) * GROWTH]
    print("\n".join(faults) or "ok: no example is longer than in three.js")
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
