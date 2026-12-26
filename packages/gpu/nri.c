// NRI gives its functions as tables of pointers; Blood calls C by name.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "NRI.h"

#include "Extensions/NRIDeviceCreation.h"
#include "Extensions/NRIHelper.h"
#include "Extensions/NRIRayTracing.h"
#include "Extensions/NRIStreamer.h"
#include "Extensions/NRISwapChain.h"
#include "Extensions/NRIUpscaler.h"

enum { X11, WAYLAND, WINDOWS, MACOS, ANDROID_NATIVE = 5 };

static NriCoreInterface core;
static NriRayTracingInterface rt;
static uint32_t queries;
static NriStreamerInterface streams;
static NriSwapChainInterface chains;
static NriUpscalerInterface growers;
static int trying;
static uint32_t complaints;

static void on_message(NriMessage kind, const char* file, uint32_t line, const char* message, void* arg) {
    (void)file, (void)line, (void)arg;
    if (kind == NriMessage_INFO || trying) return;
    if (kind == NriMessage_ERROR) complaints++;
    fprintf(stderr, "gpu: %s\n", message);
}

static void go_on(void* arg) { (void)arg; }

uint32_t gpu_complaints(void) { return complaints; }

int32_t gpu_open(uint32_t check, char* name, uint64_t name_room, NriDevice** device, NriQueue** queue) {
    uint32_t count = 8;
    NriAdapterDesc adapters[8];
    NriResult result = nriEnumerateAdapters(adapters, &count, NriGraphicsAPI_VK);
    if (result != NriResult_SUCCESS) return result;
    if (count == 0) return NriResult_UNSUPPORTED;
    uint32_t best = 0;
    for (uint32_t i = 1; i < count; i++)
        if (adapters[i].architecture > adapters[best].architecture) best = i;
    snprintf(name, name_room, "%s", adapters[best].name);
    NriDeviceCreationDesc desc;
    memset(&desc, 0, sizeof(desc));
    desc.graphicsAPI = NriGraphicsAPI_VK;
    desc.adapterDesc = &adapters[best];
    desc.enableNRIValidation = check != 0;
    desc.enableGraphicsAPIValidation = check != 0;
    const char* portable = getenv("BLOODBIT_SOFTWARE_RAYS");
    desc.disableVKRayTracing = portable && strcmp(portable, "1") == 0;
    desc.callbackInterface.MessageCallback = on_message;
    desc.callbackInterface.AbortExecution = go_on;
    result = nriCreateDevice(&desc, device);
    if (result == NriResult_UNSUPPORTED && !desc.disableVKRayTracing) {
        desc.disableVKRayTracing = true;
        result = nriCreateDevice(&desc, device);
    }
    if (result != NriResult_SUCCESS) return result;
    result = nriGetInterface(*device, NRI_INTERFACE(NriCoreInterface), &core);
    if (result == NriResult_SUCCESS) result = nriGetInterface(*device, NRI_INTERFACE(NriStreamerInterface), &streams);
    if (result == NriResult_SUCCESS) result = nriGetInterface(*device, NRI_INTERFACE(NriSwapChainInterface), &chains);
    if (result == NriResult_SUCCESS) result = nriGetInterface(*device, NRI_INTERFACE(NriUpscalerInterface), &growers);
    if (result == NriResult_SUCCESS) result = core.GetQueue(*device, NriQueueType_GRAPHICS, 0, queue);
    queries = result == NriResult_SUCCESS && !desc.disableVKRayTracing &&
        core.GetDeviceDesc(*device)->tiers.rayTracing >= 2 &&
        nriGetInterface(*device, NRI_INTERFACE(NriRayTracingInterface), &rt) == NriResult_SUCCESS;
    return result;
}

void gpu_close(NriDevice* device) { nriDestroyDevice(device); }

int32_t gpu_buffer(NriDevice* device, uint32_t place, const NriBufferDesc* desc, NriBuffer** buffer) {
    return core.CreatePlacedBuffer(device, NULL, place, desc, buffer);
}
int32_t gpu_texture(NriDevice* device, const NriTextureDesc* desc, NriTexture** texture) {
    return core.CreatePlacedTexture(device, NULL, 0, desc, texture);
}
int32_t gpu_buffer_view(const NriBufferViewDesc* desc, NriDescriptor** view) { return core.CreateBufferView(desc, view); }
int32_t gpu_texture_view(const NriTextureViewDesc* desc, NriDescriptor** view) { return core.CreateTextureView(desc, view); }
int32_t gpu_sampler(NriDevice* device, const NriSamplerDesc* desc, NriDescriptor** sampler) { return core.CreateSampler(device, desc, sampler); }
int32_t gpu_layout(NriDevice* device, const NriPipelineLayoutDesc* desc, NriPipelineLayout** layout) { return core.CreatePipelineLayout(device, desc, layout); }
int32_t gpu_graphics(NriDevice* device, const NriGraphicsPipelineDesc* desc, NriPipeline** pipeline) { return core.CreateGraphicsPipeline(device, desc, pipeline); }
int32_t gpu_compute(NriDevice* device, const NriComputePipelineDesc* desc, NriPipeline** pipeline) { return core.CreateComputePipeline(device, desc, pipeline); }
int32_t gpu_pool(NriDevice* device, const NriDescriptorPoolDesc* desc, NriDescriptorPool** pool) { return core.CreateDescriptorPool(device, desc, pool); }
int32_t gpu_set(NriDescriptorPool* pool, const NriPipelineLayout* layout, NriDescriptorSet** set) { return core.AllocateDescriptorSets(pool, layout, 0, set, 1, 0); }
void gpu_fill_set(const NriUpdateDescriptorRangeDesc* ranges, uint32_t count) { core.UpdateDescriptorRanges(ranges, count); }
int32_t gpu_allocator(NriQueue* queue, NriCommandAllocator** allocator) { return core.CreateCommandAllocator(queue, allocator); }
int32_t gpu_commands(NriCommandAllocator* allocator, NriCommandBuffer** commands) { return core.CreateCommandBuffer(allocator, commands); }
int32_t gpu_fence(NriDevice* device, uint64_t first, NriFence** fence) {
    NriFenceDesc desc = {first, false};
    return core.CreateFence(device, &desc, fence);
}

int32_t gpu_clock(NriDevice* device, uint32_t marks, NriQueryPool** clock) {
    NriQueryPoolDesc desc = {NriQueryType_TIMESTAMP, marks};
    return core.CreateQueryPool(device, &desc, clock);
}
void gpu_clear_marks(NriCommandBuffer* commands, NriQueryPool* clock, uint32_t marks) { core.CmdResetQueries(commands, clock, 0, marks); }
void gpu_mark(NriCommandBuffer* commands, NriQueryPool* clock, uint32_t at) { core.CmdEndQuery(commands, clock, at); }
void gpu_copy_marks(NriCommandBuffer* commands, NriQueryPool* clock, uint32_t marks, NriBuffer* to) { core.CmdCopyQueries(commands, clock, 0, marks, to, 0); }
double gpu_read_marks(NriDevice* device, NriBuffer* buffer, uint64_t* to, uint32_t marks) {
    memcpy(to, core.MapBuffer(buffer, 0, 0), marks * sizeof(uint64_t));
    core.UnmapBuffer(buffer);
    return 1000.0 / (double)core.GetDeviceDesc(device)->other.timestampFrequencyHz;
}

void gpu_free_pipeline(NriPipeline* pipeline) { core.DestroyPipeline(pipeline); }
void gpu_free_buffer(NriBuffer* buffer) { core.DestroyBuffer(buffer); }
void gpu_free_texture(NriTexture* texture) { core.DestroyTexture(texture); }
void gpu_free_view(NriDescriptor* view) { core.DestroyDescriptor(view); }
void gpu_free_fence(NriFence* fence) { core.DestroyFence(fence); }

void gpu_restart(NriCommandAllocator* allocator) { core.ResetCommandAllocator(allocator); }
int32_t gpu_begin(NriCommandBuffer* commands) { return core.BeginCommandBuffer(commands, NULL); }
int32_t gpu_finish(NriCommandBuffer* commands) { return core.EndCommandBuffer(commands); }
void gpu_barrier(NriCommandBuffer* commands, const NriBarrierDesc* barrier) { core.CmdBarrier(commands, barrier); }
void gpu_begin_pass(NriCommandBuffer* commands, const NriRenderingDesc* desc) { core.CmdBeginRendering(commands, desc); }
void gpu_end_pass(NriCommandBuffer* commands) { core.CmdEndRendering(commands); }
void gpu_set_layout(NriCommandBuffer* commands, const NriPipelineLayout* layout) { core.CmdSetPipelineLayout(commands, NriBindPoint_GRAPHICS, layout); }
void gpu_set_group(NriCommandBuffer* commands, uint32_t index, const NriDescriptorSet* set) {
    NriSetDescriptorSetDesc desc = {index, set, NriBindPoint_GRAPHICS};
    core.CmdSetDescriptorSet(commands, &desc);
}
void gpu_set_pipeline(NriCommandBuffer* commands, const NriPipeline* pipeline) { core.CmdSetPipeline(commands, pipeline); }
void gpu_set_vertices(NriCommandBuffer* commands, uint32_t slot, const NriBuffer* buffer, uint64_t offset, uint32_t stride) {
    NriVertexBufferDesc desc = {buffer, offset, stride};
    core.CmdSetVertexBuffers(commands, slot, &desc, 1);
}
void gpu_set_indices(NriCommandBuffer* commands, const NriBuffer* buffer, uint64_t offset) { core.CmdSetIndexBuffer(commands, buffer, offset, NriIndexType_UINT32); }
void gpu_set_view(NriCommandBuffer* commands, float x, float y, float width, float height) {
    NriViewport desc = {x, y, width, height, 0, 1, false};
    core.CmdSetViewports(commands, &desc, 1);
}
void gpu_set_clip(NriCommandBuffer* commands, uint32_t x, uint32_t y, uint32_t width, uint32_t height) {
    NriRect desc = {(int16_t)x, (int16_t)y, (uint16_t)width, (uint16_t)height};
    core.CmdSetScissors(commands, &desc, 1);
}
void gpu_draw(NriCommandBuffer* commands, uint32_t vertices, uint32_t instances, uint32_t first, uint32_t first_instance) {
    NriDrawDesc desc = {vertices, instances, first, first_instance};
    core.CmdDraw(commands, &desc);
}
void gpu_draw_indexed(NriCommandBuffer* commands, uint32_t indices, uint32_t instances, uint32_t first, int32_t base, uint32_t first_instance) {
    NriDrawIndexedDesc desc = {indices, instances, first, base, first_instance};
    core.CmdDrawIndexed(commands, &desc);
}
void gpu_draw_indirect(NriCommandBuffer* commands, const NriBuffer* buffer, uint64_t offset) {
    core.CmdDrawIndexedIndirect(commands, buffer, offset, 1, sizeof(NriDrawIndexedDesc), NULL, 0);
}
void gpu_dispatch(NriCommandBuffer* commands, const NriPipelineLayout* layout, const NriDescriptorSet* set, const NriPipeline* pipeline, uint32_t across, uint32_t down) {
    NriSetDescriptorSetDesc group = {0, set, NriBindPoint_COMPUTE};
    NriDispatchDesc size = {across, down, 1};
    core.CmdSetPipelineLayout(commands, NriBindPoint_COMPUTE, layout);
    core.CmdSetDescriptorSet(commands, &group);
    core.CmdSetPipeline(commands, pipeline);
    core.CmdDispatch(commands, &size);
}
void gpu_copy_buffer(NriCommandBuffer* commands, NriBuffer* to, const NriBuffer* from, uint64_t size) { core.CmdCopyBuffer(commands, to, 0, from, 0, size); }
void gpu_copy_out(NriCommandBuffer* commands, NriBuffer* to, uint32_t row_bytes, uint32_t bytes, const NriTexture* from) {
    NriTextureDataLayoutDesc layout = {0, row_bytes, bytes};
    NriTextureRegionDesc region;
    memset(&region, 0, sizeof(region));
    core.CmdReadbackTextureToBuffer(commands, to, &layout, from, &region);
}

int32_t gpu_submit(NriQueue* queue, const NriQueueSubmitDesc* desc) { return core.QueueSubmit(queue, desc); }
/* One wait of NRI ends after 5 seconds, also while the card still draws, and does not tell so. */
int32_t gpu_wait(NriFence* fence, uint64_t value) {
    for (int turn = 0; turn < 24; turn++) {
        if (core.GetFenceValue(fence) >= value) return NriResult_SUCCESS;
        core.Wait(fence, value);
    }
    return core.GetFenceValue(fence) >= value ? NriResult_SUCCESS : NriResult_FAILURE;
}
int32_t gpu_wait_all(NriDevice* device) { return core.DeviceWaitIdle(device); }
void gpu_read_rows(NriBuffer* buffer, uint8_t* to, uint32_t wide, uint32_t row, uint32_t rows) {
    const uint8_t* from = core.MapBuffer(buffer, 0, 0);
    for (uint32_t y = 0; y < rows; y++) memcpy(to + (size_t)y * wide, from + (size_t)y * row, wide);
    core.UnmapBuffer(buffer);
}

int32_t gpu_streamer(NriDevice* device, uint32_t frames, NriStreamer** streamer) {
    NriStreamerDesc desc;
    memset(&desc, 0, sizeof(desc));
    desc.dynamicBufferMemoryLocation = NriMemoryLocation_HOST_UPLOAD;
    desc.dynamicBufferDesc.size = 32 << 20;
    desc.dynamicBufferDesc.usage = NriBufferUsageBits_VERTEX | NriBufferUsageBits_INDEX;
    desc.queuedFrameNum = frames;
    return streams.CreateStreamer(device, &desc, streamer);
}
uint64_t gpu_batch(NriStreamer* streamer) { return streams.BeginStreamerCopyBatch(streamer); }
void gpu_write(NriStreamer* streamer, uint64_t batch, NriBuffer* to, uint64_t offset, const void* data, uint64_t size) {
    NriDataSize chunk = {data, size};
    NriStreamBufferDataDesc desc = {&chunk, 1, 16, batch, to, offset};
    streams.StreamBufferData(streamer, &desc);
}
void gpu_write_texture(NriStreamer* streamer, uint64_t batch, NriTexture* to, const NriTextureRegionDesc* region, const void* data) {
    NriStreamTextureDataDesc desc = {data, 0, 0, batch, to, *region};
    streams.StreamTextureData(streamer, &desc);
}
void gpu_copy_batch(NriCommandBuffer* commands, NriStreamer* streamer, uint64_t batch) { streams.CmdCopyStreamedData(commands, streamer, batch); }
void gpu_end_frame(NriStreamer* streamer) { streams.EndStreamerFrame(streamer); }

int32_t gpu_chain(NriDevice* device, const NriQueue* queue, uint32_t system, void* display, uint64_t window, uint32_t width, uint32_t height, uint32_t wait, NriSwapChain** chain) {
    NriSwapChainDesc desc;
    memset(&desc, 0, sizeof(desc));
    switch (system) {
        case WAYLAND:
            desc.window.wayland.display = display;
            desc.window.wayland.surface = (void*)window;
            break;
        case WINDOWS: desc.window.windows.hwnd = (void*)window; break;
        case ANDROID_NATIVE: desc.window.android.nativeWindow = (void*)window; break;
        case MACOS: desc.window.metal.caMetalLayer = (void*)window; break;
        default:
            desc.window.x11.dpy = display;
            desc.window.x11.window = window;
    }
    desc.queue = queue;
    desc.width = (uint16_t)width;
    desc.height = (uint16_t)height;
    desc.textureNum = 3;
    desc.format = NriSwapChainFormat_BT709_G22_8BIT;
    desc.flags = wait ? NriSwapChainBits_VSYNC : NriSwapChainBits_ALLOW_TEARING;
    desc.queuedFrameNum = 2;
    return chains.CreateSwapChain(device, &desc, chain);
}
void gpu_free_chain(NriSwapChain* chain) { chains.DestroySwapChain(chain); }
uint32_t gpu_chain_size(const NriSwapChain* chain) {
    uint32_t count = 0;
    chains.GetSwapChainTextures(chain, &count);
    return count;
}
NriTexture* gpu_chain_texture(const NriSwapChain* chain, uint32_t index) {
    uint32_t count = 0;
    return chains.GetSwapChainTextures(chain, &count)[index];
}
uint32_t gpu_texture_format(const NriTexture* texture) { return core.GetTextureDesc(texture)->format; }
int32_t gpu_next(NriSwapChain* chain, NriFence* ready, uint32_t* index) { return chains.AcquireNextTexture(chain, ready, index); }
int32_t gpu_present(NriSwapChain* chain, NriFence* painted) { return chains.QueuePresent(chain, painted, 0); }

int32_t gpu_grower(NriDevice* device, uint32_t width, uint32_t height, uint32_t large_width, uint32_t large_height, NriUpscaler** grower) {
    static const float factors[] = {1.0f, 1.3f, 1.5f, 1.7f, 2.0f, 3.0f};
    float across = (float)large_width / (float)width, down = (float)large_height / (float)height;
    float factor = across < down ? across : down;
    NriUpscalerDesc desc;
    memset(&desc, 0, sizeof(desc));
    desc.type = NriUpscalerType_DLSR;
    for (uint32_t i = 0; i < 6; i++)
        if (factor > factors[i] - 0.01f) desc.mode = (NriUpscalerMode)i;
    desc.upscaleResolution.w = (NriDim_t)large_width;
    desc.upscaleResolution.h = (NriDim_t)large_height;
    desc.flags = NriUpscalerBits_HDR | NriUpscalerBits_DEPTH_INVERTED;
    if (!growers.IsUpscalerSupported(device, desc.type)) return NriResult_UNSUPPORTED;
    return growers.CreateUpscaler(device, &desc, grower);
}
/* The most samples for each pixel that the card can paint, for the light and the depth. */
uint32_t gpu_most_samples(NriDevice* device) {
    NriFormatSupportBits both = core.GetFormatSupport(device, NriFormat_RGBA16_SFLOAT) & core.GetFormatSupport(device, NriFormat_D32_SFLOAT);
    return both & NriFormatSupportBits_MULTISAMPLE_8X ? 8 : both & NriFormatSupportBits_MULTISAMPLE_4X ? 4 : both & NriFormatSupportBits_MULTISAMPLE_2X ? 2 : 1;
}
/* `BLOODBIT_PACKS=astc` or `plain` plays a card of a phone that does not know BC3, or no packed pictures. */
uint32_t gpu_reads(NriDevice* device, uint32_t format) {
    const char* packs = getenv("BLOODBIT_PACKS");
    if (packs && (strcmp(packs, "plain") == 0 || (strcmp(packs, "astc") == 0 && format == NriFormat_BC3_RGBA_UNORM))) return 0;
    return (core.GetFormatSupport(device, (NriFormat)format) & NriFormatSupportBits_TEXTURE) != 0;
}
/* Whether the closed library is there and works with this card and its driver: only a trial tells. */
uint32_t gpu_learns(NriDevice* device) {
    NriUpscaler* trial = NULL;
    trying = 1;
    int32_t result = gpu_grower(device, 160, 90, 320, 180, &trial);
    trying = 0;
    if (trial) growers.DestroyUpscaler(trial);
    return result == NriResult_SUCCESS;
}
void gpu_free_grower(NriUpscaler* grower) { growers.DestroyUpscaler(grower); }
void gpu_grow(NriCommandBuffer* commands, NriUpscaler* grower, const NriDispatchUpscaleDesc* desc) { growers.CmdDispatchUpscale(commands, grower, desc); }

uint32_t gpu_ray_queries(void) { return queries; }

static void ray_barrier(NriCommandBuffer* commands, NriAccessStage before, NriAccessStage after) {
    NriGlobalBarrierDesc change = {before, after};
    NriBarrierDesc barrier = {0};
    barrier.globals = &change;
    barrier.globalNum = 1;
    core.CmdBarrier(commands, &barrier);
}

static const NriAccessStage BUILDS = {NriAccessBits_ACCELERATION_STRUCTURE | NriAccessBits_SCRATCH_BUFFER, NriStageBits_ACCELERATION_STRUCTURE};
static const NriAccessStage TRACES = {NriAccessBits_ACCELERATION_STRUCTURE_READ, NriStageBits_FRAGMENT_SHADER};

static uint64_t tree_size(const NriAccelerationStructure* tree) { return core.GetBufferDesc(rt.GetAccelerationStructureBuffer(tree))->size; }

static NriBottomLevelGeometryDesc triangles(NriBuffer* buffer, uint64_t offset, uint32_t count) {
    NriBottomLevelGeometryDesc geometry = {0};
    geometry.flags = NriBottomLevelGeometryBits_OPAQUE_GEOMETRY;
    geometry.type = NriBottomLevelGeometryType_TRIANGLES;
    geometry.triangles.vertexBuffer = buffer;
    geometry.triangles.vertexOffset = offset;
    geometry.triangles.vertexNum = 3 * count;
    geometry.triangles.vertexStride = 16;
    geometry.triangles.vertexFormat = NriFormat_RGB32_SFLOAT;
    return geometry;
}

// The triangles of one mesh, in its own space. When they move, the tree is built often.
int32_t gpu_tree(NriDevice* device, NriBuffer* buffer, uint64_t offset, uint32_t count, uint32_t moves, NriAccelerationStructure** tree, uint64_t* handle, uint64_t* bytes, uint64_t* scratch) {
    if (!queries) return NriResult_UNSUPPORTED;
    NriBottomLevelGeometryDesc geometry = triangles(buffer, offset, count);
    NriAccelerationStructureDesc desc = {0};
    desc.type = NriAccelerationStructureType_BOTTOM_LEVEL;
    desc.flags = moves ? NriAccelerationStructureBits_PREFER_FAST_BUILD : NriAccelerationStructureBits_PREFER_FAST_TRACE;
    desc.geometryOrInstanceNum = 1;
    desc.geometries = &geometry;
    NriResult result = rt.CreatePlacedAccelerationStructure(device, NULL, 0, &desc, tree);
    if (result != NriResult_SUCCESS) return result;
    *handle = rt.GetAccelerationStructureHandle(*tree);
    *bytes = tree_size(*tree);
    *scratch = rt.GetAccelerationStructureBuildScratchBufferSize(*tree);
    return NriResult_SUCCESS;
}

void gpu_build_tree(NriCommandBuffer* commands, NriAccelerationStructure* tree, NriBuffer* buffer, uint64_t offset, uint32_t count, NriBuffer* scratch) {
    NriBottomLevelGeometryDesc geometry = triangles(buffer, offset, count);
    NriBuildBottomLevelAccelerationStructureDesc desc = {0};
    desc.dst = tree;
    desc.geometries = &geometry;
    desc.geometryNum = 1;
    desc.scratchBuffer = scratch;
    rt.CmdBuildBottomLevelAccelerationStructures(commands, &desc, 1);
}

void gpu_free_tree(NriAccelerationStructure* tree) { rt.DestroyAccelerationStructure(tree); }

// All copies of all meshes.
typedef struct {
    NriAccelerationStructure* tree;
    NriBuffer* scratch;
    NriDescriptor* descriptor;
} RayWorld;

void gpu_free_world(RayWorld* world) {
    if (world->descriptor) core.DestroyDescriptor(world->descriptor);
    if (world->tree) rt.DestroyAccelerationStructure(world->tree);
    if (world->scratch) core.DestroyBuffer(world->scratch);
    free(world);
}

int32_t gpu_world(NriDevice* device, uint32_t capacity, RayWorld** out, NriDescriptor** view, uint64_t* bytes) {
    if (!queries) return NriResult_UNSUPPORTED;
    RayWorld* world = calloc(1, sizeof(*world));
    if (!world) return NriResult_OUT_OF_MEMORY;
    NriAccelerationStructureDesc desc = {0};
    desc.type = NriAccelerationStructureType_TOP_LEVEL;
    desc.flags = NriAccelerationStructureBits_PREFER_FAST_TRACE;
    desc.geometryOrInstanceNum = capacity;
    NriResult result = rt.CreatePlacedAccelerationStructure(device, NULL, 0, &desc, &world->tree);
    if (result == NriResult_SUCCESS) {
        NriBufferDesc data = {0};
        data.size = rt.GetAccelerationStructureBuildScratchBufferSize(world->tree);
        data.usage = NriBufferUsageBits_SCRATCH;
        result = core.CreatePlacedBuffer(device, NULL, NriMemoryLocation_DEVICE, &data, &world->scratch);
    }
    if (result == NriResult_SUCCESS) result = rt.CreateAccelerationStructureDescriptor(world->tree, &world->descriptor);
    if (result != NriResult_SUCCESS) {
        gpu_free_world(world);
        return result;
    }
    *bytes = tree_size(world->tree) + core.GetBufferDesc(world->scratch)->size;
    *view = world->descriptor;
    *out = world;
    return NriResult_SUCCESS;
}

void gpu_build_world(NriCommandBuffer* commands, RayWorld* world, NriBuffer* copies, uint32_t count) {
    ray_barrier(commands, TRACES, BUILDS);
    ray_barrier(commands, BUILDS, BUILDS);
    NriBuildTopLevelAccelerationStructureDesc desc = {0};
    desc.dst = world->tree;
    desc.instanceNum = count;
    desc.instanceBuffer = copies;
    desc.scratchBuffer = world->scratch;
    rt.CmdBuildTopLevelAccelerationStructures(commands, &desc, 1);
    ray_barrier(commands, BUILDS, TRACES);
}
