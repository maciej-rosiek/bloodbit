const all = (selector, inside = document) => [...inside.querySelectorAll(selector)];
const root = document.documentElement;

function choose(theme) {
    root.dataset.theme = theme;
    for (const button of all("[data-choose]")) button.setAttribute("aria-pressed", button.dataset.choose === theme);
    try { localStorage.setItem("bloodbit-theme", theme); } catch { }
}
for (const button of all("[data-choose]")) button.addEventListener("click", () => choose(button.dataset.choose));
choose(root.dataset.theme || "system");

for (const old of all(".old")) old.hidden = "gpu" in navigator;

for (const block of all("pre:not(.open)")) {
    const round = Object.assign(document.createElement("div"), { className: "with-copy" });
    const button = Object.assign(document.createElement("button"), { type: "button", className: "copy", textContent: "copy" });
    button.addEventListener("click", async () => {
        try { await navigator.clipboard.writeText(block.textContent); button.textContent = "copied"; } catch { button.textContent = "not copied"; }
        setTimeout(() => button.textContent = "copy", 1500);
    });
    for (const name of ["id", "role", "aria-labelledby"]) if (block.hasAttribute(name)) { round.setAttribute(name, block.getAttribute(name)); block.removeAttribute(name); }
    block.replaceWith(round);
    round.append(block, button);
}

for (const list of all("[role=tablist]")) {
    const tabs = all("[role=tab]", list);
    const open = chosen => {
        for (const tab of tabs) {
            tab.setAttribute("aria-selected", tab === chosen);
            tab.tabIndex = tab === chosen ? 0 : -1;
            document.getElementById(tab.getAttribute("aria-controls")).hidden = tab !== chosen;
        }
    };
    list.addEventListener("click", event => { const tab = event.target.closest("[role=tab]"); if (tab) open(tab); });
    list.addEventListener("keydown", event => {
        const step = { ArrowRight: 1, ArrowLeft: -1 }[event.key];
        if (!step) return;
        const next = tabs[(tabs.indexOf(document.activeElement) + step + tabs.length) % tabs.length];
        open(next);
        next.focus();
    });
    open(tabs[0]);
}

const wordsOf = text => text.toLowerCase().split(/[^\p{L}\p{N}_.]+/u).filter(Boolean);

const stage = document.querySelector(".stage");
if (stage) {
    const links = all(".wall a[data-name]");
    const show = name => {
        if (!links.some(link => link.dataset.name === name)) return false;
        for (const one of all("article", stage)) one.hidden = one.dataset.name !== name;
        for (const link of links) link.dataset.name === name ? link.setAttribute("aria-current", "true") : link.removeAttribute("aria-current");
        return true;
    };
    for (const link of links) link.addEventListener("click", event => {
        if (event.ctrlKey || event.metaKey || event.shiftKey) return;
        event.preventDefault();
        show(link.dataset.name);
        history.replaceState(null, "", `#${link.dataset.name}`);
    });
    const fromAddress = () => show(location.hash.slice(1));
    addEventListener("hashchange", fromAddress);
    fromAddress();
    const field = document.querySelector(".search input");
    field.addEventListener("input", () => {
        const asked = wordsOf(field.value);
        for (const link of links) link.parentElement.hidden = !asked.every(word => link.dataset.words.includes(word));
        for (const group of all(".wall section")) group.hidden = all("li:not([hidden])", group).length === 0;
        const first = links.find(link => !link.parentElement.hidden);
        document.querySelector(".none").hidden = Boolean(first);
        if (asked.length && first) show(first.dataset.name);
    });
}

for (const search of all(".search[data-index]")) {
    const field = search.querySelector("input");
    const list = Object.assign(document.createElement("ul"), { className: "found", hidden: true });
    search.append(list);
    const up = search.dataset.up;
    let index;
    const load = () => index ??= fetch(search.dataset.index).then(answer => { if (!answer.ok) throw new Error(answer.status); return answer.json(); });
    const points = (part, asked) => {
        const title = part.title.toLowerCase();
        let sum = 0;
        for (const word of asked) {
            const stem = word.length > 4 ? word.replace(/(ing|es|s)$/, "") : word;
            if (title.includes(stem)) sum += 10;
            else if (part.words.includes(stem)) sum += 2;
        }
        return sum > 0 && part.page.startsWith("Task: ") ? sum + 1 : sum;
    };
    const say = text => list.replaceChildren(Object.assign(document.createElement("p"), { textContent: text }));
    const look = async () => {
        const asked = wordsOf(field.value).filter(word => word.length > 1 && !["the", "to", "of", "an", "is", "in"].includes(word));
        list.hidden = asked.length === 0;
        if (list.hidden) return;
        const typed = field.value;
        let parts;
        try { parts = await load(); } catch { index = undefined; say("The search did not load."); return; }
        if (typed !== field.value) return;
        const found = parts.map(part => [points(part, asked), part]).filter(one => one[0] > 0).sort((a, b) => b[0] - a[0]).filter((one, _, all) => one[0] * 2 > all[0][0]).slice(0, 12);
        if (found.length === 0) { say("No document has these words."); return; }
        list.replaceChildren(...found.map(([, part]) => {
            const item = document.createElement("li");
            const link = Object.assign(document.createElement("a"), { href: up + part.link, textContent: part.title });
            link.append(Object.assign(document.createElement("span"), { textContent: part.page }));
            link.addEventListener("click", () => list.hidden = true);
            item.append(link);
            return item;
        }));
    };
    field.addEventListener("input", look);
    search.addEventListener("keydown", event => {
        const links = all("a", list);
        if (event.key === "Escape") { list.hidden = true; field.focus(); return; }
        if (event.key === "Enter" && event.target === field) { links[0]?.click(); return; }
        const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
        if (!step || links.length === 0) return;
        event.preventDefault();
        const next = links.indexOf(document.activeElement) + step;
        next < 0 ? field.focus() : links[Math.min(next, links.length - 1)].focus();
    });
    document.addEventListener("click", event => { if (!search.contains(event.target)) list.hidden = true; });
}

const openTask = () => {
    const task = location.hash && document.getElementById(decodeURIComponent(location.hash.slice(1)));
    if (task instanceof HTMLDetailsElement) { task.open = true; task.scrollIntoView({ block: "center" }); }
};
addEventListener("hashchange", openTask);
openTask();

const game = document.querySelector("iframe[data-game]");
if (game) {
    game.addEventListener("load", () => game.contentWindow.focus());
    game.src = game.dataset.game + location.search;
    document.querySelector("[data-full]").addEventListener("click", async () => {
        try { await game.requestFullscreen(); game.contentWindow.focus(); } catch { location.href = game.src; }
    });
}
