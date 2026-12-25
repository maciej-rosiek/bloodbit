// Makes the site with all examples that tools/web.sh built: `node tools/site.mjs cube coins`. It is in dist/site, and the CI keeps it as the artifact `site`.
import { cp, mkdir, readFile, readdir, rename, rm, writeFile } from "node:fs/promises";

const SOURCE = "https://github.com/maciej-rosiek/bloodbit";
const to = "dist/site";
const names = process.argv.slice(2);

const escaped = (text) => text.replace(/[&<>"]/g, (sign) => `&#${sign.charCodeAt(0)};`);

async function card(name) {
    await cp(`dist/${name}-web`, `${to}/${name}`, { recursive: true });
    await cp(`docs/pictures/${name}.png`, `${to}/${name}.png`);
    const [, about = ""] = /^\/\/\/ (.*)$/m.exec(await readFile(`examples/${name}/${name}.blood`, "utf8")) ?? [];
    const source = `<a href="${SOURCE}/blob/main/examples/${name}/${name}.blood">source</a>`;
    let page = await readFile(`${to}/${name}/index.html`, "utf8");
    for (const pack of (await readdir(`${to}/${name}`)).filter((file) => file.endsWith(".pack"))) {
        await rename(`${to}/${name}/${pack}`, `${to}/packs/${pack}`);
        page = page.replaceAll(`"${pack}"`, `"../packs/${pack}"`);
    }
    await writeFile(`${to}/${name}/index.html`, page.replace("<footer></footer>", () => `<footer>${escaped(about)} <a href="../">All examples</a>, ${source}</footer>`));
    return `<li><a href="${name}/"><img src="${name}.png" alt="" width="1280" height="720" loading="lazy"><b>${name}</b></a><p>${escaped(about)}</p>${source}</li>`;
}

await rm(to, { recursive: true, force: true });
await mkdir(`${to}/packs`, { recursive: true });
await writeFile(`${to}/_headers`, "/packs/*\n  Cache-Control: public, max-age=31536000, immutable\n");
const cards = [];
for (const name of names) cards.push(await card(name));
await writeFile(`${to}/index.html`, `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>bloodbit examples</title>
<style>
    :root { color-scheme: light dark; --line: light-dark(#e4e4e7, #3f3f46); --quiet: light-dark(#52525b, #a1a1aa); }
    body { max-width: 72rem; margin: 0 auto; padding: 2rem 1rem; font: 16px/1.5 system-ui, sans-serif; background: light-dark(#fff, #18181b); color: light-dark(#18181b, #fafafa); }
    h1 { margin: 0; font-size: 1.75rem; }
    p { margin: .25rem 0; color: var(--quiet); }
    a { color: inherit; }
    ul { display: grid; grid-template-columns: repeat(auto-fill, minmax(min(20rem, 100%), 1fr)); gap: 1.25rem; margin: 2rem 0; padding: 0; list-style: none; }
    li { overflow: hidden; border: 1px solid var(--line); border-radius: .75rem; padding-bottom: .75rem; }
    li > :not(:first-child) { margin: .25rem 1rem; }
    li > a:first-child { display: block; text-decoration: none; }
    img { display: block; width: 100%; height: auto; }
    b { display: block; margin: .75rem 1rem 0; }
</style>
<h1>bloodbit</h1>
<p>A small 3D game engine in Blood. Click a picture to play that example here. <a href="${SOURCE}">Source and documents</a></p>
<p id="old" hidden>This browser has no WebGPU, and the examples need it to draw. Take a new Chrome, Edge, Safari or Firefox.</p>
<ul>
${cards.join("\n")}
</ul>
<script>document.querySelector("#old").hidden = "gpu" in navigator;</script>
</html>
`);
console.log(`The site is in ${to}. Look at it: node tools/browser.mjs ${to} --serve`);
