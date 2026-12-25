// Puts the pages that tools/web.sh built into the site in dist/site: `node tools/site.mjs cube coins`. Pages of other examples that are there stay. The workflow site.yml puts it online.
import { execFileSync } from "node:child_process";
import { existsSync } from "node:fs";
import { cp, mkdir, readFile, readdir, rename, rm, writeFile } from "node:fs/promises";

const SOURCE = "https://github.com/maciej-rosiek/bloodbit";
const to = "dist/site";
const names = process.argv.slice(2);

const escaped = (text) => text.replace(/[&<>"]/g, (sign) => `&#${sign.charCodeAt(0)};`);

const tree = (path) => execFileSync("git", ["rev-parse", `HEAD:${path}`], { encoding: "utf8" }).trim();

async function aboutOf(name) {
    const [, about = ""] = /^\/\/\/ (.*)$/m.exec(await readFile(`examples/${name}/${name}.blood`, "utf8")) ?? [];
    return escaped(about);
}

const sourceOf = (name) => `<a href="${SOURCE}/blob/main/examples/${name}/${name}.blood">source</a>`;

async function addPage(name) {
    await rm(`${to}/${name}`, { recursive: true, force: true });
    await cp(`dist/${name}-web`, `${to}/${name}`, { recursive: true });
    let page = await readFile(`${to}/${name}/index.html`, "utf8");
    for (const pack of (await readdir(`${to}/${name}`)).filter((file) => file.endsWith(".pack"))) {
        await rename(`${to}/${name}/${pack}`, `${to}/packs/${pack}`);
        page = page.replaceAll(`"${pack}"`, `"../packs/${pack}"`);
    }
    const footer = `<footer>${await aboutOf(name)} <a href="../">All examples</a>, ${sourceOf(name)}</footer>`;
    await writeFile(`${to}/${name}/index.html`, page.replace("<footer></footer>", () => footer));
    await writeFile(`${to}/${name}/version.txt`, `${tree(`examples/${name}`)} ${tree("packages")}\n`);
}

async function card(name) {
    await cp(`docs/pictures/${name}.png`, `${to}/${name}.png`);
    return `<li><a href="${name}/"><img src="${name}.png" alt="" width="1280" height="720" loading="lazy"><b>${name}</b></a><p>${await aboutOf(name)}</p>${sourceOf(name)}</li>`;
}

// The groups of the README with their examples, so that both pages have the same ones.
async function groupsOf(pages) {
    const [, examples] = (await readFile("README.md", "utf8")).split("\n## Examples\n");
    return examples.split("\n## ")[0].split("\n### ").slice(1).map((part) => {
        const [title] = part.split("\n", 1);
        return { title, id: title.toLowerCase().replaceAll(" ", "-"), names: [...part.matchAll(/\*\*\[(\w+)\]/g)].map(([, name]) => name).filter((name) => pages.includes(name)) };
    });
}

async function dropOldPacks(pages) {
    const texts = await Promise.all(pages.map((name) => readFile(`${to}/${name}/index.html`, "utf8")));
    for (const pack of await readdir(`${to}/packs`)) if (!texts.some((text) => text.includes(pack))) await rm(`${to}/packs/${pack}`);
}

await mkdir(`${to}/packs`, { recursive: true });
await writeFile(`${to}/_headers`, "/packs/*\n  Cache-Control: public, max-age=31536000, immutable\n");
for (const name of names) await addPage(name);
const pages = (await readdir("examples")).filter((name) => existsSync(`${to}/${name}/index.html`)).sort();
await dropOldPacks(pages);
const groups = await groupsOf(pages);
const sections = await Promise.all(groups.map(async ({ title, id, names }) => `<h2 id="${id}">${title}</h2>
<ul>
${(await Promise.all(names.map(card))).join("\n")}
</ul>`));
await writeFile(`${to}/index.html`, `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>bloodbit examples</title>
<style>
    :root { color-scheme: light dark; --line: light-dark(#e4e4e7, #3f3f46); --quiet: light-dark(#52525b, #a1a1aa); }
    body { max-width: 72rem; margin: 0 auto; padding: 2rem 1rem; font: 16px/1.5 system-ui, sans-serif; background: light-dark(#fff, #18181b); color: light-dark(#18181b, #fafafa); }
    h1 { margin: 0; font-size: 1.75rem; }
    h2 { margin: 2.5rem 0 0; font-size: 1.25rem; }
    nav { display: flex; flex-wrap: wrap; gap: .5rem 1.25rem; margin-top: 1rem; }
    p { margin: .25rem 0; color: var(--quiet); }
    a { color: inherit; }
    ul { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(20rem, 100%), 1fr)); gap: 1.25rem; margin: 1rem 0; padding: 0; list-style: none; }
    li { overflow: hidden; border: 1px solid var(--line); border-radius: .75rem; padding-bottom: .75rem; }
    li > :not(:first-child) { margin: .25rem 1rem; }
    li > a:first-child { display: block; text-decoration: none; }
    img { display: block; width: 100%; height: auto; }
    b { display: block; margin: .75rem 1rem 0; }
</style>
<h1>bloodbit</h1>
<p>A small 3D game engine in Blood. Click a picture to play that example here. <a href="${SOURCE}">Source and documents</a></p>
<p id="old" hidden>This browser has no WebGPU, and the examples need it to draw. Take a new Chrome, Edge, Safari or Firefox.</p>
<nav>${groups.map(({ title, id }) => `<a href="#${id}">${title}</a>`).join("")}</nav>
${sections.join("\n")}
<script>document.querySelector("#old").hidden = "gpu" in navigator;</script>
</html>
`);
console.log(`The site is in ${to}. Look at it: node tools/browser.mjs ${to} --serve`);
