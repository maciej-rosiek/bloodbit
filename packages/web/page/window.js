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
/// Those of the numbers of `window.Ask` that a page can do.
const ASKS = { page: 0, share: 1 };
/// What the unseen field has at first, so that the key that takes a letter away always finds one.
const FILLER = " ".repeat(32);
const PINCH = 11;
const TILT = 12;
const SWING = 13;
/// Less than this comes from no hand: a part of the weight, and radians.
const STILL_TILT = 0.004;
const STILL_SWING = 0.0005;
const WEIGHT = 9.80665;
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

/// How a phone is held and how it turns, as `window_sense` in `packages/window/sdl.c` tells it. Some browsers ask the player, and only at a touch.
function phoneWatcher(waiting) {
    const Motion = globalThis.DeviceMotionEvent;
    const asks = typeof Motion?.requestPermission === "function";
    // The browsers of an iPhone count the weight the other way round, and only they know this style.
    const sign = CSS.supports("-webkit-touch-callout", "none") ? -1 : 1;
    let up, told, swung;
    const forget = () => { up = null; told = [0, 0, 0]; swung = [0, 0]; };
    const asHeld = (x, y) => [[x, y], [-y, x], [-x, -y], [y, -x]][Math.round((screen.orientation?.angle ?? globalThis.orientation ?? 0) / 90 + 4) % 4];
    const onMotion = ({ accelerationIncludingGravity: weight, rotationRate: rate, interval }) => {
        if (weight?.x != null) {
            const now = [...asHeld(weight.x, weight.y), weight.z].map((one) => one * sign / WEIGHT);
            up = up ? up.map((one, i) => one + (now[i] - one) * 0.3) : now;
        }
        if (rate?.beta == null) return;
        const seconds = Math.min(interval > 1 ? interval / 1000 : interval, 0.1);
        const [right, above] = asHeld(rate.alpha, rate.beta).map((one) => one * Math.PI / 180 * seconds);
        swung = [swung[0] - above, swung[1] + right];
    };
    const listen = () => addEventListener("devicemotion", onMotion);
    const onTouch = () => {
        removeEventListener("pointerup", onTouch);
        Motion.requestPermission().then((answer) => { if (answer === "granted") listen(); }).catch(() => {});
    };
    forget();
    return {
        sense(yes) {
            forget();
            removeEventListener("devicemotion", onMotion);
            removeEventListener("pointerup", onTouch);
            if (!yes || !Motion) return 0;
            listen();
            if (asks) addEventListener("pointerup", onTouch);
            return 1;
        },
        look() {
            if (up && up.reduce((all, one, i) => all + Math.abs(one - told[i]), 0) > STILL_TILT) {
                told = up;
                waiting.push({ kind: TILT, x: up[0], y: up[1], across: up[2] });
            }
            if (Math.abs(swung[0]) + Math.abs(swung[1]) < STILL_SWING) return;
            waiting.push({ kind: SWING, x: swung[0], y: swung[1] });
            swung = [0, 0];
        },
    };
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

/// The stick among the numbers of the buttons, as in `packages/bloodbit/glass.blood`.
const STICK_PIECE = 99;

/// So far beside a button a thumb still means it.
const NEAR_A_BUTTON = 22;
const GAP_OF_THUMBS = 12;
const GLASS_KINDS = { 4: "above", 6: "above", 13: "steer", 14: "steer", [STICK_PIECE]: "stick" };
const SIDES_OF_KINDS = { above: "above", steer: "left", stick: "left", thumb: "right" };

/// The stick and the buttons for fingers, which act as the gamepad of the first seat. A finger that begins here never reaches the game below, also when it slides away or the buttons change.
function makeGlass(waiting, canvas) {
    const pieces = new Map();
    const fingers = new Map();
    const push = (button, pressed) => waiting.push({ kind: PAD, key: 0, button, pressed: Number(pressed) });
    const lean = (across, down) => {
        const long = Math.max(Math.hypot(across, down), 1);
        [across, down].forEach((value, axis) => waiting.push({ kind: STICK, key: 0, button: axis, x: value / long }));
        const { element, wide } = pieces.get(STICK_PIECE);
        element.style.setProperty("--x", `${(across / long) * (wide / 2)}px`);
        element.style.setProperty("--y", `${(down / long) * (wide / 2)}px`);
    };
    const show = (number, held) => {
        const { element } = pieces.get(number);
        if (held === element.classList.contains("held")) return;
        element.classList.toggle("held", held);
        if (number !== STICK_PIECE) push(number, held);
        else if (!held) lean(0, 0);
    };
    const hold = (finger, number) => {
        const old = finger.on;
        if (old === number) return;
        finger.on = number;
        for (const one of [old, number]) if (pieces.has(one)) show(one, [...fingers.values()].some(({ on }) => on === one));
    };
    const spot = ({ clientX, clientY }) => {
        const { left, top } = canvas.getBoundingClientRect();
        return { x: clientX - left, y: clientY - top };
    };
    const away = ({ x, y, wide, high, round }, at) => {
        const [across, down] = [Math.abs(at.x - x - wide / 2), Math.abs(at.y - y - high / 2)];
        return round ? Math.hypot(across, down) - wide / 2 : Math.hypot(Math.max(across - wide / 2, 0), Math.max(down - high / 2, 0));
    };
    const nearest = (at, reach, side) => {
        const [found] = [...pieces.values()].filter((piece) => !side || piece.side === side).map((piece) => ({ piece, far: away(piece, at) })).sort((one, other) => one.far - other.far);
        return found?.far <= reach ? found.piece : null;
    };
    /// The corner of the window where a thumb lies: from the edges to the last of its buttons.
    const corner = (at) => ["left", "right"].find((side) => {
        const mine = [...pieces.values()].filter((piece) => piece.side === side);
        if (!mine.length || at.y < Math.min(...mine.map(({ y }) => y)) - GAP_OF_THUMBS) return false;
        return side === "left" ? at.x < Math.max(...mine.map(({ x, wide }) => x + wide)) + GAP_OF_THUMBS : at.x > Math.min(...mine.map(({ x }) => x)) - GAP_OF_THUMBS;
    });
    const follow = (finger, at) => {
        if (finger.on === STICK_PIECE) {
            const { x, y, wide } = pieces.get(STICK_PIECE);
            return lean((at.x - x) / (wide / 2) - 1, (at.y - y) / (wide / 2) - 1);
        }
        const below = nearest(at, 0, finger.side);
        if (below && below.number !== STICK_PIECE) hold(finger, below.number);
    };
    const onDown = (event) => {
        if (event.target !== canvas || event.pointerType === "mouse") return;
        const at = spot(event);
        const piece = nearest(at, NEAR_A_BUTTON);
        const side = piece?.side ?? corner(at);
        if (!side) return;
        event.preventDefault();
        event.stopPropagation();
        const finger = { on: null, side };
        fingers.set(event.pointerId, finger);
        const number = piece?.number ?? (side === "left" && pieces.has(STICK_PIECE) ? STICK_PIECE : null);
        if (number === STICK_PIECE && [...fingers.values()].some(({ on }) => on === STICK_PIECE)) return;
        hold(finger, number);
        if (number === STICK_PIECE) follow(finger, at);
    };
    const onMore = (event) => {
        const finger = fingers.get(event.pointerId);
        if (!finger) return;
        event.preventDefault();
        event.stopPropagation();
        if (event.type === "pointermove") return follow(finger, spot(event));
        hold(finger, null);
        fingers.delete(event.pointerId);
    };
    addEventListener("pointerdown", onDown, { capture: true, passive: false });
    for (const kind of ["pointermove", "pointerup", "pointercancel"]) addEventListener(kind, onMore, { capture: true, passive: false });
    addEventListener("blur", () => { fingers.forEach((finger) => hold(finger, null)); fingers.clear(); });

    return (lines) => {
        if (!matchMedia("(pointer: coarse)").matches) return 0;
        waiting.push({ kind: SEAT, key: 0, pressed: 1 });
        const wishes = lines.split("\n").filter(Boolean).map((line) => {
            const [number, x, y, wide, high, ...name] = line.split(" ");
            return { number: Number(number), x: Number(x), y: Number(y), wide: Number(wide), high: Number(high), name: name.join(" ") };
        });
        for (const [number, { element }] of pieces) {
            if (wishes.some((wish) => wish.number === number)) continue;
            fingers.forEach((finger) => { if (finger.on === number) hold(finger, null); });
            element.remove();
            pieces.delete(number);
        }
        const { left, top } = canvas.getBoundingClientRect();
        for (const wish of wishes) {
            const { number, x, y, wide, high, name } = wish;
            const kind = GLASS_KINDS[number] ?? "thumb";
            const element = pieces.get(number)?.element ?? document.body.appendChild(document.createElement("div"));
            element.classList.add("glass", kind);
            element.textContent = name;
            Object.assign(element.style, { left: `${left + x}px`, top: `${top + y}px`, width: `${wide}px`, height: `${high}px` });
            pieces.set(number, { ...wish, element, round: kind !== "steer", side: SIDES_OF_KINDS[kind] });
        }
        return Number(wishes.length > 0);
    };
}

export function windowCalls({ memory, canvas }) {
    const waiting = [];
    const watchPads = padWatcher(waiting);
    const phone = phoneWatcher(waiting);
    const layGlass = makeGlass(waiting, canvas);
    let watched = false;
    let typed = "";
    let pasted = "";
    let caught = false;
    const notches = { across: 0, down: 0 };
    let rate = 0;
    let sound = null;
    let soundEnd = 0;
    let touched = false;
    let clock = { at: -1, since: 0, moved: false };

    const spoken = document.querySelector("#spoken") ?? document.createElement("div");
    const written = document.querySelector("#written") ?? document.createElement("input");
    let writes = false;
    let before = FILLER;
    const notch = document.querySelector("#notch") ?? document.createElement("div");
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
    // Only a field of the page opens the keyboard of a phone. The game draws its own, and this one lies unseen over it.
    const openKeyboard = () => {
        if (!writes) return;
        written.value = before = FILLER;
        written.focus();
    };
    const onWritten = () => {
        const now = written.value;
        let same = 0;
        while (same < now.length && now[same] === before[same]) same++;
        for (let i = same; i < before.length; i++) for (const pressed of [1, 0]) waiting.push({ kind: KEY, key: KEYS.Backspace, pressed });
        for (const text of now.slice(same)) waiting.push({ kind: TEXT, text });
        before = now;
    };
    const onKey = (event) => {
        if (event.isComposing || event.key === "Unidentified" || event.key === "Process") return;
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
        const before = fingers.get(event.pointerId);
        const down = event.type === "pointerdown";
        if (event.pointerType === "mouse" || !down && !before) return;
        event.preventDefault();
        const wide = fingers.size === 2 ? spread() : 0;
        if (down || event.type === "pointermove") fingers.set(event.pointerId, event);
        else {
            fingers.delete(event.pointerId);
            lifted = performance.now();
        }
        if (event.type === "pointermove") {
            if (fingers.size === 1 && before) {
                const moved = { across: (event.clientX - before.clientX) * density(), down: (event.clientY - before.clientY) * density() };
                if (moved.across || moved.down) waiting.push({ kind: MOTION, ...place(event), ...moved, buttons: 1 });
            } else if (fingers.size === 2) {
                const ratio = Math.max(12, spread()) / Math.max(12, wide);
                if (ratio !== 1) waiting.push({ kind: PINCH, x: Math.log(ratio) });
            }
        } else if (fingers.size === Number(down)) {
            waiting.push({ kind: BUTTON, button: 1, pressed: Number(down), clicks: 1, ...place(event), buttons: Number(down) });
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
        !fingers.size && performance.now() - lifted >= AFTER_A_FINGER_MS && waiting.push({ kind: MOTION, ...place(event), across: event.movementX * density(), down: event.movementY * density(), ...held(event) }),
    );
    canvas.addEventListener("wheel", onWheel, { passive: false });
    canvas.addEventListener("contextmenu", (event) => event.preventDefault());
    addEventListener("paste", (event) => { pasted = event.clipboardData.getData("text"); });
    addEventListener("blur", () => { fingers.clear(); waiting.push({ kind: AWAY }); });
    document.addEventListener("pointerlockchange", () => { if (caught && !document.pointerLockElement) waiting.push({ kind: AWAY }); });
    written.addEventListener("input", onWritten);
    // Safari opens the keyboard only while a finger lifts.
    addEventListener("pointerup", () => { if (writes && document.activeElement !== written) openKeyboard(); });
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
        window_surface: () => 0n,
        window_size(width, height, dense) {
            memory.put(width, "u32", canvas.width);
            memory.put(height, "u32", canvas.height);
            memory.put(dense, "f32", density());
        },
        window_edge(across, down) {
            const sides = getComputedStyle(notch);
            const pixels = (one, other) => Math.round(Math.max(parseFloat(sides[one]) || 0, parseFloat(sides[other]) || 0) * density());
            memory.put(across, "u32", pixels("paddingLeft", "paddingRight"));
            memory.put(down, "u32", pixels("paddingTop", "paddingBottom"));
        },
        window_next(to) {
            if (!watched) {
                watchPads();
                phone.look();
            }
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
        window_glass: (pieces, length) => layGlass(memory.text(pieces, length)),
        window_tell(text, length) {
            const words = memory.text(text, length);
            spoken.append(Object.assign(document.createElement("p"), { textContent: words }));
            while (spoken.childElementCount > MOST_SPOKEN) spoken.firstElementChild.remove();
        },
        window_languages: (to, room) => BigInt(memory.putText(to, room, navigator.languages.join(" "))),
        window_sense: (yes) => phone.sense(yes),
        // A browser tells no heat, and it chooses the pace itself.
        window_heat: () => 0,
        window_pace() {},
        window_rest() {},
        window_rumble(seat, low, high, seconds) {
            const pad = navigator.getGamepads?.()[seat];
            pad?.vibrationActuator?.playEffect?.("dual-rumble", { duration: seconds * 1000, strongMagnitude: low, weakMagnitude: high }).catch(() => {});
            if (!pad && seat === 0 && matchMedia("(pointer: coarse)").matches) navigator.vibrate?.(seconds * 1000);
        },
        window_ask(what, name, nameLength, title, titleLength, words, wordsLength) {
            if (what === ASKS.page) {
                open(memory.text(name, nameLength), "_blank", "noopener");
                return 1;
            }
            if (what !== ASKS.share || !navigator.share) return 0;
            navigator.share({ text: memory.text(words, wordsLength) }).catch(() => {});
            return 1;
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
        window_shop_sell() {},
        window_shop_price: () => 0n,
        window_shop_buy: () => 0,
        window_shop_restore() {},
        window_shop_sale: () => 0n,
        window_shop_settle() {},
        window_change(how) {
            if (how === 1) canvas.requestFullscreen?.().catch(() => {});
            if (how === 2 && document.fullscreenElement) document.exitFullscreen();
        },
        window_write(how, x, y, width, height) {
            if (!matchMedia("(pointer: coarse)").matches) return;
            writes = how > 0;
            if (!writes) return written.blur();
            const { left, top } = canvas.getBoundingClientRect();
            Object.assign(written.style, { left: `${left + x / density()}px`, top: `${top + y / density()}px`, width: `${width / density()}px`, height: `${height / density()}px` });
            if (how === 2) openKeyboard();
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
