import { struct } from "./memory.js";

const HAPPENING = struct({ kind: "u32", pressed: "u32", echo: "u32", button: "u32", buttons: "u32", clicks: "u32", ctrl: "u32", shift: "u32", key: "i64", x: "f32", y: "f32", across: "f32", down: "f32" });
const KEY = 2;
const BUTTON = 3;
const MOTION = 4;
const TEXT = 5;
const SIZE = 6;
const AWAY = 7;
const PAD = 8;
const STICK = 9;
const SEAT = 10;
const WEB = 4;
const SEATS = 4;
const MOST_SPOKEN = 5;
const PAD_BUTTONS = [0, 1, 2, 3, 9, 10, null, null, 4, 6, 7, 8, 11, 12, 13, 14, 5];
const TRIGGERS = [[6, 4], [7, 5]];

const KEYS = {
    Escape: 4194305, Tab: 4194306, Backspace: 4194308, Enter: 4194309, NumpadEnter: 4194310, Insert: 4194311, Delete: 4194312, Pause: 4194313, PrintScreen: 4194314,
    Home: 4194317, End: 4194318, ArrowLeft: 4194319, ArrowUp: 4194320, ArrowRight: 4194321, ArrowDown: 4194322, PageUp: 4194323, PageDown: 4194324,
    ShiftLeft: 4194325, ShiftRight: 4194325, ControlLeft: 4194326, ControlRight: 4194326, MetaLeft: 4194327, MetaRight: 4194327, AltLeft: 4194328, AltRight: 4194328, CapsLock: 4194329,
    NumpadMultiply: 4194433, NumpadDivide: 4194434, NumpadSubtract: 4194435, NumpadDecimal: 4194436, NumpadAdd: 4194437, Numpad0: 4194438, Space: 32,
};
const FIRST_F_KEY = 4194332;
const FIRST_PAD_DIGIT = 4194438;
const BUTTONS = [1, 3, 2, 8, 9];
const HELD_BUTTONS = [[1, 1], [2, 2], [4, 4], [8, 128], [16, 256]];
const WHEEL = { up: 4, down: 5, left: 6, right: 7 };
const PIXELS_IN_A_NOTCH = 100;
const LINES_IN_A_NOTCH = 3;
const POINTERS = ["default", "pointer", "text", "move", "crosshair"];
const SIDES = 2;
const MOST_DENSITY = 2;
const PIXELS_OF_A_PINCH = 24;
const AFTER_A_FINGER_MS = 800;
const DEAD_SOUND_MS = 1000;
const STILL_SOUND_MS = 300;

function keyOf({ code, key }) {
    if (KEYS[code]) return KEYS[code];
    const [, group, digits] = /^(F|Digit|Numpad)(\d+)$/.exec(code) ?? [];
    if (group === "F") return FIRST_F_KEY + Number(digits) - 1;
    if (group === "Digit") return digits.charCodeAt(0);
    if (group === "Numpad") return FIRST_PAD_DIGIT + Number(digits);
    return key.length === 1 ? key.toUpperCase().charCodeAt(0) : 0;
}

/// Browsers tell nothing about gamepads by themselves: this compares them with how they were.
function padWatcher(waiting) {
    const seats = Array.from({ length: SEATS }, () => null);
    const lookAt = (pad, seat) => {
        if (Boolean(pad) !== Boolean(seats[seat])) waiting.push({ kind: SEAT, key: seat, pressed: Number(Boolean(pad)) });
        if (!pad) { seats[seat] = null; return; }
        const old = seats[seat] ?? { buttons: [], axes: [] };
        const buttons = pad.buttons.map(({ pressed }) => pressed);
        const axes = [...pad.axes.slice(0, 4)];
        for (const [button, axis] of TRIGGERS) axes[axis] = pad.buttons[button]?.value ?? 0;
        buttons.forEach((pressed, i) => {
            const button = PAD_BUTTONS[i] ?? null;
            if (button !== null && pressed !== (old.buttons[i] ?? false)) waiting.push({ kind: PAD, key: seat, button, pressed: Number(pressed) });
        });
        axes.forEach((value, axis) => { if (value !== (old.axes[axis] ?? 0)) waiting.push({ kind: STICK, key: seat, button: axis, x: value }); });
        seats[seat] = { buttons, axes };
    };
    return () => {
        const pads = document.hasFocus() ? navigator.getGamepads?.() ?? [] : [];
        for (let seat = 0; seat < SEATS; seat++) lookAt(pads[seat]?.mapping === "standard" ? pads[seat] : null, seat);
    };
}

/// The buttons that pause or change the view are small and above, where no thumb lies. Left and Right are for the left thumb.
const CORNERS = { 4: "above", 6: "above first", 13: "steer", 14: "steer second" };

/// Of thumb buttons, so that they stay on a phone that stands and beside the stick.
const MOST_IN_A_ROW = 4;

/// Lets go of what the fingers hold on the glass that is there now.
let liftGlass = () => {};

/// Sticks and buttons for fingers, which act as the gamepad of the first seat.
function layGlass(waiting, stick, lines) {
    liftGlass();
    liftGlass = () => {};
    document.querySelectorAll(".glass").forEach((old) => old.remove());
    if (!matchMedia("(pointer: coarse)").matches) return 0;
    const add = (kind, name, follow) => {
        const piece = Object.assign(document.createElement("div"), { className: `glass ${kind}`, textContent: name });
        for (const type of ["pointerdown", "pointermove", "pointerup", "pointercancel"]) {
            piece.addEventListener(type, (event) => {
                event.preventDefault();
                follow(piece, event, type === "pointerdown" || type === "pointermove");
            }, { passive: false });
        }
        document.body.append(piece);
        return piece;
    };
    waiting.push({ kind: SEAT, key: 0, pressed: 1 });

    let thumb = null;
    const lean = (piece, way) => {
        const long = Math.max(Math.hypot(way.x, way.y), 1);
        Object.entries(way).forEach(([name, value], axis) => {
            waiting.push({ kind: STICK, key: 0, button: axis, x: value / long });
            piece.style.setProperty(`--${name}`, `${(value / long) * (piece.clientWidth / 2)}px`);
        });
    };
    const stickPiece = stick && add("stick", "", (piece, event, holds) => {
        if (event.type === "pointerdown") thumb ??= event.pointerId;
        if (event.pointerId !== thumb) return;
        if (!holds) thumb = null;
        piece.classList.toggle("held", holds);
        const { left, top, width } = piece.getBoundingClientRect();
        const half = width / 2;
        lean(piece, holds ? { x: (event.clientX - left - half) / half, y: (event.clientY - top - half) / half } : { x: 0, y: 0 });
    });

    // Each finger holds one button, and slides to its neighbours without lifting.
    const fingers = new Map();
    const hold = (finger, piece) => {
        const old = fingers.get(finger);
        if (old === piece) return;
        if (piece) fingers.set(finger, piece);
        else fingers.delete(finger);
        for (const one of [old, piece]) {
            const held = [...fingers.values()].includes(one);
            if (!one || held === one.classList.contains("held")) continue;
            one.classList.toggle("held", held);
            waiting.push({ kind: PAD, key: 0, button: Number(one.dataset.button), pressed: Number(held) });
        }
    };
    const wishes = lines.split("\n").filter(Boolean);
    const wide = wishes.filter((line) => !CORNERS[parseInt(line, 10)]).length > MOST_IN_A_ROW ? MOST_IN_A_ROW - 1 : MOST_IN_A_ROW;
    let count = 0;
    wishes.forEach((line) => {
        const button = parseInt(line, 10);
        const corner = CORNERS[button];
        const piece = add(`button ${corner ?? "thumb"}`, line.slice(line.indexOf(" ") + 1), (mine, event, holds) => {
            if (event.type === "pointerdown") return hold(event.pointerId, mine);
            if (!holds) return hold(event.pointerId, null);
            const below = fingers.has(event.pointerId) && document.elementFromPoint(event.clientX, event.clientY)?.closest(".glass.button");
            if (below && below.dataset.group === mine.dataset.group) hold(event.pointerId, below);
        });
        piece.dataset.button = button;
        piece.dataset.group = (corner ?? "thumb").split(" ")[0];
        if (corner) return;
        piece.style.setProperty("--across", count % wide);
        piece.style.setProperty("--up", Math.floor(count++ / wide));
    });
    liftGlass = () => {
        for (const finger of [...fingers.keys()]) hold(finger, null);
        if (thumb !== null) lean(stickPiece, { x: 0, y: 0 });
    };
    return Number(stick || lines !== "");
}

export function windowCalls({ memory, canvas }) {
    const waiting = [];
    const watchPads = padWatcher(waiting);
    let watched = false;
    let typed = "";
    let pasted = "";
    let caught = false;
    const notches = { across: 0, down: 0, pinch: 0 };
    let rate = 0;
    let sound = null;
    let soundEnd = 0;
    let touched = false;
    let clock = { at: -1, since: 0, moved: false };

    const spoken = document.querySelector("#spoken") ?? document.createElement("div");
    const maxSide = Number(canvas.dataset.maxSide) || Infinity;
    const density = () => Math.min(devicePixelRatio, MOST_DENSITY, maxSide / Math.max(canvas.clientWidth, canvas.clientHeight, 1));
    const fingers = new Map();
    let lifted = -Infinity;

    const place = ({ clientX, clientY }) => {
        const { left, top } = canvas.getBoundingClientRect();
        return { x: (clientX - left) * density(), y: (clientY - top) * density() };
    };
    const held = ({ buttons = 0, ctrlKey, metaKey, shiftKey }) => ({
        buttons: HELD_BUTTONS.reduce((all, [ours, theirs]) => (buttons & ours ? all | theirs : all), 0),
        ctrl: Number(ctrlKey || metaKey),
        shift: Number(shiftKey),
    });
    const fit = () => {
        canvas.width = Math.max(Math.round(canvas.clientWidth * density()), 1);
        canvas.height = Math.max(Math.round(canvas.clientHeight * density()), 1);
        waiting.push({ kind: SIZE });
    };
    const openSound = () => {
        const mine = new AudioContext({ sampleRate: rate });
        sound = mine;
        soundEnd = 0;
        clock = { at: -1, since: performance.now(), moved: false };
        mine.addEventListener("statechange", () => { if (sound === mine) document.documentElement.dataset.sound = mine.state; });
        mine.resume().catch(() => {});
    };
    const dropSound = () => {
        sound?.close().catch(() => {});
        sound = null;
    };
    const soundMoves = () => sound?.state === "running" && clock.moved && performance.now() - clock.since < STILL_SOUND_MS;
    // A phone allows sound only when a finger lifts. After a trip to another app it may also say that a sound runs while its clock stands still, so only a moving clock counts.
    const startSound = (event) => {
        if (!rate || document.hidden) return;
        touched = true;
        if (event?.type === "pointerup" && !soundMoves()) dropSound();
        if (!sound) openSound();
        else if (sound.state !== "running") sound.resume().catch(() => {});
    };
    const comeBack = () => { if (touched) startSound(); };
    const soundRuns = () => {
        if (sound?.state !== "running") return false;
        const now = performance.now();
        if (sound.currentTime !== clock.at) clock = { at: sound.currentTime, since: now, moved: clock.at >= 0 };
        if (now - clock.since < DEAD_SOUND_MS) return true;
        // One that never moved waits for a finger.
        if (clock.moved) {
            dropSound();
            comeBack();
        }
        return false;
    };
    const onKey = (event) => {
        const pressed = event.type === "keydown";
        waiting.push({ kind: KEY, key: keyOf(event), pressed: Number(pressed), echo: Number(event.repeat), ...held(event) });
        const command = event.ctrlKey || event.metaKey || event.altKey;
        if (pressed && event.key.length === 1 && !command) waiting.push({ kind: TEXT, text: event.key });
        if (!command && !/^F\d+$/.test(event.key)) event.preventDefault();
    };
    const onButton = (event) => {
        if (performance.now() - lifted < AFTER_A_FINGER_MS) return;
        waiting.push({ kind: BUTTON, button: BUTTONS[event.button], pressed: Number(event.type === "mousedown"), clicks: event.detail, ...place(event), ...held(event) });
    };
    const turnWheel = (button, event) => {
        const like = { kind: BUTTON, button, ...place(event), ...held(event) };
        waiting.push({ ...like, pressed: 1 }, { ...like, pressed: 0 });
    };
    const onWheel = (event) => {
        event.preventDefault();
        const notch = event.deltaMode === WheelEvent.DOM_DELTA_PIXEL ? PIXELS_IN_A_NOTCH : LINES_IN_A_NOTCH;
        notches.across += event.deltaX / notch;
        notches.down += event.deltaY / notch;
        for (; notches.down >= 1; notches.down--) turnWheel(WHEEL.down, event);
        for (; notches.down <= -1; notches.down++) turnWheel(WHEEL.up, event);
        for (; notches.across >= 1; notches.across--) turnWheel(WHEEL.right, event);
        for (; notches.across <= -1; notches.across++) turnWheel(WHEEL.left, event);
    };

    const spread = () => {
        const [one, other] = [...fingers.values()];
        return Math.hypot(one.clientX - other.clientX, one.clientY - other.clientY);
    };
    const onFinger = (event) => {
        if (event.pointerType === "mouse") return;
        event.preventDefault();
        const before = fingers.get(event.pointerId);
        const down = event.type === "pointerdown";
        const wide = fingers.size === 2 ? spread() : 0;
        if (down || event.type === "pointermove") fingers.set(event.pointerId, event);
        else {
            fingers.delete(event.pointerId);
            lifted = performance.now();
        }
        if (event.type === "pointermove") {
            if (fingers.size === 1 && before) {
                const moved = { across: (event.clientX - before.clientX) * density(), down: (event.clientY - before.clientY) * density() };
                waiting.push({ kind: MOTION, ...place(event), ...moved, buttons: 1 });
            } else if (fingers.size === 2) {
                notches.pinch += spread() - wide;
                for (; notches.pinch >= PIXELS_OF_A_PINCH; notches.pinch -= PIXELS_OF_A_PINCH) turnWheel(WHEEL.up, event);
                for (; notches.pinch <= -PIXELS_OF_A_PINCH; notches.pinch += PIXELS_OF_A_PINCH) turnWheel(WHEEL.down, event);
            }
        } else if (fingers.size === Number(down)) {
            waiting.push({ kind: MOTION, ...place(event) }, { kind: BUTTON, button: 1, pressed: Number(down), clicks: 1, ...place(event), buttons: Number(down) });
        }
    };

    for (const kind of ["pointerdown", "pointermove", "pointerup", "pointercancel"]) canvas.addEventListener(kind, onFinger, { passive: false });
    for (const kind of ["pointerdown", "pointerup", "keydown"]) addEventListener(kind, startSound, { capture: true });
    // Safari sends a mouse after each finger, which would be a second tap.
    for (const kind of ["touchstart", "touchmove", "touchend"]) addEventListener(kind, (event) => { if (event.cancelable) event.preventDefault(); }, { passive: false });
    document.addEventListener("visibilitychange", () => (document.hidden ? dropSound() : comeBack()));
    addEventListener("pagehide", dropSound);
    addEventListener("pageshow", comeBack);
    addEventListener("focus", comeBack);
    addEventListener("keydown", onKey);
    addEventListener("keyup", onKey);
    addEventListener("mouseup", onButton);
    canvas.addEventListener("mousedown", (event) => {
        onButton(event);
        if (caught && !document.pointerLockElement) canvas.requestPointerLock?.();
    });
    addEventListener("mousemove", (event) =>
        waiting.push({ kind: MOTION, ...place(event), across: event.movementX * density(), down: event.movementY * density(), ...held(event) }),
    );
    canvas.addEventListener("wheel", onWheel, { passive: false });
    canvas.addEventListener("contextmenu", (event) => event.preventDefault());
    addEventListener("paste", (event) => { pasted = event.clipboardData.getData("text"); });
    addEventListener("blur", () => waiting.push({ kind: AWAY }));
    document.addEventListener("pointerlockchange", () => { if (caught && !document.pointerLockElement) waiting.push({ kind: AWAY }); });
    new ResizeObserver(fit).observe(canvas);

    return {
        window_open(title, length, width, height, system) {
            document.title = memory.text(title, length);
            memory.put(system, "u32", WEB);
            if (new URLSearchParams(location.search).has("BLOODBIT_PICTURE")) Object.assign(canvas.style, { flex: "none", width: `${width}px`, height: `${height}px` });
            fit();
            return 0;
        },
        window_trouble: () => 0n,
        window_close() {},
        window_run_library: () => -1,
        window_size(width, height, dense) {
            memory.put(width, "u32", canvas.width);
            memory.put(height, "u32", canvas.height);
            memory.put(dense, "f32", density());
        },
        window_next(to) {
            if (!watched) watchPads();
            const next = waiting.shift();
            watched = Boolean(next);
            if (!next) return 0;
            if (next.kind === TEXT) typed = next.text;
            memory.write(to, HAPPENING, next);
            return 1;
        },
        window_typed: (to, room) => BigInt(memory.putText(to, room, typed)),
        window_copy(text, length) { navigator.clipboard.writeText(memory.text(text, length)); },
        window_paste: (to, room) => BigInt(memory.putText(to, room, pasted)),
        window_pointer(shape) { canvas.style.cursor = POINTERS[shape] ?? POINTERS[0]; },
        window_glass(stick, buttons, length) { return layGlass(waiting, stick === 1, memory.text(buttons, length)); },
        window_tell(text, length) {
            const words = memory.text(text, length);
            spoken.append(Object.assign(document.createElement("p"), { textContent: words }));
            while (spoken.childElementCount > MOST_SPOKEN) spoken.firstElementChild.remove();
        },
        window_languages: (to, room) => BigInt(memory.putText(to, room, navigator.languages.join(" "))),
        window_rumble(seat, low, high, seconds) {
            navigator.getGamepads?.()[seat]?.vibrationActuator?.playEffect?.("dual-rumble", { duration: seconds * 1000, strongMagnitude: low, weakMagnitude: high }).catch(() => {});
        },
        window_shop_open: () => 0,
        window_shop_trouble: () => 0n,
        window_shop_turn() {},
        window_shop_close() {},
        window_shop_award: () => 0,
        window_shop_count: () => 0,
        window_shop_score: () => 0,
        window_shop_keep: () => 0,
        window_shop_kept: () => 0n,
        window_change(how) {
            if (how === 1) canvas.requestFullscreen?.().catch(() => {});
            if (how === 2 && document.fullscreenElement) document.exitFullscreen();
        },
        window_capture(yes) {
            caught = yes === 1;
            if (caught) canvas.requestPointerLock?.()?.catch?.(() => {});
            else if (document.pointerLockElement) document.exitPointerLock();
        },
        window_speaker(wanted) {
            rate = wanted;
            return 0;
        },
        window_silence: dropSound,
        window_speaking: () => Number(soundRuns()),
        window_queued: () => (sound ? Math.max(Math.round((soundEnd - sound.currentTime) * rate), 0) : 0),
        window_sound(from, count) {
            if (!sound) return;
            const both = new Float32Array(memory.bytes(from, count * 4).slice().buffer);
            const length = count / SIDES;
            const buffer = sound.createBuffer(2, length, rate);
            for (const side of [0, 1]) {
                const one = buffer.getChannelData(side);
                for (let i = 0; i < length; i++) one[i] = both[i * 2 + side];
            }
            const player = new AudioBufferSourceNode(sound, { buffer });
            player.connect(sound.destination);
            soundEnd = Math.max(soundEnd, sound.currentTime);
            player.start(soundEnd);
            soundEnd += buffer.duration;
        },
    };
}
