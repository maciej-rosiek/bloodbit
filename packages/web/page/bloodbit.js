import { gpuCalls, openCard } from "./gpu.js";
import { Memory, struct } from "./memory.js";
import { keepFile, keptFiles } from "./keep.js";
import { messageCalls } from "./messages.js";
import { windowCalls } from "./window.js";

const canvas = document.querySelector("canvas");
const message = document.querySelector("#message");
const say = (state, text = "") => {
    if (document.documentElement.dataset.state === "failed") return;
    document.documentElement.dataset.state = state;
    message.textContent = text;
};

const fail = (error) => {
    console.error(error);
    say("failed", error.message);
};

const TRAP = struct({ kind: "u32", place: "u32", name: "u32", nameLength: "u32" });

function told(error, memory) {
    if (!(error instanceof WebAssembly.RuntimeError)) return error;
    const { kind, place, name, nameLength } = memory.read(memory.exports.__blood_last_trap_ptr(), TRAP);
    return new Error(`The game broke (trap ${kind} at ${place}${nameLength ? ` in ${memory.text(name, nameLength)}` : ""})\n${error.stack}`);
}

async function unpacked({ path }, tell) {
    const answer = await fetch(path);
    if (!answer.ok) throw new Error(`The file ${path} did not come (${answer.status}). Load the page again.`);
    const counted = new TransformStream({
        transform(part, out) {
            tell(part.length);
            out.enqueue(part);
        },
    });
    return answer.body.pipeThrough(counted).pipeThrough(new DecompressionStream("gzip"));
}

async function readCode(code, tell) {
    return WebAssembly.compileStreaming(new Response(await unpacked(code, tell), { headers: { "content-type": "application/wasm" } }));
}

async function readPack(pack, tell) {
    const bytes = new Uint8Array(await new Response(await unpacked(pack, tell)).arrayBuffer());
    const start = 4 + new DataView(bytes.buffer).getUint32(0, true);
    let at = start;
    return JSON.parse(new TextDecoder().decode(bytes.subarray(4, start))).map(([name, size]) => [name, bytes.subarray(at, (at += size))]);
}

async function readGame({ code, packs }) {
    const whole = [code, ...packs].reduce((sum, { size }) => sum + size, 0);
    let had = 0;
    const tell = (size) => {
        had += size;
        say("loading", `Loading ${Math.round((had / whole) * 100)} %`);
    };
    const [module, ...files] = await Promise.all([readCode(code, tell), ...packs.map((pack) => readPack(pack, tell))]);
    return { module, files: new Map(files.flat()) };
}

function pageCalls(memory, files, given) {
    const variables = new URLSearchParams({ ...given, ...Object.fromEntries(new URLSearchParams(location.search)) });
    const name = (path, length) => memory.text(path, length).replace(/^\/+/, "");
    const file = (path, length) => files.get(name(path, length));
    return {
        page_now: () => performance.now(),
        page_wall: () => Date.now(),
        page_say(text, length) {
            const words = memory.text(text, length).trimEnd();
            (FAULT.test(words) ? console.error : console.log)(words);
        },
        page_length: (path, length) => file(path, length)?.length ?? -1,
        page_read(path, length, to) { memory.bytes(to, file(path, length).length).set(file(path, length)); },
        page_write(path, length, from, size) {
            const bytes = memory.bytes(from, size).slice();
            files.set(name(path, length), bytes);
            keepFile(name(path, length), bytes);
        },
        page_variable(name, length, to, room) {
            const value = variables.get(memory.text(name, length));
            return value === null ? -1 : memory.putText(to, room, value);
        },
    };
}

/// What the engine writes about a mistake of the game.
const FAULT = /^(error: |A shader of the game is )/;
const nextFrame = () => new Promise((then) => requestAnimationFrame(() => setTimeout(then)));

async function waitForStart(warning) {
    say("waiting");
    const dialog = document.createElement("dialog");
    dialog.id = "start-demo";
    dialog.innerHTML = `<h1>Before you start</h1><p></p><form method="dialog">
        <button value="skip" autofocus>Skip demo</button>
        <button value="low">Start at low resolution</button>
        <button value="full">Start at full resolution</button></form>`;
    dialog.querySelector("p").textContent = warning;
    document.body.append(dialog);
    dialog.showModal();
    await new Promise((resolve) => dialog.addEventListener("close", resolve, { once: true }));
    dialog.remove();
    if (dialog.returnValue === "low") canvas.dataset.maxSide = "800";
    return dialog.returnValue === "full" || dialog.returnValue === "low";
}

async function play() {
    const warning = document.querySelector('meta[name="bloodbit-warning"]');
    if (warning && !await waitForStart(warning.content)) {
        say("skipped", "Demo skipped. You can close this page.");
        return;
    }
    say("loading", "Loading");
    const { variables, ...parts } = JSON.parse(document.querySelector("#files").textContent);
    const [card, { module, files }, kept] = await Promise.all([openCard(), readGame(parts), keptFiles()]);
    kept.forEach(([path, bytes]) => files.set(path, bytes));
    say("starting", "Starting");
    await nextFrame();
    const complain = (text) => fail(new Error(text));
    card.device.lost.then(({ message: reason }) => fail(new Error(`The graphics card stopped: ${reason}`)));
    const memory = new Memory();
    const calls = { malloc: (size) => memory.malloc(size), free: memory.free, ...pageCalls(memory, files, variables), ...windowCalls({ memory, canvas }), ...messageCalls(memory), ...gpuCalls({ memory, card, canvas, complain }) };
    const missing = WebAssembly.Module.imports(module).filter(({ name }) => !calls[name]);
    if (missing.length) throw new Error(`The page lacks ${missing.map(({ name }) => name).join(", ")}`);
    const { exports } = await WebAssembly.instantiate(module, { env: calls });
    memory.exports = exports;
    exports.__wasm_call_ctors();
    const game = exports.start();
    if (!game) throw new Error("The game did not start. The console says why.");
    exports.step(game);
    await card.device.queue.onSubmittedWorkDone();
    say("running");
    globalThis.turns = 0;
    // A run that only compares states need not wait for the clock.
    const turns = new URLSearchParams(location.search).has("BLOODBIT_STATE") ? 100 : 1;
    await new Promise((end, stop) => {
        const turn = () => {
            try {
                let more = 1;
                for (let i = 0; i < turns && more; i++, globalThis.turns++) more = exports.step(game);
                if (more) return requestAnimationFrame(turn);
                globalThis.lastPicture = canvas.toDataURL();
                end();
            } catch (error) {
                stop(told(error, memory));
            }
        };
        requestAnimationFrame(turn);
    });
    if (document.documentElement.dataset.state === "running") say("ended");
}

play().catch(fail);
