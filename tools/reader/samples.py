"""Makes the small files of tools/reader/samples, which tools/broken.sh damages: blender --background --factory-startup --python tools/reader/samples.py -- tools/reader/samples"""
import os, random, shutil, struct, sys, tempfile, zipfile

import aud
import bpy

# FBX keeps the whole path of a picture, so the files are made in a folder that tells nothing.
to = tempfile.mkdtemp()
place = lambda name: os.path.join(to, name)

bpy.ops.wm.read_factory_settings(use_empty=True)
picture = bpy.data.images.new("leaf", 16, 16, alpha=True)
picture.pixels = [value for y in range(16) for x in range(16) for value in (x / 15, y / 15, (x ^ y) / 15, 1 if x + y > 6 else 0)]
settings = bpy.context.scene.render.image_settings
for ending, kind, depth in (("png", "PNG", "8"), ("jpg", "JPEG", "8"), ("webp", "WEBP", "8"), ("tga", "TARGA", "8"), ("bmp", "BMP", "8"), ("hdr", "HDR", "32"), ("exr", "OPEN_EXR", "16")):
    settings.file_format = kind
    settings.color_mode = "RGBA" if kind in ("PNG", "WEBP", "TARGA") else "RGB"
    settings.color_depth = depth
    picture.save_render(place("picture." + ending))
picture.filepath_raw = place("picture.png")
picture.source = "FILE"

bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.3, depth=2, location=(0, 0, 1))
body = bpy.context.object
material = bpy.data.materials.new("bark")
material.use_nodes = True
shown = material.node_tree.nodes.new("ShaderNodeTexImage")
shown.image = picture
material.node_tree.links.new(shown.outputs["Color"], material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
body.data.materials.append(material)
body.shape_key_add(name="Basis")
for point in body.shape_key_add(name="thick").data:
    point.co.x *= 1.5
bpy.ops.object.armature_add(location=(0, 0, 0))
bones = bpy.context.object
bpy.ops.object.mode_set(mode="EDIT")
low = bones.data.edit_bones[0]
high = bones.data.edit_bones.new("high")
high.head, high.tail, high.parent = low.tail, (0, 0, 2), low
bpy.ops.object.mode_set(mode="OBJECT")
body.select_set(True)
bones.select_set(True)
bpy.context.view_layer.objects.active = bones
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
bend = bones.pose.bones["high"]
bend.rotation_mode = "XYZ"
for frame, angle in ((1, 0), (12, 1), (24, 0)):
    bend.rotation_euler.x = angle
    bend.keyframe_insert("rotation_euler", frame=frame)

bpy.ops.export_scene.gltf(filepath=place("model.glb"), export_format="GLB")
bpy.ops.export_scene.gltf(filepath=place("text.gltf"), export_format="GLTF_SEPARATE", export_animations=False, export_morph=False, export_skins=False)
bpy.ops.export_scene.fbx(filepath=place("model.fbx"), path_mode="COPY", embed_textures=True)
bpy.ops.wm.obj_export(filepath=place("model.obj"))
bpy.ops.wm.stl_export(filepath=place("model.stl"))
bpy.ops.wm.stl_export(filepath=place("text.stl"), ascii_format=True)
bpy.ops.wm.ply_export(filepath=place("model.ply"))
bpy.ops.wm.ply_export(filepath=place("text.ply"), ascii_format=True)

tone = aud.Sound.sine(440, 22050).limit(0, 0.2)
for ending, box, codec, form in (("wav", aud.CONTAINER_WAV, aud.CODEC_PCM, aud.FORMAT_S16), ("flac", aud.CONTAINER_FLAC, aud.CODEC_FLAC, aud.FORMAT_S16), ("mp3", aud.CONTAINER_MP3, aud.CODEC_MP3, aud.FORMAT_S16)):
    tone.write(place("sound." + ending), 22050, aud.CHANNELS_MONO, form, box, codec, 64000)

chance = random.Random(1)
blocks = lambda size: bytes(chance.randrange(256) for _ in range(size))


def dds(name, code, data, extra=b""):
    form = struct.pack("<II4s5I", 32, 4, code, 0, 0, 0, 0, 0)
    with open(place(name), "wb") as file:
        file.write(b"DDS " + struct.pack("<7I44x", 124, 0x1007, 16, 16, 0, 0, 0) + form + struct.pack("<5I", 0x1000, 0, 0, 0, 0) + extra + data)


dds("bc1.dds", b"DXT1", blocks(128))
dds("bc6.dds", b"DX10", blocks(256), struct.pack("<5I", 95, 3, 0, 1, 0))
dds("bc7.dds", b"DX10", b"".join(b"\x40" + blocks(15) for _ in range(16)), struct.pack("<5I", 98, 3, 0, 1, 0))


def ktx2(name, form, data):
    with open(place(name), "wb") as file:
        file.write(b"\xabKTX 20\xbb\r\n\x1a\n" + struct.pack("<9I", form, 1, 16, 16, 0, 0, 1, 1, 0) + struct.pack("<4I2Q", 0, 0, 0, 0, 0, 0) + struct.pack("<3Q", 104, len(data), len(data)) + data)


ktx2("bc7.ktx2", 145, b"".join(b"\x40" + blocks(15) for _ in range(16)))
ktx2("plain.ktx2", 37, blocks(1024))

with zipfile.ZipFile(place("files.zip"), "w", zipfile.ZIP_DEFLATED) as archive:
    for name in ("model.obj", "model.mtl", "picture.png"):
        archive.write(place(name), "pack/" + name)

wanted = sys.argv[sys.argv.index("--") + 1]
os.makedirs(wanted, exist_ok=True)
for name in os.listdir(to):
    if os.path.isfile(place(name)):
        shutil.copyfile(place(name), os.path.join(wanted, name))
shutil.rmtree(to)
