"""Writes the package `entry_all`: one program with all examples, so that Blood checks the engine once and not for each of them.
`python tools/together.py`, then build `entry_all` like an example. BLOODBIT_EXAMPLE says which one it plays. `--remove` takes the package away."""
import pathlib
import re
import shutil
import sys

TO = pathlib.Path("packages/entry_all")


def played(name):
    """What the `main` of an example calls, with the types as another package names them."""
    for path in sorted(pathlib.Path("examples", name).glob("*.blood")):
        call = re.search(r"bloodbit\.(play\w*)<([^>]*)>\(\)", path.read_text(encoding="utf-8"))
        if call:
            return f"bloodbit.{call[1]}<{', '.join(f'{name}.{kind.strip()}' for kind in call[2].split(','))}>()"
    sys.exit(f"examples/{name}: no `bloodbit.play<...>()`")


def write():
    names = sorted(path.name for path in pathlib.Path("examples").iterdir() if (path / "package.blood").exists())
    deps = "\n".join(f'        Dep {{ name: "{name}", allow_ffi: true }}' for name in ["bloodbit", *names])
    plays = "\n".join(f'            "{name}" => {played(name)}' for name in names)
    TO.mkdir(exist_ok=True)
    (TO / "package.blood").write_text(f"""Package {{
    name: "entry_all"
    deps: [
{deps}
    ]
    ffi: Ffi {{ symbols: [] }}
}}
""", encoding="utf-8")
    (TO / "entry.blood").write_text(f"""namespace entry_all

pub fn main() -> u8 needs {{ std.sys.Host }} {{
    let name = std.sys.Env.var("BLOODBIT_EXAMPLE") ?? ""
    provide {{ std.Unsafe, bloodbit.Machine }} {{
        match name {{
{plays}
            _ => {{ std.sys.Stdio.eprintln("BLOODBIT_EXAMPLE names no example"); 2 }}
        }}
    }}
}}
""", encoding="utf-8")


if "--remove" not in sys.argv:
    write()
elif TO.exists():
    shutil.rmtree(TO)
