"""What a game can call, straight from the code, so it is never old: `tools/bit api` lists the files, `tools/bit api tween`
shows all with this word in the name, the file or the line above it, with fields. `--check` fails for a public name that no document
explains and that has no line above it, and for a call in the documents that is not in the code."""
import re
import sys
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent
PACKAGES = ["bloodbit", "ecs", "bump", "voxel", "geo", "flat", "pixel", "retro"]
DOCUMENTS = [HOME / "AGENTS.md", HOME / "README.md", *sorted((HOME / "docs").glob("*.md"))]
BEGIN = re.compile(r"(?:@\w+(?:\([^)]*\))?\s*)*pub (fn|struct|enum|trait|const)\s+([\w.]+)")
CALLS = {"scene": "Scene", "input": "Input", "sounds": "Sounds", "menu": "Menu", "app": "App"}


def things(package):
    for path in sorted((HOME / "packages" / package).glob("*.blood")):
        if path.name == "package.blood" or path.stem.endswith("_tests"):
            continue
        text = path.read_text()
        only_generated = {f"{package}.{name}" for name in re.findall(rf"\b{package}\.(\w+)", " ".join(re.findall(r"@deriver\((.*?)\n\)", text, re.S)))}
        lines = text.splitlines()
        for i, line in enumerate(lines):
            found = BEGIN.match(line)
            if not found or f"{package}.{found[2]}" in only_generated:
                continue
            above = i
            while above and lines[above - 1].startswith("///"):
                above -= 1
            end = i + 1
            if found[1] in ("struct", "trait", "enum") and line.rstrip().endswith("{"):
                while end < len(lines) and lines[end] != "}":
                    end += 1
            yield {"file": f"{package}/{path.name}", "kind": found[1], "name": found[2], "words": lines[above:i], "text": [line, *lines[i + 1 : end]]}


def short(thing):
    first, *fields = thing["text"]
    if thing["kind"] == "fn":
        first = re.split(r" needs |\s\{(?:\s|$)", re.sub(r"\b(?:mut )?me: \w+(?:, )?", "", first), maxsplit=1)[0]
    shown, waiting = [], []
    for line in fields:
        if line.strip().startswith("///"):
            waiting.append(line)
            continue
        if line.strip().startswith(("pub ", "fn ")) or thing["kind"] == "enum":
            shown += [*waiting, line]
        waiting = []
    return "\n".join([*thing["words"], re.sub(r"^(?:@\w+(?:\([^)]*\))?\s*)*pub ", "", first), *(line.replace("pub ", "", 1) for line in shown)])


def show(words):
    if not words:
        for package in PACKAGES:
            files = {}
            for thing in things(package):
                files.setdefault(thing["file"], []).append(thing["name"].split(".")[-1])
            for file, names in files.items():
                print(f"{file}: {' '.join(dict.fromkeys(names))}")
        return 0
    wanted = [word.lower() for word in words]
    about = lambda thing: " ".join([thing["file"], thing["name"], *thing["words"], *re.findall(r"pub (\w+):", " ".join(thing["text"]))]).lower()
    hits = [thing for package in PACKAGES for thing in things(package) if all(word in about(thing) for word in wanted)]
    last = ""
    for thing in hits:
        if thing["file"] != last:
            print(f"# {thing['file']}")
            last = thing["file"]
        print(short(thing))
    if not hits:
        print(f"Nothing public has {' and '.join(words)} in its name or its words. `tools/bit api` lists all.", file=sys.stderr)
    return 0 if hits else 1


def check():
    texts = {path: path.read_text() for path in DOCUMENTS}
    known = set(re.findall(r"\w+", " ".join(texts.values())))
    all_things = [thing for package in PACKAGES if package != "geo" for thing in things(package)]
    faults = [f"packages/{thing['file']}: nothing explains {thing['name']}. Write it into docs/api.md, or a /// line above it." for thing in all_things if not thing["words"] and thing["name"].split(".")[-1] not in known]
    faults += [f"README.md: the example {folder.name} is in no group." for folder in (HOME / "examples").iterdir() if folder.is_dir() and f"**[{folder.name}](" not in texts[HOME / "README.md"]]
    names = {thing["name"] for thing in all_things}
    fields = {f"{thing['name']}.{field}" for thing in all_things for line in thing["text"] for field in re.findall(r"pub (\w+):", line)}
    for path, text in texts.items():
        for owner, name in re.findall(r"\b(scene|input|sounds|menu|app)\.(\w+)\(", text):
            if f"{CALLS[owner]}.{name}" not in names | fields:
                faults.append(f"{path.relative_to(HOME)}: {owner}.{name}(...) is not in the code.")
    print("\n".join(dict.fromkeys(faults)) or "ok: every public name is explained", file=sys.stderr if faults else sys.stdout)
    return 1 if faults else 0


sys.exit(check() if sys.argv[1:] == ["--check"] else show(sys.argv[1:]))
