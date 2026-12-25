// Opens a game that tools/web.sh made in a hidden Chrome and keeps its picture, without any package of npm:
//   node tools/browser.mjs dist/cube-web --picture dist/cube.png [--hands examples/cube/hands.txt] [--drag 300,0] [--software]
//   node tools/browser.mjs dist/coins-web --stick 1,-1 --frames 60 --screen dist/phone.png   (a phone, with a finger on the stick of `app.touch`)
//   node tools/browser.mjs dist/coins-web --twice   (loads the page a second time, with what the first one saved)
//   node tools/browser.mjs https://example.org/cube/ --picture dist/cube.png
//   node tools/browser.mjs dist/site --page cube/ --picture dist/cube.png
//   node tools/browser.mjs dist/cube-web --serve
// BLOODBIT_BROWSER names the program. The command fails when the page writes an error.
import { spawn } from "node:child_process";
import { existsSync, rmSync } from "node:fs";
import { mkdtemp, readFile, readdir, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:http";
import { homedir, tmpdir } from "node:os";
import { extname, join, normalize } from "node:path";
import { setTimeout as nap } from "node:timers/promises";
import { parseArgs } from "node:util";

const TYPES = { ".html": "text/html", ".js": "text/javascript", ".json": "application/json", ".wasm": "application/wasm", ".png": "image/png" };
const PHONE = { width: 844, height: 390 };
const PATIENCE_MS = 120_000;

const { values: wish, positionals: [folder] } = parseArgs({
    allowPositionals: true,
    options: { page: { type: "string", default: "" }, picture: { type: "string" }, screen: { type: "string" }, hands: { type: "string" }, drag: { type: "string" }, stick: { type: "string" }, twice: { type: "boolean" }, frames: { type: "string" }, software: { type: "boolean" }, sound: { type: "boolean" }, serve: { type: "boolean" }, port: { type: "string", default: "0" } },
});

const SIZE = wish.stick ? PHONE : { width: 1280, height: 720 };

const server = createServer(async (request, answer) => {
    const asked = normalize(decodeURIComponent(new URL(request.url, "http://page").pathname)).replace(/^[/\\]+/, "");
    const path = asked === "" || asked.endsWith("/") ? `${asked}index.html` : asked;
    if (path.startsWith("..")) return answer.writeHead(403).end();
    try {
        const body = await readFile(join(folder, path));
        answer.writeHead(200, { "content-type": TYPES[extname(path)] ?? "application/octet-stream", "cache-control": "no-store" }).end(body);
    } catch {
        answer.writeHead(path === "favicon.ico" ? 204 : 404).end();
    }
});
const isAddress = /^https?:/.test(folder);
if (!isAddress) await new Promise((ready) => server.listen(Number(wish.port), "127.0.0.1", ready));
const address = isAddress ? folder : `http://127.0.0.1:${server.address().port}/${wish.page}`;

async function findBrowser() {
    if (process.env.BLOODBIT_BROWSER) return process.env.BLOODBIT_BROWSER;
    const kept = join(homedir(), ".cache/ms-playwright");
    const inside = async (folder) => (existsSync(folder) ? (await readdir(folder)).map((name) => join(folder, name)) : []);
    const shells = (await inside(kept)).filter((name) => name.includes("chromium_headless_shell-"));
    const chromes = (await Promise.all(shells.map(inside))).flat().map((name) => join(name, "chrome-headless-shell"));
    const places = [
        ...chromes, "/usr/bin/google-chrome", "/usr/bin/chromium", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
        "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe",
    ];
    const found = places.find((place) => existsSync(place));
    if (!found) throw new Error("No Chrome found. Name one in BLOODBIT_BROWSER.");
    return found;
}

async function openBrowser(home) {
    const card = wish.software ? ["--enable-features=Vulkan", "--use-vulkan=swiftshader", "--use-webgpu-adapter=swiftshader", "--disable-vulkan-surface", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] : process.platform === "darwin" ? ["--ignore-gpu-blocklist"] : ["--enable-features=Vulkan", "--use-angle=vulkan", "--disable-vulkan-surface", "--ignore-gpu-blocklist"];
    const browser = spawn(await findBrowser(), [
        "--headless=new", "--remote-debugging-port=0", `--user-data-dir=${home}`, "--no-first-run", "--no-sandbox", "--enable-unsafe-webgpu", "--force-device-scale-factor=1",
        "--autoplay-policy=user-gesture-required", "--mute-audio", ...card, "about:blank",
    ], { stdio: ["ignore", "ignore", "pipe"] });
    const port = await new Promise((found, lost) => {
        let said = "";
        browser.stderr.on("data", (part) => {
            said += part;
            const line = /DevTools listening on ws:\/\/127\.0\.0\.1:(\d+)/.exec(said);
            if (line) found(line[1]);
        });
        browser.on("exit", () => lost(new Error(`The browser ended: ${said}`)));
    });
    const [page] = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).filter(({ type }) => type === "page");
    const socket = new WebSocket(page.webSocketDebuggerUrl);
    await new Promise((open) => socket.addEventListener("open", open));
    const waiting = new Map();
    const listeners = {};
    socket.addEventListener("message", ({ data }) => {
        const { id, method, params, result, error } = JSON.parse(data);
        if (method) return listeners[method]?.(params);
        const { done, fail } = waiting.get(id);
        waiting.delete(id);
        return error ? fail(new Error(error.message)) : done(result);
    });
    let count = 0;
    const send = (method, params = {}) => new Promise((done, fail) => {
        waiting.set(++count, { done, fail });
        socket.send(JSON.stringify({ id: count, method, params }));
    });
    return { browser, send, listeners };
}

async function look() {
    const home = await mkdtemp(join(tmpdir(), "bloodbit-browser-"));
    const { browser, send, listeners } = await openBrowser(home);
    for (const stop of ["SIGINT", "SIGTERM"]) {
        process.once(stop, () => {
            browser.once("exit", () => {
                rmSync(home, { recursive: true, force: true });
                process.exit(1);
            });
            browser.kill();
        });
    }
    const errors = [];
    try {
        listeners["Runtime.consoleAPICalled"] = ({ type, args }) => {
            const text = args.map(({ value, description }) => value ?? description).join(" ");
            console.log(text);
            if (type === "error" || type === "warning") errors.push(text);
        };
        listeners["Runtime.exceptionThrown"] = ({ exceptionDetails }) => errors.push(exceptionDetails.exception?.description ?? exceptionDetails.text);
        listeners["Log.entryAdded"] = ({ entry }) => { if (entry.level === "error" || entry.level === "warning") errors.push(`${entry.text} ${entry.url ?? ""}`); };
        for (const area of ["Runtime", "Log", "Page"]) await send(`${area}.enable`);
        await send("Emulation.setDeviceMetricsOverride", { ...SIZE, deviceScaleFactor: 1, mobile: Boolean(wish.stick) });
        if (wish.stick) await send("Emulation.setTouchEmulationEnabled", { enabled: true, maxTouchPoints: 5 });
        const variables = new URLSearchParams({ BLOODBIT_WINDOW: "1", ...(!wish.stick && { BLOODBIT_PICTURE: "page" }) });
        if (wish.hands) variables.set("BLOODBIT_HANDS", wish.hands);
        if (wish.software) variables.set("BLOODBIT_SPARING", "1");
        if (wish.frames) variables.set("BLOODBIT_FRAMES", wish.frames);
        const from = performance.now();
        await send("Page.navigate", { url: `${address}?${variables}` });
        const state = async () => (await send("Runtime.evaluate", { expression: "document.documentElement.dataset.state" })).result.value;
        const until = async (...wanted) => {
            while (!wanted.includes(await state())) {
                if (await state() === "waiting") {
                    await send("Runtime.evaluate", { expression: `document.querySelector('#start-demo button[value="full"]')?.click()` });
                }
                if (performance.now() - from > PATIENCE_MS) throw new Error(`The game did not come to its end in ${PATIENCE_MS / 1000} s; it is ${await state()}.`);
                await nap(50);
            }
        };
        if (wish.drag) {
            await until("running", "failed");
            const [across, down] = wish.drag.split(",").map(Number);
            const mouse = (type, x, y, buttons) => send("Input.dispatchMouseEvent", { type, x, y, button: "left", buttons, clickCount: 1 });
            const middle = { x: SIZE.width / 2, y: SIZE.height / 2 };
            await mouse("mousePressed", middle.x, middle.y, 1);
            for (let step = 1; step <= 10; step++) await mouse("mouseMoved", middle.x + (across * step) / 10, middle.y + (down * step) / 10, 1);
            await mouse("mouseReleased", middle.x + across, middle.y + down, 0);
        }
        if (wish.stick) {
            await until("running", "failed");
            const [across, down] = wish.stick.split(",").map(Number);
            const { result } = await send("Runtime.evaluate", { returnByValue: true, expression: "(({ left, top, width }) => ({ x: left + width / 2, y: top + width / 2, half: width / 2 }))(document.querySelector('.stick').getBoundingClientRect())" });
            const { x, y, half } = result.value;
            await send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] });
            await send("Input.dispatchTouchEvent", { type: "touchMove", touchPoints: [{ x: x + across * half, y: y + down * half }] });
        }
        await until("ended", "failed");
        if (wish.twice) {
            await send("Page.reload");
            while ((await state()) === "ended") await nap(20);
            await until("ended", "failed");
        }
        if (wish.sound) {
            const { result } = await send("Runtime.evaluate", { expression: "document.documentElement.dataset.sound" });
            console.log(`sound: ${result.value}`);
            if (result.value !== "running") errors.push("the sound did not start after the click");
        }
        console.log(`${await state()} after ${Math.round(performance.now() - from)} ms`);
        if ((await state()) === "failed") errors.push("the game failed");
        if (wish.picture && (await state()) === "ended") {
            const { result } = await send("Runtime.evaluate", { expression: "lastPicture" });
            await writeFile(wish.picture, Buffer.from(result.value.split(",")[1], "base64"));
        }
        if (wish.screen) await writeFile(wish.screen, Buffer.from((await send("Page.captureScreenshot", { format: "png" })).data, "base64"));
    } finally {
        browser.removeAllListeners("exit");
        browser.kill();
        await new Promise((gone) => browser.once("exit", gone));
        await rm(home, { recursive: true, force: true, maxRetries: 5 });
        server.close();
    }
    for (const error of new Set(errors)) console.error(`ERROR ${error}`);
    process.exitCode = errors.length ? 1 : 0;
}

if (wish.serve) console.log(`Open ${address}`);
else await look();
