const SIZES = { u8: 1, u16: 2, u32: 4, i32: 4, f32: 4, pointer: 4, u64: 8, i64: 8 };
const READERS = {
    u8: (view, at) => view.getUint8(at),
    u16: (view, at) => view.getUint16(at, true),
    u32: (view, at) => view.getUint32(at, true),
    i32: (view, at) => view.getInt32(at, true),
    f32: (view, at) => view.getFloat32(at, true),
    pointer: (view, at) => view.getUint32(at, true),
    u64: (view, at) => Number(view.getBigUint64(at, true)),
    i64: (view, at) => Number(view.getBigInt64(at, true)),
};
const WRITERS = {
    u32: (view, at, value) => view.setUint32(at, value, true),
    f32: (view, at, value) => view.setFloat32(at, value, true),
    u64: (view, at, value) => view.setBigUint64(at, BigInt(value), true),
    i64: (view, at, value) => view.setBigInt64(at, BigInt(value), true),
};

const roundUp = (value, to) => Math.ceil(value / to) * to;

// The layout that C gives a struct: `{ name: "u32", place: ["f32", 3], inner: aStruct }`.
export function struct(fields) {
    let size = 0;
    let align = 1;
    const parts = Object.entries(fields).map(([name, given]) => {
        const [type, count] = Array.isArray(given) ? given : [given, 0];
        const inner = typeof type === "object";
        const one = inner ? type.size : SIZES[type];
        const step = inner ? type.align : one;
        const offset = roundUp(size, step);
        size = offset + one * (count || 1);
        align = Math.max(align, step);
        return { name, type, count, one, offset, inner };
    });
    return { parts, align, size: roundUp(size, align) };
}

export class Memory {
    #exports;
    #view;
    #encoder = new TextEncoder();
    #decoder = new TextDecoder();
    #sizes = new Map();

    set exports(exports) { this.#exports = exports; }
    get exports() { return this.#exports; }

    get view() {
        const { buffer } = this.#exports.memory;
        if (this.#view?.buffer !== buffer) this.#view = new DataView(buffer);
        return this.#view;
    }

    bytes(at, length) { return new Uint8Array(this.#exports.memory.buffer, at, length); }
    text(at, length) { return this.#decoder.decode(this.bytes(at, length)); }

    put(at, type, value) { WRITERS[type](this.view, at, value); }

    putText(at, room, text) {
        const bytes = this.#encoder.encode(text).subarray(0, room);
        this.bytes(at, room).set(bytes);
        return bytes.length;
    }

    read(at, layout) {
        const { view } = this;
        const made = {};
        for (const { name, type, count, one, offset, inner } of layout.parts) {
            const take = (place) => (inner ? this.read(place, type) : READERS[type](view, place));
            made[name] = count ? Array.from({ length: count }, (_, i) => take(at + offset + i * one)) : take(at + offset);
        }
        return made;
    }

    readAll(at, count, layout) { return Array.from({ length: count }, (_, i) => this.read(at + i * layout.size, layout)); }

    write(at, layout, values) {
        for (const { name, type, offset } of layout.parts) this.put(at + offset, type, values[name] ?? 0);
    }

    malloc = (size) => {
        const at = this.#exports.blood_alloc(Number(size), 16) >>> 0;
        this.#sizes.set(at, Number(size));
        return at;
    };

    free = (at) => {
        this.#exports.blood_free(at, this.#sizes.get(at));
        this.#sizes.delete(at);
    };
}
