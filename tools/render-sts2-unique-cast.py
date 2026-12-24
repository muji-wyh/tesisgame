"""
Render 8 brand-new unique gothic dark-fantasy enemy silhouettes (ZERO palette-swap reuse!)
plus 4 tall sculpted StS2-proportioned hero silhouettes using Blender 5.3 Cycles + Freestyle ink lines.
Replaces chibi/reused enemy textures so EVERY single enemy & boss has its own unmistakable silhouette:
  - enemy_ember_hound.webp      (Crouched volcanic stone-devouring magma salamander/drake!)
  - enemy_obsidian_acolyte.webp (Heavy furnace scarab-beetle juggernaut with iron shell carapace!)
  - enemy_iron_sentinel.webp    (Towering bronze executioner knight with massive curved greataxe!)
  - enemy_hex_cantor.webp       (Levitating robed rift-weaver with floating occult astrolabe & laser eye!)
  - enemy_ziggurat_colossus.webp(Colossal moss-jade temple monolith with glowing crystal shoulders!)
  - boss_eclipse_priest.webp    (Regal horned solar-eclipse high priest with golden censer & sun staff!)
  - enemy_void_reaper.webp      (Gaunt floating dual-scythe abyssal wraith with tattered void wings!)
  - enemy_abyssal_warden.webp   (Spiked dark-iron inquisitor judge with chained war-flail & iron halo!)
"""
import math
import tempfile
from pathlib import Path

import bpy
import bmesh
import numpy as np
from PIL import Image, ImageFilter
from mathutils import Euler, Vector

ROOT = Path(r"q:\uwork\tesisgame")
OUT_ENEMIES = ROOT / "assets" / "sanctum" / "art" / "enemies"
OUT_PORTRAITS = ROOT / "assets" / "sanctum" / "art" / "portraits"
OUT_ENEMIES.mkdir(parents=True, exist_ok=True)
OUT_PORTRAITS.mkdir(parents=True, exist_ok=True)

TAU = math.pi * 2.0


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_cycles(w=640, h=640, samples=28, line_thick=2.5, exposure=0.42):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.035
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 5
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = exposure

    scene.render.use_freestyle = True
    vl = scene.view_layers[0]
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(126.0)
    for ls in list(fs.linesets):
        fs.linesets.remove(ls)
    ls = fs.linesets.new("GothicInk")
    ls.select_silhouette = True
    ls.select_border = True
    ls.select_crease = True
    ls.linestyle.color = (0.04, 0.032, 0.025)
    ls.linestyle.thickness = line_thick
    ls.linestyle.alpha = 0.92


def mat_paint(name, rgb, rough=0.62, metal=0.10, emit=None, emit_str=0.0, bump=0.20, scale=10.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tc = nt.nodes.new("ShaderNodeTexCoord")
    ns = nt.nodes.new("ShaderNodeTexNoise")
    ns.inputs["Scale"].default_value = scale
    ns.inputs["Detail"].default_value = 6.0
    nt.links.new(tc.outputs["Object"], ns.inputs["Vector"])

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = tuple(max(0.0, c * 0.58) for c in rgb) + (1.0,)
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = tuple(min(1.0, c * 1.28 + 0.03) for c in rgb) + (1.0,)
    nt.links.new(ns.outputs["Fac"], ramp.inputs["Fac"])

    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 6
    ao.inputs["Distance"].default_value = 0.55
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = "MULTIPLY"
    mx.inputs["Factor"].default_value = 0.52
    nt.links.new(ramp.outputs["Color"], mx.inputs[6])
    nt.links.new(ao.outputs["AO"], mx.inputs[7])
    nt.links.new(mx.outputs[2], bsdf.inputs["Base Color"])

    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit and emit_str > 0:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_str
    if bump > 0.01:
        bp = nt.nodes.new("ShaderNodeBump")
        bp.inputs["Strength"].default_value = bump
        bp.inputs["Distance"].default_value = 0.035
        nt.links.new(ns.outputs["Fac"], bp.inputs["Height"])
        nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def add_light_rig(facing_right=False, rim_rgb=(1.0, 0.55, 0.25)):
    world = bpy.data.worlds.new("W")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.24, 0.21, 0.18, 1.0)
    bg.inputs["Strength"].default_value = 0.85

    kx = -2.6 if facing_right else 2.6
    rx = 2.8 if facing_right else -2.8
    for nm, loc, col, en, sz in [
        ("Key", (kx, -2.8, 3.8), (1.0, 0.92, 0.80), 255.0, 2.5),
        ("Rim", (rx, 2.2, 2.8), rim_rgb, 230.0, 2.3),
        ("Fill", (0.0, -2.8, 0.4), (0.78, 0.70, 0.62), 68.0, 3.2),
    ]:
        ld = bpy.data.lights.new(nm, type="AREA")
        ld.shape = "DISK"
        ld.size = sz
        ld.color = col
        ld.energy = en
        lo = bpy.data.objects.new(nm, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector((0, 0, 1.0)) - lo.location).to_track_quat("-Z", "Y").to_euler()


def set_cam(loc, target, ortho_scale=2.5):
    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = ortho_scale
    co = bpy.data.objects.new("Cam", cd)
    bpy.context.collection.objects.link(co)
    co.location = Vector(loc)
    co.rotation_euler = (Vector(target) - co.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = co


def add_part(kind, loc, scale=(1, 1, 1), rot_deg=(0, 0, 0), mat=None, parent=None, bevel=0.0):
    if kind == "cube":
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    elif kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.5, location=loc)
    elif kind == "ico":
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.5, location=loc)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=0.5, radius2=0.04, depth=1.0, location=loc)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.5, depth=1.0, location=loc)
    elif kind == "torus":
        bpy.ops.mesh.primitive_torus_add(major_radius=0.5, minor_radius=0.08, location=loc)
    o = bpy.context.active_object
    o.scale = Vector(scale)
    o.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
    if bevel > 0.0:
        bpy.ops.object.modifier_add(type="BEVEL")
        o.modifiers["Bevel"].width = bevel
        o.modifiers["Bevel"].segments = 2
    if mat:
        o.data.materials.clear()
        o.data.materials.append(mat)
    if parent:
        o.parent = parent
    return o


def finish_and_save(out_path: Path, name_tag: str):
    tmp = Path(tempfile.gettempdir()) / f"sts2_u_{name_tag}.png"
    bpy.context.scene.render.filepath = str(tmp)
    bpy.ops.render.render(write_still=True)
    im = Image.open(tmp).convert("RGBA")
    tmp.unlink(missing_ok=True)
    # Normalize framing (bottom-grounded with clean 9% margins!)
    arr = np.array(im)
    ys, xs = np.where(arr[:, :, 3] > 20)
    if len(xs) > 0:
        im = im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
    cw, ch = im.size
    inner = int(384 * 0.82)
    sc = min(inner / max(1, cw), inner / max(1, ch))
    nw, nh = max(1, int(round(cw * sc))), max(1, int(round(ch * sc)))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (384, 384), (0, 0, 0, 0))
    canvas.alpha_composite(im, ((384 - nw) // 2, max(0, 384 - 30 - nh)))

    # Painterly grain + crisp dark sepia ink silhouette outline!
    carr = np.array(canvas, dtype=np.float32)
    rng = np.random.default_rng(abs(hash(name_tag)) % (2**31))
    grain = rng.normal(0.0, 7.5, (384, 384)).astype(np.float32)
    am = carr[:, :, 3] / 255.0
    for c in range(3):
        carr[:, :, c] = np.clip(carr[:, :, c] + grain * am, 0, 255)
    out = Image.fromarray(carr.astype(np.uint8), "RGBA")
    a = out.split()[3]
    ink = Image.new("RGBA", (384, 384), (16, 12, 9, 255))
    ink.putalpha(a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.6)))
    out = Image.alpha_composite(ink, out)
    out.save(out_path, format="WEBP", quality=90, method=6)
    print(f"Rendered unique gothic sprite: {out_path.name} ({out_path.stat().st_size/1024:.1f} KB)")


def make_gothic_hero_frame(root, robe_rgb, armor_rgb, accent_rgb, glow_rgb, facing_right=True):
    """Build a tall, gaunt StS2-proportioned gothic warrior/mage body (NOT chibi/blocky!)."""
    m_robe = mat_paint("Robe", robe_rgb, rough=0.76, bump=0.22)
    m_arm = mat_paint("Arm", armor_rgb, rough=0.40, metal=0.74, bump=0.18)
    m_acc = mat_paint("Acc", accent_rgb, rough=0.32, metal=0.88, bump=0.16)
    m_glow = mat_paint("Glow", glow_rgb, rough=0.15, emit=glow_rgb, emit_str=5.5, bump=0.0)
    m_dark = mat_paint("Dark", (0.08, 0.06, 0.06), rough=0.85)

    # Tall tapered lower cloak / greaves (gives unmistakable 1:6.5 heroic dark-fantasy height!)
    add_part("cone", (0.0, 0.04, 0.56), (0.64, 0.48, 1.15), (0, 0, 0), m_robe, root)
    for sx in (-0.17, 0.17):
        add_part("cyl", (sx, -0.02, 0.34), (0.16, 0.18, 0.68), (6, 0, 0), m_arm, root)
    # Narrow waist + broad armored gothic torso + dramatic winged pauldrons
    add_part("cube", (0.0, 0.0, 1.12), (0.50, 0.30, 0.58), (6, 0, 0), m_arm, root, bevel=0.06)
    add_part("cube", (0.0, -0.14, 1.18), (0.36, 0.10, 0.34), (8, 0, 0), m_acc, root, bevel=0.04)
    for sx in (-1, 1):
        add_part("cone", (sx * 0.40, 0.0, 1.38), (0.34, 0.28, 0.36), (0, sx * 38, 0), m_arm, root)
        add_part("cone", (sx * 0.46, -0.02, 1.48), (0.14, 0.12, 0.26), (0, sx * 54, 0), m_acc, root)
    # Flowing tattered high-collar back cloak
    add_part("cone", (0.0, 0.24, 0.92), (0.78, 0.26, 1.48), (14, 0, 0), m_robe, root)
    # Gaunt shadowed gothic hood/helm + piercing luminous eyes
    add_part("ico", (0.0, -0.02, 1.66), (0.36, 0.38, 0.42), (0, 0, 0), m_dark, root)
    add_part("cone", (0.0, 0.04, 1.82), (0.48, 0.50, 0.48), (-18, 0, 0), m_robe, root)
    dir_x = 1.0 if facing_right else -1.0
    for ex in (-0.07, 0.07):
        add_part("sphere", (ex + dir_x * 0.04, -0.18, 1.66), (0.06, 0.04, 0.04), (0, 0, 0), m_glow, root)
    return m_robe, m_arm, m_acc, m_glow


def render_unique_enemies():
    # 1. Ember Hound / Stone-Devouring Magma Salamander (crouched quadruped beast!)
    clear_scene(); setup_cycles(); add_light_rig(False, (1.0, 0.45, 0.14))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-22)), "XYZ")
    m_rock = mat_paint("MagRock", (0.28, 0.20, 0.16), rough=0.76, bump=0.32)
    m_lava = mat_paint("Lava", (1.0, 0.40, 0.10), rough=0.22, emit=(1.0, 0.44, 0.10), emit_str=5.5)
    m_horn = mat_paint("Horn", (0.72, 0.58, 0.38), rough=0.45, metal=0.2)
    add_part("ico", (0.10, 0.0, 0.58), (1.18, 0.66, 0.64), (0, 12, 0), m_rock, root)
    add_part("ico", (0.12, -0.04, 0.56), (0.94, 0.58, 0.42), (0, 12, 0), m_lava, root)
    # Huge devouring jaws facing left (-X)!
    add_part("cube", (-0.62, -0.04, 0.78), (0.58, 0.44, 0.32), (0, -14, 0), m_rock, root, bevel=0.06)
    add_part("cube", (-0.66, -0.04, 0.46), (0.54, 0.40, 0.20), (0, 18, 0), m_rock, root, bevel=0.05)
    for tx in (-0.82, -0.68, -0.54):
        add_part("cone", (tx, -0.18, 0.64), (0.07, 0.07, 0.18), (180, 0, 0), m_horn, root)
    add_part("sphere", (-0.64, -0.22, 0.86), (0.11, 0.09, 0.09), (0, 0, 0), m_lava, root)
    # Dorsal magma spines + curled tail + 4 clawed legs
    for i, sx in enumerate([-0.24, 0.08, 0.40, 0.68]):
        add_part("cone", (sx, 0.02, 0.94 - i * 0.06), (0.20, 0.16, 0.38), (0, 18 + i * 10, 0), m_lava if i % 2 else m_horn, root)
    add_part("cone", (0.92, 0.08, 0.66), (0.34, 0.28, 0.88), (0, 62, 0), m_rock, root)
    for lx, ly in [(-0.34, -0.28), (-0.28, 0.28), (0.44, -0.28), (0.48, 0.28)]:
        add_part("cyl", (lx, ly, 0.24), (0.22, 0.22, 0.48), (0, -12 if lx < 0 else 14, 0), m_rock, root)
    set_cam((0.0, -3.6, 0.72), (-0.05, 0.0, 0.62), ortho_scale=2.35)
    finish_and_save(OUT_ENEMIES / "enemy_ember_hound.webp", "ember_hound")

    # 2. Furnace Iron-Shell Scarab Beetle (armored heavy carapace juggernaut!)
    clear_scene(); setup_cycles(); add_light_rig(False, (1.0, 0.68, 0.24))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-24)), "XYZ")
    m_iron = mat_paint("BeetleIron", (0.30, 0.27, 0.24), rough=0.38, metal=0.82, bump=0.26)
    m_brass = mat_paint("BeetleBrass", (0.76, 0.56, 0.24), rough=0.34, metal=0.88, bump=0.18)
    m_furn = mat_paint("Furnace", (1.0, 0.52, 0.14), rough=0.2, emit=(1.0, 0.48, 0.12), emit_str=5.8)
    add_part("ico", (0.08, 0.0, 0.78), (1.16, 0.88, 0.92), (0, 16, 0), m_iron, root)
    add_part("torus", (0.08, 0.0, 0.82), (1.05, 0.95, 0.55), (0, 16, 0), m_brass, root)
    add_part("ico", (-0.52, -0.06, 0.64), (0.58, 0.54, 0.48), (0, 0, 0), m_iron, root)
    # Huge upturned rhinoceros/scarab war-horn + glowing furnace grill slits!
    add_part("cone", (-0.86, -0.06, 0.98), (0.22, 0.20, 0.78), (0, -34, 0), m_brass, root)
    add_part("cube", (-0.70, -0.22, 0.66), (0.26, 0.08, 0.10), (0, 0, 0), m_furn, root)
    for k in range(3):
        add_part("cube", (-0.18 + k * 0.26, -0.38, 0.76 + k * 0.06), (0.14, 0.10, 0.34), (0, 16, 0), m_furn, root)
    for lx in (-0.36, 0.08, 0.48):
        for side in (-1, 1):
            add_part("cone", (lx, side * 0.44, 0.28), (0.16, 0.16, 0.58), (side * 24, 0, 0), m_iron, root)
    set_cam((0.0, -3.6, 0.78), (-0.06, 0.0, 0.68), ortho_scale=2.35)
    finish_and_save(OUT_ENEMIES / "enemy_obsidian_acolyte.webp", "iron_beetle")

    # 3. Iron Sentinel Elite (Tall bronze executioner knight with massive curved greataxe!)
    clear_scene(); setup_cycles(); add_light_rig(False, (1.0, 0.62, 0.24))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-26)), "XYZ")
    _, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, (0.34, 0.14, 0.12), (0.48, 0.38, 0.24), (0.86, 0.64, 0.26), (1.0, 0.48, 0.16), False)
    # Executioner iron cage helm + colossal greataxe
    add_part("cyl", (0.0, -0.02, 1.72), (0.40, 0.40, 0.48), (0, 0, 0), m_arm, root)
    add_part("cone", (0.0, 0.0, 2.12), (0.34, 0.34, 0.38), (0, 0, 0), m_acc, root)
    add_part("cyl", (-0.56, -0.20, 1.18), (0.08, 0.08, 2.25), (12, 18, 0), m_arm, root)
    add_part("cube", (-0.82, -0.24, 1.92), (0.62, 0.08, 0.72), (12, 18, 0), m_acc, root, bevel=0.05)
    add_part("cube", (-1.04, -0.24, 1.92), (0.14, 0.06, 0.68), (12, 18, 0), m_glow, root)
    set_cam((0.0, -4.0, 1.18), (-0.12, 0.0, 1.12), ortho_scale=2.70)
    finish_and_save(OUT_ENEMIES / "enemy_iron_sentinel.webp", "iron_sentinel")

    # 4. Hex Cantor / Rift Weaver (Floating occult mage with spinning astrolabe rings & glowing Rift Eye!)
    clear_scene(); setup_cycles(); add_light_rig(False, (0.80, 0.48, 1.0))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-24)), "XYZ")
    m_robe, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, (0.28, 0.16, 0.34), (0.36, 0.28, 0.42), (0.84, 0.68, 0.30), (0.86, 0.44, 1.0), False)
    # Floating astrolabe rings behind & arcane rift eye orb held forward
    add_part("torus", (0.08, 0.28, 1.48), (1.35, 1.35, 0.65), (90, 16, 0), m_acc, root)
    add_part("torus", (0.08, 0.28, 1.48), (0.95, 0.95, 0.55), (65, -28, 0), m_glow, root)
    add_part("ico", (-0.64, -0.34, 1.24), (0.36, 0.36, 0.36), (0, 0, 0), m_glow, root)
    add_part("torus", (-0.64, -0.34, 1.24), (0.56, 0.56, 0.45), (75, 22, 0), m_acc, root)
    set_cam((0.0, -4.0, 1.15), (-0.06, 0.0, 1.08), ortho_scale=2.68)
    finish_and_save(OUT_ENEMIES / "enemy_hex_cantor.webp", "hex_cantor")

    # 5. Ziggurat Colossus (Colossal emerald-moss stone giant with twin crystal shoulder spires!)
    clear_scene(); setup_cycles(); add_light_rig(False, (0.32, 0.96, 0.68))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-22)), "XYZ")
    m_st = mat_paint("ZigStone", (0.24, 0.34, 0.29), rough=0.76, bump=0.34)
    m_gd = mat_paint("ZigGold", (0.76, 0.60, 0.24), rough=0.36, metal=0.86)
    m_jc = mat_paint("ZigJade", (0.20, 0.88, 0.62), rough=0.18, emit=(0.24, 0.96, 0.68), emit_str=4.8)
    add_part("cube", (0.0, 0.0, 1.08), (0.94, 0.62, 0.92), (0, 0, 0), m_st, root, bevel=0.08)
    add_part("cube", (0.0, -0.32, 1.12), (0.44, 0.14, 0.54), (0, 0, 0), m_gd, root, bevel=0.04)
    add_part("ico", (0.0, -0.38, 1.14), (0.30, 0.18, 0.34), (0, 0, 0), m_jc, root)
    add_part("cube", (0.0, -0.06, 1.78), (0.46, 0.44, 0.42), (0, 0, 0), m_st, root, bevel=0.06)
    add_part("cube", (0.0, -0.29, 1.78), (0.34, 0.06, 0.10), (0, 0, 0), m_jc, root)
    for side in (-1, 1):
        add_part("cone", (side * 0.66, 0.0, 1.84), (0.34, 0.30, 0.88), (0, side * 24, 0), m_jc, root)
        add_part("cube", (side * 0.78, -0.18 if side < 0 else 0.08, 0.90), (0.38, 0.42, 0.74), (0, 0, 0), m_st, root, bevel=0.07)
        add_part("cube", (side * 0.32, 0.0, 0.32), (0.34, 0.38, 0.64), (0, 0, 0), m_st, root, bevel=0.06)
    set_cam((0.0, -4.1, 1.18), (0.0, 0.0, 1.10), ortho_scale=2.76)
    finish_and_save(OUT_ENEMIES / "enemy_ziggurat_colossus.webp", "ziggurat_colossus")

    # 6. Act 2 Boss — Solin, Eclipse High Priest (Regal horned golden sun-mask, radiant crown & sun-staff!)
    clear_scene(); setup_cycles(); add_light_rig(False, (1.0, 0.80, 0.28))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-24)), "XYZ")
    m_robe, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, (0.14, 0.32, 0.28), (0.68, 0.50, 0.20), (0.94, 0.76, 0.28), (1.0, 0.84, 0.32), False)
    # Grand jagged solar-eclipse fan headdress + blazing sun-scepter!
    for k in range(7):
        ang = -60 + k * 20
        rad = math.radians(ang)
        add_part("cone", (math.sin(rad) * 0.58, 0.14, 1.80 + math.cos(rad) * 0.52), (0.14, 0.10, 0.62), (0, ang, 0), m_acc if k % 2 == 0 else m_glow, root)
    add_part("cyl", (-0.64, -0.22, 1.24), (0.07, 0.07, 2.35), (8, 12, 0), m_acc, root)
    add_part("torus", (-0.76, -0.32, 2.22), (0.52, 0.52, 0.36), (90, 0, 0), m_acc, root)
    add_part("ico", (-0.76, -0.32, 2.22), (0.28, 0.28, 0.28), (0, 0, 0), m_glow, root)
    set_cam((0.0, -4.2, 1.28), (-0.08, 0.0, 1.22), ortho_scale=2.92)
    finish_and_save(OUT_ENEMIES / "boss_eclipse_priest.webp", "boss_eclipse_priest")

    # 7. Void Reaper (Gaunt floating twin-scythe wraith with tattered spectral wings!)
    clear_scene(); setup_cycles(); add_light_rig(False, (0.82, 0.42, 1.0))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-26)), "XYZ")
    m_robe, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, (0.18, 0.14, 0.24), (0.26, 0.22, 0.30), (0.76, 0.72, 0.80), (0.84, 0.44, 1.0), False)
    # Spectral twin scythes + jagged tattered shadow wings
    for side in (-1, 1):
        add_part("cone", (side * 0.72, 0.26, 1.48), (0.46, 0.12, 1.12), (18, side * 56, 0), m_robe, root)
        add_part("cyl", (side * 0.56, -0.22, 1.08), (0.06, 0.06, 1.85), (20, side * 24, 0), m_arm, root)
        add_part("cone", (side * 0.82, -0.28, 1.72), (0.22, 0.08, 0.82), (20, side * 78, 0), m_glow, root)
    set_cam((0.0, -4.1, 1.18), (0.0, 0.0, 1.12), ortho_scale=2.82)
    finish_and_save(OUT_ENEMIES / "enemy_void_reaper.webp", "void_reaper")

    # 8. Abyssal Warden Elite (Spiked dark-iron inquisitor with blazing mace & iron spike halo!)
    clear_scene(); setup_cycles(); add_light_rig(False, (0.96, 0.34, 0.52))
    root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(-24)), "XYZ")
    m_robe, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, (0.24, 0.12, 0.20), (0.26, 0.22, 0.26), (0.84, 0.56, 0.28), (1.0, 0.32, 0.48), False)
    add_part("torus", (0.0, 0.18, 1.76), (0.96, 0.96, 0.44), (90, 0, 0), m_acc, root)
    add_part("cyl", (-0.64, -0.24, 1.16), (0.08, 0.08, 2.05), (14, 18, 0), m_arm, root)
    add_part("ico", (-0.86, -0.32, 1.98), (0.48, 0.48, 0.48), (0, 0, 0), m_glow, root)
    for k in range(6):
        a = k * (TAU / 6.0)
        add_part("cone", (-0.86 + math.cos(a) * 0.32, -0.32, 1.98 + math.sin(a) * 0.32), (0.12, 0.12, 0.34), (0, math.degrees(a) - 90, 0), m_acc, root)
    set_cam((0.0, -4.1, 1.20), (-0.08, 0.0, 1.14), ortho_scale=2.76)
    finish_and_save(OUT_ENEMIES / "enemy_abyssal_warden.webp", "abyssal_warden")


def render_tall_gothic_heroes():
    """Upgrade all 4 heroes from blocky Kenney chibi proportions to tall, gaunt StS2 dark-fantasy silhouettes!"""
    heroes = [
        ("hero_nyx_ranger.webp",      (0.32, 0.14, 0.14), (0.24, 0.20, 0.18), (0.84, 0.60, 0.26), (1.00, 0.36, 0.22), "daggers"),
        ("hero_pyre_witch.webp",      (0.14, 0.28, 0.24), (0.22, 0.24, 0.20), (0.82, 0.64, 0.28), (0.32, 0.98, 0.70), "staff"),
        ("hero_moon_warden.webp",     (0.16, 0.24, 0.36), (0.46, 0.52, 0.60), (0.78, 0.84, 0.92), (0.42, 0.84, 1.00), "shield"),
        ("hero_solar_berserker.webp", (0.46, 0.18, 0.10), (0.40, 0.28, 0.18), (0.94, 0.70, 0.22), (1.00, 0.76, 0.24), "greatsword"),
    ]
    for fname, robe, arm, acc, glow, wkind in heroes:
        clear_scene(); setup_cycles(); add_light_rig(True, glow)
        root = bpy.data.objects.new("R", None); bpy.context.collection.objects.link(root)
        root.rotation_euler = Euler((0, 0, math.radians(24)), "XYZ")
        m_robe, m_arm, m_acc, m_glow = make_gothic_hero_frame(root, robe, arm, acc, glow, True)
        if wkind == "daggers":
            for sx, ly, rz in [(0.58, -0.34, -46), (-0.42, -0.14, 34)]:
                add_part("cone", (sx, ly, 1.06), (0.14, 0.06, 0.92), (24, rz, 0), m_glow, root)
                add_part("cube", (sx * 0.78, ly * 0.85, 0.84), (0.22, 0.08, 0.08), (24, rz, 0), m_acc, root)
        elif wkind == "staff":
            add_part("cone", (0.0, 0.06, 2.04), (0.58, 0.58, 0.68), (-16, -12, 0), m_robe, root)
            add_part("cyl", (0.62, -0.22, 1.24), (0.07, 0.07, 2.25), (10, -14, 0), m_acc, root)
            add_part("ico", (0.78, -0.32, 2.18), (0.34, 0.34, 0.34), (0, 0, 0), m_glow, root)
            add_part("torus", (0.78, -0.32, 2.18), (0.52, 0.52, 0.36), (75, -18, 0), m_acc, root)
        elif wkind == "shield":
            add_part("cyl", (0.58, -0.36, 1.02), (0.74, 0.74, 0.14), (82, 18, 0), m_arm, root)
            add_part("torus", (0.58, -0.38, 1.02), (0.72, 0.72, 0.34), (82, 18, 0), m_acc, root)
            add_part("ico", (0.58, -0.44, 1.02), (0.26, 0.16, 0.26), (0, 0, 0), m_glow, root)
            add_part("cyl", (-0.48, -0.14, 1.22), (0.07, 0.07, 2.20), (14, 16, 0), m_arm, root)
            add_part("cone", (-0.64, -0.24, 2.22), (0.18, 0.08, 0.56), (14, 16, 0), m_glow, root)
        elif wkind == "greatsword":
            for side in (-1, 1):
                add_part("cone", (side * 0.26, 0.0, 1.94), (0.13, 0.12, 0.48), (-14, side * 42, 0), m_acc, root)
            add_part("cube", (0.68, -0.24, 1.48), (0.26, 0.08, 1.72), (10, -28, 0), m_acc, root, bevel=0.03)
            add_part("cube", (0.72, -0.26, 1.54), (0.12, 0.06, 1.56), (10, -28, 0), m_glow, root)
            add_part("cube", (0.40, -0.16, 0.86), (0.52, 0.12, 0.12), (10, -28, 0), m_arm, root)
        set_cam((0.0, -4.0, 1.18), (0.08, 0.0, 1.12), ortho_scale=2.76)
        finish_and_save(OUT_PORTRAITS / fname, fname)


if __name__ == "__main__":
    print("=== Rendering 8 Unique Gothic Enemies + 4 Tall StS2 Heroes ===")
    render_unique_enemies()
    render_tall_gothic_heroes()
    print("=== Complete! ===")
