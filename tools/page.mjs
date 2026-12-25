// Puts the files of a game into compressed packs with a hash in their names and writes the page that loads them. tools/web.sh calls it: `node tools/page.mjs dist/cube-web BLOODBIT_METER=1`. The words behind the folder are variables that the game gets when the address of the page does not have them.
import { createHash } from "node:crypto";
import { readFile, readdir, rm, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { constants, gzipSync } from "node:zlib";
import { makeShaders } from "./shaders.mjs";

const [folder, ...words] = process.argv.slice(2);
const variables = Object.fromEntries(words.map((word) => word.split("=")));
const PARTS = { engine: ["engine"], shaders: ["shaders"], own: ["examples", "assets"] };

async function filesIn(part) {
    const found = await readdir(join(folder, part), { recursive: true, withFileTypes: true }).catch(() => []);
    return found.filter((entry) => entry.isFile()).map((entry) => join(entry.parentPath, entry.name).slice(join(folder, "/").length).replaceAll("\\", "/"));
}

async function keep(name, bytes) {
    const packed = gzipSync(bytes, { level: constants.Z_BEST_COMPRESSION });
    const path = `${name}-${createHash("sha256").update(packed).digest("hex").slice(0, 16)}.pack`;
    await writeFile(join(folder, path), packed);
    return { path, size: packed.length };
}

async function pack(name, parts) {
    const paths = (await Promise.all(parts.map(filesIn))).flat().sort();
    if (!paths.length) return null;
    const files = await Promise.all(paths.map((path) => readFile(join(folder, path))));
    const list = Buffer.from(JSON.stringify(paths.map((path, i) => [path, files[i].length])));
    const start = Buffer.alloc(4);
    start.writeUInt32LE(list.length);
    return keep(name, Buffer.concat([start, list, ...files]));
}

console.log(`${await makeShaders(folder)} shaders`);
const code = await keep("code", await readFile(join(folder, "game.wasm")));
const packs = (await Promise.all(Object.entries(PARTS).map(([name, parts]) => pack(name, parts)))).filter((one) => one);
for (const part of ["game.wasm", ...Object.values(PARTS).flat()]) await rm(join(folder, part), { recursive: true, force: true });
const head = await readFile(join(folder, "head.html"), "utf8").catch(() => null);
await rm(join(folder, "head.html"), { force: true });
const plain = await readFile(join(folder, "index.html"), "utf8");
const page = head ? plain.replace("<title>bloodbit</title>\n", "").replace("</style>\n", () => `</style>\n${head}`) : plain;
const early = head?.includes('name="bloodbit-warning"') ? "" : [code, ...packs].map(({ path }) => `<link rel="preload" as="fetch" crossorigin href="${path}">\n`).join("");
await writeFile(join(folder, "index.html"), page.replace("<script id=\"files\" type=\"application/json\"></script>", `${early}<script id="files" type="application/json">${JSON.stringify({ code, packs, variables })}</script>`));
console.log(`A first visit loads ${Math.round([code, ...packs].reduce((sum, { size }) => sum + size, 0) / 1024)} KB.`);
