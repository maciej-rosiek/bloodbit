// Asks a game for the texts of its shaders and compiles them for browsers: glslang to SPIR-V, naga to WGSL. All games share what is ready in .cache. tools/web.sh calls it: `node tools/shaders.mjs dist/cube-web`.
import { execFile } from "node:child_process";
import { existsSync, readFileSync } from "node:fs";
import { copyFile, mkdir, readFile, rename, rm, writeFile } from "node:fs/promises";
import { availableParallelism } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";
import { Memory } from "../packages/web/page/memory.js";

const run = promisify(execFile);
const CACHE = ".cache/wgsl";

async function textsOf(folder) {
    const memory = new Memory();
    const texts = new Map();
    const read = (path, length) => {
        const file = join(folder, memory.text(path, length));
        return existsSync(file) ? readFileSync(file) : null;
    };
    const calls = {
        malloc: (size) => memory.malloc(size),
        free: memory.free,
        page_now: () => performance.now(),
        page_wall: () => Date.now(),
        page_say(text, length) { console.log(memory.text(text, length).trimEnd()); },
        page_length: (path, length) => read(path, length)?.length ?? -1,
        page_read(path, length, to) { memory.bytes(to, read(path, length).length).set(read(path, length)); },
        page_variable: () => -1,
        page_shader(name, nameLength, kind, kindLength, text, textLength) {
            texts.set(memory.text(name, nameLength), { kind: memory.text(kind, kindLength), text: memory.text(text, textLength) });
        },
    };
    const module = await WebAssembly.compile(await readFile(join(folder, "game.wasm")));
    const unused = Object.fromEntries(WebAssembly.Module.imports(module).map(({ name }) => [name, () => { throw new Error(`the game calls ${name} before it has a page`); }]));
    const { exports } = await WebAssembly.instantiate(module, { env: { ...unused, ...calls } });
    memory.exports = exports;
    exports.__wasm_call_ctors();
    exports.shaders();
    return [...texts];
}

async function compile([name, { kind, text }]) {
    const base = `${CACHE}/${name}`;
    if (existsSync(`${base}.wgsl`)) return;
    const own = `${base}.${process.pid}`;
    await writeFile(`${own}.${kind}`, text);
    const failed = ({ stdout, stderr }) => { throw new Error(`the shader ${own}.${kind} does not compile:\n${stdout}${stderr}`); };
    await run("glslang", ["-V", "--target-env", "vulkan1.2", "-S", kind, "-o", `${own}.spv`, `${own}.${kind}`]).catch(failed);
    await run("naga", ["--keep-coordinate-space", `${own}.spv`, `${own}.wgsl`]).catch(failed);
    await rename(`${own}.wgsl`, `${base}.wgsl`);
    await Promise.all([rm(`${own}.${kind}`), rm(`${own}.spv`)]);
}

const [folder] = process.argv.slice(2);
const texts = await textsOf(folder);
if (!texts.length) throw new Error("the game gave no shaders");
await mkdir(CACHE, { recursive: true });
await mkdir(join(folder, "shaders"), { recursive: true });
const waiting = [...texts];
await Promise.all(Array.from({ length: availableParallelism() }, async () => { while (waiting.length) await compile(waiting.pop()); }));
await Promise.all(texts.map(([name]) => copyFile(`${CACHE}/${name}.wgsl`, join(folder, "shaders", `${name}.wgsl`))));
console.log(`${texts.length} shaders`);
