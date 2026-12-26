// The door between the game and the page: `bloodbit.send(text)` and `bloodbit.onmessage = (text) => ...`. When another page shows this one in a frame,
// `{ bloodbit: text }` goes both ways by postMessage. That page has the same origin, or its origin stands in `<meta name="bloodbit-parent" content="https://...">`.
const friend = document.querySelector('meta[name="bloodbit-parent"]')?.content ?? location.origin;
const framed = parent !== self;
let waiting = [];
let bytes = new Uint8Array();

const door = {
    send(message) {
        const text = typeof message === "string" ? message : JSON.stringify(message);
        if (/[\r\n]/.test(text)) throw new Error("A message is one line of text. JSON.stringify makes one.");
        waiting.push(text);
    },
    onmessage: null,
};
globalThis.bloodbit = door;
document.dispatchEvent(new Event("bloodbit"));

addEventListener("message", ({ source, origin, data }) => {
    if (framed && source === parent && origin === friend && data?.bloodbit !== undefined) door.send(data.bloodbit);
});

export const messageCalls = (memory) => ({
    page_heard(to, room) {
        if (!bytes.length && waiting.length) {
            bytes = new TextEncoder().encode(`${waiting.join("\n")}\n`);
            waiting = [];
        }
        const part = bytes.subarray(0, room);
        memory.bytes(to, part.length).set(part);
        bytes = bytes.subarray(part.length);
        return part.length;
    },
    page_post(text, length) {
        const line = memory.text(text, length).trimEnd();
        door.onmessage?.(line);
        if (framed) parent.postMessage({ bloodbit: line }, friend);
    },
});
