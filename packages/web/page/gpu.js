import { struct } from "./memory.js";

const BUFFER = struct({ size: "u64", stride: "u32", usage: "u16", bytes: "u8", shared: "u8" });
const TEXTURE = struct({ kind: "u8", usage: "u16", format: "u8", width: "u16", height: "u16", depth: "u16", mips: "u16", layers: "u16", samples: "u8" });
const TEXTURE_VIEW = struct({ texture: "u64", kind: "u8", format: "u8", firstMip: "u16", mips: "u16", firstLayer: "u16", layers: "u16", firstSlice: "u16", slices: "u16", planes: "u8", swizzle: ["u8", 4], layout: "u8" });
const BUFFER_VIEW = struct({ buffer: "u64", kind: "u8", offset: "u64", size: "u64", format: "u8", stride: "u32" });
const SAMPLER = struct({ minify: "u8", magnify: "u8", mips: "u8", kind: "u8", anisotropy: "u8", bias: "f32", lowest: "f32", highest: "f32", u: "u8", v: "u8", w: "u8", compare: "u8" });
const RANGE = struct({ register: "u32", count: "u32", kind: "u8", stages: "u32", flags: "u8" });
const SET = struct({ space: "u32", ranges: "pointer", count: "u32" });
const LAYOUT = struct({ space: "u32", constants: "u64", constantCount: "u32", descriptors: "u64", descriptorCount: "u32", samplers: "u64", samplerCount: "u32", sets: "pointer", setCount: "u32", stages: "u32", flags: "u8" });
const FILL = struct({ set: "u64", range: "u32", first: "u32", descriptors: "pointer", count: "u32" });
const ATTRIBUTE = struct({ name: "u64", nameIndex: "u32", nameRest: "u32", location: "u32", offset: "u32", format: "u8", stream: "u16" });
const STREAM = struct({ slot: "u16", instance: "u8", stride: "u16" });
const INPUT = struct({ attributes: "pointer", attributeCount: "u8", streams: "pointer", streamCount: "u8" });
const SAMPLES = struct({ mask: "u32", count: "u8", alpha: "u8", places: "u8" });
const COLOUR = struct({ format: "u8", source: "u8", target: "u8", op: "u8", alphaSource: "u8", alphaTarget: "u8", alphaOp: "u8", mask: "u8", blend: "u8" });
const STAGE = struct({ stage: "u32", code: "u64", size: "u64", name: "u64", groups: ["u16", 3] });
const COMPUTE = struct({ layout: "u64", stage: STAGE, flags: "u8", robust: "u8", cache: "u64" });
const GRAPHICS = struct({
    layout: "u64", input: "u64", topology: "u8", patch: "u8", restart: "u8", bias: "f32", biasMost: "f32", biasSlope: "f32", fill: "u8", cull: "u8", frontLeft: "u8",
    clamp: "u8", smooth: "u8", conservative: "u8", rate: "u8", samples: "pointer", colours: "u64", colourCount: "u32", depthCompare: "u8", depthWrite: "u8", depthBounds: "u8",
    stencil: ["u8", 12], depthFormat: "u8", logic: "u8", views: "u32", manyViews: "u8", stages: "pointer", stageCount: "u32", flags: "u8", robust: "u8", cache: "u64",
});
const ATTACHMENT = struct({ view: "u64", clear: ["f32", 4], load: "u8", store: "u8", resolveOp: "u8", resolve: "u64" });
const PASS = struct({ colours: "pointer", colourCount: "u32", depth: ATTACHMENT, stencil: ATTACHMENT, rate: "u64", views: "u32" });
const SUBMIT = struct({ waits: "pointer", waitCount: "u32", commands: "pointer", commandCount: "u32", signals: "pointer", signalCount: "u32", chain: "u64", present: "u64" });
const REGION = struct({ x: "u16", y: "u16", z: "u16", width: "u16", height: "u16", depth: "u16", mip: "u16", layer: "u16", planes: "u8" });

const FORMATS = {
    1: "r8unorm", 5: "rg8unorm", 9: "bgra8unorm", 11: "rgba8unorm", 12: "rgba8unorm-srgb", 16: "r16unorm", 25: "rg16float", 30: "rgba16float", 33: "r32float", 42: "rgba32float",
    57: "bc3-rgba-unorm", 58: "bc3-rgba-unorm-srgb", 106: "depth32float",
};
const PIXEL_BYTES = { r8unorm: 1, rg8unorm: 2, rgba8unorm: 4, "rgba8unorm-srgb": 4, r16unorm: 2, rgba16float: 8, r32float: 4, rgba32float: 16 };
const LIGHT_VIEWS = { rgba8unorm: "rgba8unorm-srgb", "bc3-rgba-unorm": "bc3-rgba-unorm-srgb" };
const ATTRIBUTES = { 11: "unorm8x4", 13: "snorm8x4", 25: "float16x2", 27: "snorm16x4", 30: "float16x4", 31: "uint32", 32: "sint32", 33: "float32", 36: "float32x2", 39: "float32x3", 42: "float32x4" };
const COMPARES = { 1: "always", 2: "never", 3: "equal", 4: "not-equal", 5: "less", 6: "less-equal", 7: "greater", 8: "greater-equal" };
const FACTORS = ["zero", "one", "src", "one-minus-src", "dst", "one-minus-dst", "src-alpha", "one-minus-src-alpha", "dst-alpha", "one-minus-dst-alpha"];
const EDGES = ["repeat", "mirror-repeat", "clamp-to-edge"];
const CULLS = ["none", "front", "back"];
const SLOTS = {
    0: { sampler: { type: "filtering" } },
    2: { texture: { sampleType: "float" } },
    7: { buffer: { type: "uniform" } },
    8: { buffer: { type: "read-only-storage" } },
    9: { buffer: { type: "storage" } },
    32: { sampler: { type: "comparison" } },
    33: { texture: { sampleType: "float", viewDimension: "2d-array" } },
    34: { texture: { sampleType: "float", viewDimension: "3d" } },
    35: { texture: { sampleType: "depth" } },
    36: { texture: { sampleType: "unfilterable-float" } },
    37: { texture: { sampleType: "unfilterable-float", multisampled: true } },
};
const HELP = "Use a new version of Chrome, Edge, Safari or Firefox, and keep the drivers of the graphics card new. In Chrome on Linux you may have to switch on chrome://flags/#enable-unsafe-webgpu.";
const WISHES = ["float32-filterable", "texture-compression-bc"];
const VERTEX_BUFFER = 4;
const INDEX_BUFFER = 8;
const UNIFORM_BUFFER = 16;
const STORAGE_BUFFER = 1 | 2;
const INDIRECT_BUFFER = 32;
const COLOUR_VIEW = 7;
const DEPTH_VIEW = 8;
const LOAD_CLEAR = 1;
const STORE_DISCARD = 1;
const STORE_NOTHING = 2;
const VERTEX_STAGE = 2;
const COMPUTE_STAGE = 0x800;

const UNPACKED = { "bc3-rgba-unorm": "rgba8unorm", "bc3-rgba-unorm-srgb": "rgba8unorm-srgb" };

/// The pixels of BC3 blocks: 8 bytes of alpha and 8 bytes of colour for each 4 by 4 pixels.
export function unpackBc3(from, width, height, depth) {
    const to = new Uint8Array(width * height * depth * 4);
    const across = Math.ceil(width / 4), down = Math.ceil(height / 4);
    const alphas = new Uint8Array(8), colours = new Uint8Array(12);
    let at = 0;
    for (let block = 0; block < across * down * depth; block++, at += 16) {
        const layer = Math.floor(block / (across * down)), left = (block % across) * 4, top = (Math.floor(block / across) % down) * 4;
        const a = from[at], b = from[at + 1];
        alphas[0] = a;
        alphas[1] = b;
        for (let i = 1; i < 7; i++) alphas[i + 1] = a > b ? ((7 - i) * a + i * b + 3) / 7 : i < 5 ? ((5 - i) * a + i * b + 2) / 5 : i === 5 ? 0 : 255;
        for (let end = 0; end < 2; end++) {
            const word = from[at + 8 + end * 2] | from[at + 9 + end * 2] << 8;
            const red = word >> 11, green = word >> 5 & 63, blue = word & 31;
            colours[end * 3] = red << 3 | red >> 2;
            colours[end * 3 + 1] = green << 2 | green >> 4;
            colours[end * 3 + 2] = blue << 3 | blue >> 2;
        }
        for (let part = 0; part < 3; part++) {
            colours[6 + part] = (2 * colours[part] + colours[3 + part] + 1) / 3;
            colours[9 + part] = (colours[part] + 2 * colours[3 + part] + 1) / 3;
        }
        for (let y = 0; y < 4 && top + y < height; y++) {
            const row = from[at + 12 + y], first = at + 2 + (y >> 1) * 3;
            const steps = (from[first] | from[first + 1] << 8 | from[first + 2] << 16) >> (y & 1) * 12;
            for (let x = 0; x < 4 && left + x < width; x++) {
                const pixel = ((layer * height + top + y) * width + left + x) * 4, colour = (row >> x * 2 & 3) * 3;
                to[pixel] = colours[colour];
                to[pixel + 1] = colours[colour + 1];
                to[pixel + 2] = colours[colour + 2];
                to[pixel + 3] = alphas[steps >> x * 3 & 7];
            }
        }
    }
    return to;
}

const samplesOf = (count) => (count > 1 ? 4 : 1);

export async function openCard() {
    if (!isSecureContext) throw new Error("A browser lets a page draw only when its address starts with https:// or with http://localhost.");
    const adapter = await navigator.gpu?.requestAdapter({ powerPreference: "high-performance" });
    if (!adapter) throw new Error(`This browser ${navigator.gpu ? "gives this page no graphics card" : "has no WebGPU"}, and the game needs it to draw. ${HELP}`);
    const { maxTextureDimension2D, maxBufferSize, maxSampledTexturesPerShaderStage, maxSamplersPerShaderStage, maxInterStageShaderVariables, maxStorageBufferBindingSize } = adapter.limits;
    const device = await adapter.requestDevice({
        requiredFeatures: WISHES.filter((wish) => adapter.features.has(wish)),
        requiredLimits: { maxTextureDimension2D, maxBufferSize, maxSampledTexturesPerShaderStage, maxSamplersPerShaderStage, maxInterStageShaderVariables, maxStorageBufferBindingSize },
    });
    const { vendor, architecture, description } = adapter.info;
    // Phones have no BC pictures, and SwiftShader forgets the conversion when it reads a plain one as sRGB.
    const unpacks = !device.features.has("texture-compression-bc") || (adapter.info.isFallbackAdapter ?? adapter.isFallbackAdapter ?? false);
    return { device, unpacks, name: description || [vendor, architecture].filter(Boolean).join(" ") || "WebGPU" };
}

export function gpuCalls({ memory, card, canvas, complain }) {
    const { device } = card;
    const formatOf = (number) => (card.unpacks && UNPACKED[FORMATS[number]]) || FORMATS[number];
    const unpacked = new WeakSet();
    const { queue } = device;
    const context = canvas.getContext("webgpu");
    const screenFormat = navigator.gpu.getPreferredCanvasFormat();
    const things = [null];
    const free = [];
    const modules = new Map();
    let screenTexture = 0;

    device.addEventListener("uncapturederror", ({ error }) => complain(error instanceof GPUOutOfMemoryError ? "The graphics card has not enough free memory for this game. Close other games and pages, then load the page again." : `gpu: ${error.message}`), { once: true });

    const keep = (thing) => {
        const at = free.pop() ?? things.length;
        things[at] = thing;
        return at;
    };
    const thing = (handle) => things[Number(handle)];
    const give = (at, made) => {
        memory.put(at, "u64", keep(made));
        return 0;
    };
    const drop = (handle) => {
        const at = Number(handle);
        if (!at) return null;
        const held = things[at];
        things[at] = null;
        free.push(at);
        return held;
    };
    const nothing = () => 0;

    const moduleOf = ({ code, size }) => {
        if (!modules.has(code)) modules.set(code, device.createShaderModule({ code: `diagnostic(off, derivative_uniformity);\n${memory.text(code, size)}` }));
        return modules.get(code);
    };
    const seen = (handle) => {
        const { texture, view } = thing(handle);
        return view ?? (texture.now ??= context.getCurrentTexture().createView());
    };
    const blendOf = ({ source, target, alphaSource, alphaTarget }) => ({
        color: { srcFactor: FACTORS[source], dstFactor: FACTORS[target], operation: "add" },
        alpha: { srcFactor: FACTORS[alphaSource], dstFactor: FACTORS[alphaTarget], operation: "add" },
    });
    const copyToTexture = (texture, region, data) => {
        const { format } = texture;
        const origin = texture.dimension === "3d" ? [region.x, region.y, region.z] : [region.x, region.y, region.layer];
        if (unpacked.has(texture)) {
            const { width, height, depth } = region;
            const blocks = memory.bytes(data, Math.ceil(width / 4) * Math.ceil(height / 4) * depth * 16);
            queue.writeTexture({ texture, mipLevel: region.mip, origin }, unpackBc3(blocks, width, height, depth), { bytesPerRow: width * 4, rowsPerImage: height }, [width, height, depth]);
            return;
        }
        const packed = format.startsWith("bc");
        const bytesPerRow = packed ? Math.ceil(region.width / 4) * 16 : region.width * PIXEL_BYTES[format];
        const rowsPerImage = packed ? Math.ceil(region.height / 4) : region.height;
        const size = packed ? [Math.ceil(region.width / 4) * 4, Math.ceil(region.height / 4) * 4, region.depth] : [region.width, region.height, region.depth];
        queue.writeTexture({ texture, mipLevel: region.mip, origin }, memory.bytes(data, bytesPerRow * rowsPerImage * region.depth), { bytesPerRow, rowsPerImage }, size);
    };

    return {
        gpu_complaints: nothing,
        gpu_grower: nothing,
        gpu_free_grower: nothing,
        gpu_grow: nothing,
        gpu_ray_queries: nothing,
        gpu_tree: () => 4,
        gpu_build_tree: nothing,
        gpu_free_tree: nothing,
        gpu_world: () => 4,
        gpu_build_world: nothing,
        gpu_free_world: nothing,
        gpu_open(checked, name, room, to, toQueue) {
            memory.putText(name, room, card.name);
            give(to, device);
            return give(toQueue, queue);
        },
        gpu_close() { device.destroy(); },
        gpu_wait: nothing,
        gpu_wait_all: nothing,
        gpu_restart: nothing,
        gpu_barrier: nothing,
        gpu_batch: () => 1n,
        gpu_copy_batch: nothing,
        gpu_end_frame: nothing,
        gpu_streamer: (_, frames, to) => give(to, {}),
        gpu_allocator: (_, to) => give(to, {}),
        gpu_commands: (_, to) => give(to, {}),
        gpu_fence: (_, first, to) => give(to, {}),
        gpu_pool: (_, desc, to) => give(to, {}),

        gpu_clock: nothing,
        gpu_clear_marks: nothing,
        gpu_mark: nothing,
        gpu_copy_marks: nothing,
        gpu_read_marks: nothing,

        gpu_buffer(_, place, desc, to) {
            const { size, usage } = memory.read(desc, BUFFER);
            const has = (bit, use) => (usage & bit ? use : 0);
            return give(to, device.createBuffer({ size, usage: GPUBufferUsage.COPY_DST | has(VERTEX_BUFFER, GPUBufferUsage.VERTEX) | has(INDEX_BUFFER, GPUBufferUsage.INDEX) | has(UNIFORM_BUFFER, GPUBufferUsage.UNIFORM) | has(STORAGE_BUFFER, GPUBufferUsage.STORAGE) | has(INDIRECT_BUFFER, GPUBufferUsage.INDIRECT) }));
        },
        gpu_write(_, batch, to, offset, data, size) { queue.writeBuffer(thing(to), Number(offset), memory.bytes(data, Number(size))); },
        gpu_free_buffer(handle) { drop(handle)?.destroy(); },
        gpu_buffer_view(desc, to) {
            const { buffer, offset, size } = memory.read(desc, BUFFER_VIEW);
            return give(to, { binding: { buffer: thing(buffer), offset, size } });
        },

        gpu_texture(_, desc, to) {
            const shape = memory.read(desc, TEXTURE);
            const volume = shape.kind === 2;
            const format = formatOf(shape.format);
            const drawn = (shape.usage & ~1) !== 0;
            const texture = device.createTexture({
                format,
                size: [shape.width, shape.height, volume ? shape.depth : shape.layers],
                dimension: volume ? "3d" : "2d",
                mipLevelCount: shape.mips,
                sampleCount: samplesOf(shape.samples),
                usage: GPUTextureUsage.TEXTURE_BINDING | (drawn ? GPUTextureUsage.RENDER_ATTACHMENT : GPUTextureUsage.COPY_DST),
                viewFormats: (!drawn || shape.layers > 1) && LIGHT_VIEWS[format] ? [LIGHT_VIEWS[format]] : [],
            });
            if (format !== FORMATS[shape.format]) unpacked.add(texture);
            return give(to, texture);
        },
        gpu_texture_view(desc, to) {
            const wish = memory.read(desc, TEXTURE_VIEW);
            const texture = thing(wish.texture);
            if (texture.screen) return give(to, { texture });
            const painted = wish.kind === COLOUR_VIEW || wish.kind === DEPTH_VIEW;
            const view = texture.createView({
                format: formatOf(wish.format) ?? texture.format,
                dimension: texture.dimension === "3d" ? "3d" : wish.kind === 1 ? "2d-array" : "2d",
                ...(painted && { baseMipLevel: wish.firstMip, mipLevelCount: 1, baseArrayLayer: wish.firstLayer, arrayLayerCount: 1 }),
            });
            return give(to, { view, binding: view });
        },
        gpu_write_texture(_, batch, to, region, data) { copyToTexture(thing(to), memory.read(region, REGION), data); },
        gpu_free_texture(handle) { drop(handle)?.destroy(); },
        gpu_free_view: drop,
        gpu_free_fence: drop,
        gpu_free_pipeline: drop,
        gpu_sampler(_, desc, to) {
            const wish = memory.read(desc, SAMPLER);
            const filter = (number) => (number ? "linear" : "nearest");
            const smooth = wish.minify && wish.magnify && wish.mips;
            const sampler = device.createSampler({
                minFilter: filter(wish.minify),
                magFilter: filter(wish.magnify),
                mipmapFilter: filter(wish.mips),
                addressModeU: EDGES[wish.u],
                addressModeV: EDGES[wish.v],
                addressModeW: EDGES[wish.w],
                lodMinClamp: wish.lowest,
                lodMaxClamp: wish.highest,
                maxAnisotropy: smooth ? Math.max(wish.anisotropy, 1) : 1,
                ...(wish.compare && { compare: COMPARES[wish.compare] }),
            });
            return give(to, { binding: sampler });
        },

        gpu_layout(_, desc, to) {
            const { sets, setCount, stages } = memory.read(desc, LAYOUT);
            const visibility = stages === COMPUTE_STAGE ? GPUShaderStage.COMPUTE : GPUShaderStage.VERTEX | GPUShaderStage.FRAGMENT;
            const groups = memory.readAll(sets, setCount, SET).map(({ ranges, count }) =>
                device.createBindGroupLayout({ entries: memory.readAll(ranges, count, RANGE).map(({ register, kind }) => ({ binding: register, visibility, ...SLOTS[kind] })) }),
            );
            return give(to, { groups, whole: device.createPipelineLayout({ bindGroupLayouts: groups }) });
        },
        gpu_set(_, layout, to) { return give(to, { layout: thing(layout).groups[0], bound: [] }); },
        gpu_fill_set(ranges, count) {
            const changed = new Set();
            for (const { set, range, descriptors } of memory.readAll(ranges, count, FILL)) {
                thing(set).bound[range] = thing(memory.view.getBigUint64(descriptors, true)).binding;
                changed.add(thing(set));
            }
            for (const set of changed) set.group = device.createBindGroup({ layout: set.layout, entries: set.bound.map((resource, binding) => ({ binding, resource })) });
        },

        gpu_graphics(_, desc, to) {
            const wish = memory.read(desc, GRAPHICS);
            const stages = memory.readAll(wish.stages, wish.stageCount, STAGE);
            const vertex = stages.find(({ stage }) => stage === VERTEX_STAGE);
            const fragment = stages.find(({ stage }) => stage !== VERTEX_STAGE);
            const input = wish.input ? memory.read(wish.input, INPUT) : null;
            const attributes = input ? memory.readAll(input.attributes, input.attributeCount, ATTRIBUTE) : [];
            const streams = input ? memory.readAll(input.streams, input.streamCount, STREAM) : [];
            const colours = memory.readAll(wish.colours, wish.colourCount, COLOUR);
            return give(to, device.createRenderPipeline({
                layout: thing(wish.layout).whole,
                vertex: {
                    module: moduleOf(vertex),
                    buffers: streams.map(({ stride, instance }, at) => ({
                        arrayStride: stride,
                        stepMode: instance ? "instance" : "vertex",
                        attributes: attributes.filter(({ stream }) => stream === at).map(({ location, offset, format }) => ({ shaderLocation: location, offset, format: ATTRIBUTES[format] })),
                    })),
                },
                ...(fragment && {
                    fragment: {
                        module: moduleOf(fragment),
                        targets: colours.map((colour) => ({ format: FORMATS[colour.format], writeMask: colour.mask, ...(colour.blend && { blend: blendOf(colour) }) })),
                    },
                }),
                primitive: { topology: "triangle-list", frontFace: wish.frontLeft ? "ccw" : "cw", cullMode: CULLS[wish.cull] },
                ...(wish.depthFormat && {
                    depthStencil: {
                        format: FORMATS[wish.depthFormat],
                        depthWriteEnabled: wish.depthWrite === 1,
                        depthCompare: COMPARES[wish.depthCompare] ?? "always",
                        depthBias: Math.round(wish.bias),
                        depthBiasSlopeScale: wish.biasSlope,
                    },
                }),
                multisample: { count: samplesOf(memory.read(wish.samples, SAMPLES).count) },
            }));
        },

        gpu_compute(_, desc, to) {
            const wish = memory.read(desc, COMPUTE);
            return give(to, device.createComputePipeline({ layout: thing(wish.layout).whole, compute: { module: moduleOf(wish.stage) } }));
        },

        gpu_begin(commands) {
            thing(commands).encoder = device.createCommandEncoder();
            return 0;
        },
        gpu_finish(commands) {
            thing(commands).made = thing(commands).encoder.finish();
            return 0;
        },
        gpu_begin_pass(commands, desc) {
            const { colours, colourCount, depth } = memory.read(desc, PASS);
            const storeOp = ({ store }) => (store === STORE_DISCARD ? "discard" : "store");
            const loadOp = ({ load }) => (load === LOAD_CLEAR ? "clear" : "load");
            const pass = thing(commands).encoder.beginRenderPass({
                colorAttachments: memory.readAll(colours, colourCount, ATTACHMENT).map((colour) => ({
                    view: seen(colour.view),
                    loadOp: loadOp(colour),
                    storeOp: storeOp(colour),
                    clearValue: colour.clear,
                    ...(colour.resolve && { resolveTarget: seen(colour.resolve) }),
                })),
                ...(depth.view && {
                    depthStencilAttachment: {
                        view: seen(depth.view),
                        ...(depth.store === STORE_NOTHING ? { depthReadOnly: true } : { depthLoadOp: loadOp(depth), depthStoreOp: storeOp(depth), depthClearValue: depth.clear[0] }),
                    },
                }),
            });
            thing(commands).pass = pass;
        },
        gpu_end_pass(commands) { thing(commands).pass.end(); },
        gpu_set_layout: nothing,
        gpu_set_group(commands, index, set) { thing(commands).pass.setBindGroup(index, thing(set).group); },
        gpu_set_pipeline(commands, pipeline) { thing(commands).pass.setPipeline(thing(pipeline)); },
        gpu_set_vertices(commands, slot, buffer, offset) { thing(commands).pass.setVertexBuffer(slot, thing(buffer), Number(offset)); },
        gpu_set_indices(commands, buffer, offset) { thing(commands).pass.setIndexBuffer(thing(buffer), "uint32", Number(offset)); },
        gpu_set_view(commands, x, y, width, height) { thing(commands).pass.setViewport(x, y, width, height, 0, 1); },
        gpu_set_clip(commands, x, y, width, height) { thing(commands).pass.setScissorRect(x, y, width, height); },
        gpu_draw(commands, vertices, instances, first, firstInstance) { thing(commands).pass.draw(vertices, instances, first, firstInstance); },
        gpu_draw_indexed(commands, indices, instances, first, base, firstInstance) { thing(commands).pass.drawIndexed(indices, instances, first, base, firstInstance); },
        gpu_draw_indirect(commands, buffer, offset) { thing(commands).pass.drawIndexedIndirect(thing(buffer), Number(offset)); },
        gpu_dispatch(commands, layout, set, pipeline, across, down) {
            const pass = thing(commands).encoder.beginComputePass();
            pass.setPipeline(thing(pipeline));
            pass.setBindGroup(0, thing(set).group);
            pass.dispatchWorkgroups(across, down);
            pass.end();
        },
        gpu_copy_buffer: nothing,
        gpu_submit(_, desc) {
            const { commands, commandCount } = memory.read(desc, SUBMIT);
            queue.submit(Array.from({ length: commandCount }, (_, i) => thing(memory.view.getBigUint64(commands + i * 8, true)).made));
            return 0;
        },
        gpu_copy_out() { throw new Error("a page cannot read a picture back while a frame runs"); },
        gpu_read_rows: nothing,

        gpu_chain(_, _queue, system, display, window, width, height, wait, to) {
            context.configure({ device, format: screenFormat, alphaMode: "opaque" });
            screenTexture = keep({ screen: true, now: null });
            return give(to, {});
        },
        gpu_free_chain(chain) {
            drop(screenTexture);
            drop(chain);
        },
        gpu_chain_size: () => 1,
        gpu_chain_texture: () => BigInt(screenTexture),
        gpu_texture_format: () => Number(Object.keys(FORMATS).find((number) => FORMATS[number] === screenFormat)),
        gpu_next(chain, ready, to) {
            things[screenTexture].now = null;
            memory.put(to, "u32", 0);
            return 0;
        },
        gpu_present: nothing,
    };
}
