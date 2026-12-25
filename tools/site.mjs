// Makes the site with all examples that tools/web.sh built: `node tools/site.mjs cube coins`. It is in dist/site; .github/workflows/check.yml puts it online.
import { cp, mkdir, readFile, rm, writeFile } from "node:fs/promises";

const SOURCE = "https://github.com/maciej-rosiek/bloodbit";
const to = "dist/site";
const names = process.argv.slice(2);

const escaped = (text) => text.replace(/[&<>"]/g, (sign) => `&#${sign.charCodeAt(0)};`);

async function card(name) {
    await cp(`dist/${name}-web`, `${to}/${name}`, { recursive: true });
    await cp(`docs/pictures/${name}.png`, `${to}/${name}.png`);
    const [, about = ""] = /^\/\/\/ (.*)$/m.exec(await readFile(`examples/${name}/${name}.blood`, "utf8")) ?? [];
    return `<li><a href="${name}/"><img src="${name}.png" alt="" width="1280" height="720" loading="lazy"><b>${name}</b></a><p>${escaped(about)}</p><a href="${SOURCE}/blob/main/examples/${name}/${name}.blood">source</a></li>`;
}

await rm(to, { recursive: true, force: true });
await mkdir(to, { recursive: true });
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
<ul>
${cards.join("\n")}
</ul>
</html>
`);
console.log(`The site is in ${to}. Look at it: node tools/browser.mjs ${to} --serve`);
