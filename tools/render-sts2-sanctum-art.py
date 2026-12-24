"""
Render authentic Slay-the-Spire-2 style dark-fantasy assets via Blender 5.3 Cycles + Freestyle
from CC0 Kenney 3D Dungeon/Graveyard/Retro-Fantasy/Castle/Space kits + painted 2D/UI craft.

Outputs (all WebP under assets/sanctum/art/):
  backdrops/  bg_ashen_threshold.webp, bg_sunken_ziggurat.webp, bg_obsidian_sanctum.webp, cover_sanctum_keyart.webp
  gems/       gem_crimson.webp .. gem_pearl.webp (real 3D refractive sculpted crystals in hammered bronze bezels + Freestyle ink)
  portraits/  hero_nyx_ranger.webp, hero_pyre_witch.webp, hero_moon_warden.webp, hero_solar_berserker.webp
  enemies/    enemy_ash_shade.webp, enemy_obsidian_golem.webp, enemy_venom_serpent.webp, boss_bone_warden.webp, boss_eclipse_archon.webp
  icons/      14 etched brass & hand-inked icons from Kenney Board Game Icons + Cartography Pack (CC0)
  ui/         parchment_map.webp (tiled/widescreen aged hand-stained StS2 map parchment),
              panel_stone_9slice.webp, panel_parchment_9slice.webp, panel_ornate_9slice.webp,
              btn_primary_9slice.webp, btn_secondary_9slice.webp, btn_gold_9slice.webp,
              divider_brass.webp, board_stone_well.webp

Run via:
  "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python tools/render-sts2-sanctum-art.py
"""
import math
import os
import sys
import tempfile
from pathlib import Path

import bpy
import bmesh
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops
from mathutils import Euler, Matrix, Vector

ROOT = Path(r"q:\uwork\tesisgame")
KENNEY_3D = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\3D assets")
KENNEY_UI = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\UI assets\Fantasy UI Borders\PNG\Double")
KENNEY_CARTO = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\2D assets\Cartography Pack\PNG\Default")
KENNEY_ICONS = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\Icons\Board Game Icons\PNG\Double (128px)")
KENNEY_GAME_ICONS = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\Icons\Game Icons\PNG\White\2x")
KENNEY_RUNES = Path(r"q:\uwork\Kenney Game Assets All-in-1 3.7.0\2D assets\Rune Pack\PNG\Black\Tile")
TOON_FX = Path(r"q:\uwork\AssetsSource\Toon FX [1.52]\Textures")

OUT_ROOT = ROOT / "assets" / "sanctum" / "art"
for sub in ("backdrops", "gems", "portraits", "enemies", "icons", "ui"):
    (OUT_ROOT / sub).mkdir(parents=True, exist_ok=True)


# ==============================================================================
# SHARED BLENDER CYCLES + FREESTYLE + PAINTERLY POST-PROCESSING HELPERS
# ==============================================================================

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_cycles(w, h, transparent=True, samples=28, freestyle=True, line_thick=2.4, exposure=0.12, color_transform="Standard"):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.035
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.cycles.transmission_bounces = 6
    scene.cycles.transparent_max_bounces = 6

    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = transparent
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    scene.render.image_settings.compression = 15

    # Standard preserves rich dark-fantasy jewel chroma; AgX gives cinematic soft highlights for halls
    try:
        scene.view_settings.view_transform = color_transform
        scene.view_settings.look = "AgX - Punchy" if color_transform == "AgX" else "None"
    except Exception:
        scene.view_settings.view_transform = "Standard"
        scene.view_settings.look = "None"
    scene.view_settings.exposure = exposure
    scene.view_settings.gamma = 1.0

    scene.render.use_freestyle = freestyle
    if freestyle:
        vl = scene.view_layers[0]
        vl.use_freestyle = True
        fs = vl.freestyle_settings
        fs.crease_angle = math.radians(126.0)
        for existing in list(fs.linesets):
            fs.linesets.remove(existing)
        ls = fs.linesets.new("StS2Ink")
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        ls.select_contour = True
        ls.linestyle.color = (0.045, 0.036, 0.028)  # Warm charcoal-sepia ink, NEVER pure blue-black!
        ls.linestyle.thickness = line_thick
        ls.linestyle.alpha = 0.90
        ls.linestyle.caps = "ROUND"


def render_to_pil(tmp_name="render.png"):
    tmp_path = Path(tempfile.gettempdir()) / f"sts2_{tmp_name}"
    bpy.context.scene.render.filepath = str(tmp_path)
    bpy.ops.render.render(write_still=True)
    im = Image.open(tmp_path).convert("RGBA")
    try:
        tmp_path.unlink(missing_ok=True)
    except Exception:
        pass
    return im


def painterly_paper_grade(img: Image.Image, grain_strength=0.045, warm_lift=True, ink_outline=0, is_transparent=True):
    """Apply subtle StS2 watercolor-parchment grain, warm torchlight color grade, and optional crisp hand-inked outline."""
    im = img.convert("RGBA")
    arr = np.array(im, dtype=np.float32)
    h, w, _ = arr.shape
    rng = np.random.default_rng(1337 + w * 17 + h)

    # Multi-frequency organic paper/canvas grain (breaks sterile digital smoothness!)
    coarse = rng.normal(0.0, 1.0, (max(4, h // 4), max(4, w // 4))).astype(np.float32)
    coarse_im = Image.fromarray(np.clip(coarse * 42 + 128, 0, 255).astype(np.uint8), "L").resize((w, h), Image.Resampling.BICUBIC)
    fine = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    grain = ((np.array(coarse_im, dtype=np.float32) - 128.0) / 42.0) * 0.65 + fine * 0.35

    alpha_mask = (arr[:, :, 3] / 255.0) if is_transparent else np.ones((h, w), dtype=np.float32)
    for c in range(3):
        arr[:, :, c] = np.clip(arr[:, :, c] + grain * (255.0 * grain_strength) * alpha_mask, 0.0, 255.0)

    if warm_lift:
        # Subtle StS2 warm torch/sepia harmony in shadows & midtones (kills cold purple/cyan digital cast)
        lum = (0.2126 * arr[:, :, 0] + 0.7152 * arr[:, :, 1] + 0.0722 * arr[:, :, 2]) / 255.0
        mid_w = np.clip(1.0 - np.abs(lum - 0.35) * 2.2, 0.0, 1.0) * alpha_mask
        arr[:, :, 0] = np.clip(arr[:, :, 0] + mid_w * 7.5, 0.0, 255.0)
        arr[:, :, 1] = np.clip(arr[:, :, 1] + mid_w * 3.5, 0.0, 255.0)
        arr[:, :, 2] = np.clip(arr[:, :, 2] - mid_w * 4.5, 0.0, 255.0)

    out = Image.fromarray(arr.astype(np.uint8), "RGBA")

    if ink_outline > 0 and is_transparent:
        # Crisp StS2 hand-drawn dark charcoal-sepia outer silhouette outline around transparent sprites!
        a = out.split()[3]
        dil = a.filter(ImageFilter.MaxFilter(ink_outline * 2 + 1))
        # Soften slightly for anti-aliased comic ink edge
        dil_soft = dil.filter(ImageFilter.GaussianBlur(0.65))
        ink_layer = Image.new("RGBA", (w, h), (18, 14, 11, 255))
        ink_layer.putalpha(dil_soft)
        out = Image.alpha_composite(ink_layer, out)

    return out


def save_webp(img: Image.Image, rel_path: str, quality: int = 90, rgb_only: bool = False):
    dst = OUT_ROOT / rel_path
    dst.parent.mkdir(parents=True, exist_ok=True)
    im = img.convert("RGB") if rgb_only else img.convert("RGBA")
    im.save(dst, format="WEBP", quality=quality, method=6)
    print(f"Saved {rel_path:44s} {im.size[0]:4d}x{im.size[1]:<4d} ({dst.stat().st_size / 1024:.1f} KB)")


def resolve_glb(kit, name):
    for fmt in ("GLB format", "GLTF format"):
        p = KENNEY_3D / kit / "Models" / fmt / f"{name}.glb"
        if p.exists():
            return p
    raise FileNotFoundError(f"Missing Kenney GLB: {kit}/{name}")


def import_glb(kit, name, loc=(0, 0, 0), rot_deg=(0, 0, 0), scale=1.0, parent=None):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(resolve_glb(kit, name)))
    created = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in created if o.parent is None]
    holder = bpy.data.objects.new(f"{kit}_{name}_root", None)
    bpy.context.collection.objects.link(holder)
    for r in roots:
        r.parent = holder
    holder.location = Vector(loc)
    holder.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
    if isinstance(scale, (int, float)):
        holder.scale = Vector((scale, scale, scale))
    else:
        holder.scale = Vector(scale)
    if parent is not None:
        holder.parent = parent
    return holder, [o for o in created if o.type == "MESH"]


def make_painterly_material(name, base_rgb, roughness=0.68, metallic=0.05, emission_rgb=None, emission_strength=0.0, noise_scale=9.0, bump_strength=0.18, transmission=0.0, ior=1.55, coat=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    # Painterly procedural brushwork / stone mottling via Noise + ColorRamp
    tex_coord = nt.nodes.new("ShaderNodeTexCoord")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = noise_scale
    noise.inputs["Detail"].default_value = 7.0
    noise.inputs["Roughness"].default_value = 0.65
    nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    dark = tuple(max(0.0, c * 0.62) for c in base_rgb) + (1.0,)
    mid = tuple(base_rgb) + (1.0,)
    light = tuple(min(1.0, c * 1.24 + 0.03) for c in base_rgb) + (1.0,)
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = dark
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = light
    e_mid = ramp.color_ramp.elements.new(0.52)
    e_mid.color = mid
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])

    # Ambient occlusion crevices (gives dark inked hand-painted depth!)
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.samples = 8
    ao.inputs["Distance"].default_value = 0.55
    nt.links.new(ramp.outputs["Color"], ao.inputs["Color"])
    mix_ao = nt.nodes.new("ShaderNodeMix")
    mix_ao.data_type = "RGBA"
    mix_ao.blend_type = "MULTIPLY"
    mix_ao.inputs["Factor"].default_value = 0.55
    nt.links.new(ramp.outputs["Color"], mix_ao.inputs[6])
    nt.links.new(ao.outputs["AO"], mix_ao.inputs[7])
    nt.links.new(mix_ao.outputs[2], bsdf.inputs["Base Color"])

    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Transmission Weight" in bsdf.inputs:
        bsdf.inputs["Transmission Weight"].default_value = transmission
    elif "Transmission" in bsdf.inputs:
        bsdf.inputs["Transmission"].default_value = transmission
    bsdf.inputs["IOR"].default_value = ior
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat

    if emission_rgb and emission_strength > 0:
        bsdf.inputs["Emission Color"].default_value = (*emission_rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    if bump_strength > 0.01:
        bump = nt.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = bump_strength
        bump.inputs["Distance"].default_value = 0.04
        nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def tint_imported_meshes(meshes, tint_rgb, roughness_floor=0.58, metallic=0.06, ao_mul=0.52, bump=0.14):
    """Repaint Kenney vertex/texture meshes into StS2 weathered painterly dark-fantasy stone/iron/leather."""
    done = set()
    for obj in meshes:
        if not obj.data:
            continue
        for slot in obj.material_slots:
            mat = slot.material
            if mat is None or mat in done:
                continue
            done.add(mat)
            if not mat.use_nodes:
                mat.use_nodes = True
            nt = mat.node_tree
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf is None:
                continue
            bsdf.inputs["Roughness"].default_value = max(roughness_floor, bsdf.inputs["Roughness"].default_value)
            bsdf.inputs["Metallic"].default_value = max(metallic, bsdf.inputs["Metallic"].default_value)

            # Multiply existing color with painterly noise + tint + AO
            base_in = bsdf.inputs["Base Color"]
            tex_coord = nt.nodes.new("ShaderNodeTexCoord")
            noise = nt.nodes.new("ShaderNodeTexNoise")
            noise.inputs["Scale"].default_value = 11.0
            noise.inputs["Detail"].default_value = 6.0
            nt.links.new(tex_coord.outputs["Object"], noise.inputs["Vector"])

            mix_tint = nt.nodes.new("ShaderNodeMix")
            mix_tint.data_type = "RGBA"
            mix_tint.blend_type = "MULTIPLY"
            mix_tint.inputs["Factor"].default_value = 0.85
            if base_in.is_linked:
                src = base_in.links[0].from_socket
                nt.links.remove(base_in.links[0])
                nt.links.new(src, mix_tint.inputs[6])
            else:
                mix_tint.inputs[6].default_value = tuple(base_in.default_value)
            mix_tint.inputs[7].default_value = (*tint_rgb, 1.0)

            ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
            ao.samples = 8
            ao.inputs["Distance"].default_value = 0.65
            mix_ao = nt.nodes.new("ShaderNodeMix")
            mix_ao.data_type = "RGBA"
            mix_ao.blend_type = "MULTIPLY"
            mix_ao.inputs["Factor"].default_value = ao_mul
            nt.links.new(mix_tint.outputs[2], mix_ao.inputs[6])
            nt.links.new(ao.outputs["AO"], mix_ao.inputs[7])
            nt.links.new(mix_ao.outputs[2], base_in)

            if bump > 0.01 and not bsdf.inputs["Normal"].is_linked:
                bp = nt.nodes.new("ShaderNodeBump")
                bp.inputs["Strength"].default_value = bump
                bp.inputs["Distance"].default_value = 0.03
                nt.links.new(noise.outputs["Fac"], bp.inputs["Height"])
                nt.links.new(bp.outputs["Normal"], bsdf.inputs["Normal"])


def set_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def add_cam(loc, target, lens=42.0, ortho_scale=None):
    cam_data = bpy.data.cameras.new("Cam")
    if ortho_scale is not None:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho_scale
    else:
        cam_data.lens = lens
    cam = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def add_point_light(name, loc, rgb, energy, radius=0.45):
    ld = bpy.data.lights.new(name, type="POINT")
    ld.color = rgb
    ld.energy = energy
    ld.shadow_soft_size = radius
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = Vector(loc)
    return lo


def add_area_light(name, loc, target, rgb, energy, size=2.4):
    ld = bpy.data.lights.new(name, type="AREA")
    ld.shape = "DISK"
    ld.size = size
    ld.color = rgb
    ld.energy = energy
    lo = bpy.data.objects.new(name, ld)
    bpy.context.collection.objects.link(lo)
    lo.location = Vector(loc)
    lo.rotation_euler = (Vector(target) - lo.location).to_track_quat("-Z", "Y").to_euler()
    return lo


def setup_world(rgb, strength=0.45):
    world = bpy.data.worlds.new("StS2World")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*rgb, 1.0)
    bg.inputs["Strength"].default_value = strength


def add_mesh_object(name, bm, mat, loc=(0, 0, 0), rot_deg=(0, 0, 0), scale=(1, 1, 1), smooth=False):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ")
    obj.scale = Vector(scale)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    if mat:
        set_material(obj, mat)
    return obj


# ==============================================================================
# 1. REAL 3D REFRACTIVE RELIC RUNESTONES IN HAMMERED BRONZE BEZELS (6 GEMS)
# ==============================================================================

def make_faceted_gem_mesh(kind, radius=1.0, height=0.58):
    """Build real 3D table-cut / obelisk / shield / sunstone / chalice gemstone meshes via bmesh."""
    bm = bmesh.new()
    if kind == "diamond":
        # Elongated 4-point kite diamond with 8 crown facets + deep pavilion
        ring_outer = [(0.0, 1.12), (0.86, 0.0), (0.0, -1.12), (-0.86, 0.0)]
        ring_mid = [(0.36, 0.62), (0.58, 0.0), (0.36, -0.62), (0.0, -0.78), (-0.36, -0.62), (-0.58, 0.0), (-0.36, 0.62), (0.0, 0.78)]
        outer = [(x * radius, y * radius) for x, y in [(0, 1.12), (0.48, 0.52), (0.88, 0), (0.48, -0.52), (0, -1.12), (-0.48, -0.52), (-0.88, 0), (-0.48, 0.52)]]
        table = [(x * 0.56, y * 0.56) for x, y in outer]
    elif kind == "hex_shield":
        outer = [(x * radius, y * radius) for x, y in [(0, 1.04), (0.88, 0.52), (0.82, -0.34), (0, -1.08), (-0.82, -0.34), (-0.88, 0.52)]]
        table = [(x * 0.58, y * 0.58) for x, y in outer]
    elif kind == "octagon":
        outer = [(math.cos(math.radians(22.5 + i * 45)) * radius * 0.98, math.sin(math.radians(22.5 + i * 45)) * radius * 0.98) for i in range(8)]
        table = [(x * 0.60, y * 0.60) for x, y in outer]
    elif kind == "sun_crown":
        outer = [(math.cos(math.radians(i * 30)) * radius * (1.02 if i % 2 == 0 else 0.91), math.sin(math.radians(i * 30)) * radius * (1.02 if i % 2 == 0 else 0.91)) for i in range(12)]
        table = [(x * 0.58, y * 0.58) for x, y in outer]
    elif kind == "crystal":
        outer = [(x * radius, y * radius) for x, y in [(0, 1.14), (0.72, 0.42), (0.64, -0.50), (0, -1.10), (-0.64, -0.50), (-0.72, 0.42)]]
        table = [(x * 0.50, y * 0.52) for x, y in outer]
    else:  # chalice / rose teardrop
        outer = [(x * radius, y * radius) for x, y in [(0, 1.00), (0.78, 0.52), (0.90, -0.06), (0.56, -0.78), (0, -1.06), (-0.56, -0.78), (-0.90, -0.06), (-0.78, 0.52)]]
        table = [(x * 0.58, y * 0.58) for x, y in outer]

    n = len(outer)
    v_top = [bm.verts.new((x, y, height * 0.58)) for x, y in table]
    v_girdle_u = [bm.verts.new((x, y, height * 0.14)) for x, y in outer]
    v_girdle_l = [bm.verts.new((x * 0.94, y * 0.94, -height * 0.10)) for x, y in outer]
    v_bot = bm.verts.new((0.0, 0.0, -height * 0.72))

    # Table face
    bm.faces.new(v_top)
    # Crown facets, girdle facets, pavilion facets
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([v_girdle_u[i], v_girdle_u[j], v_top[j], v_top[i]])
        bm.faces.new([v_girdle_l[i], v_girdle_l[j], v_girdle_u[j], v_girdle_u[i]])
        bm.faces.new([v_bot, v_girdle_l[j], v_girdle_l[i]])

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, outer


def make_bezel_mesh(outer_pts, scale_out=1.14, scale_in=0.92, z_hi=0.19, z_lo=-0.26):
    """Hammered antique bronze setting hugging the gemstone's exact silhouette."""
    bm = bmesh.new()
    n = len(outer_pts)
    vo_t = [bm.verts.new((x * scale_out, y * scale_out, z_hi)) for x, y in outer_pts]
    vi_t = [bm.verts.new((x * scale_in, y * scale_in, z_hi * 1.12)) for x, y in outer_pts]
    vo_b = [bm.verts.new((x * (scale_out * 1.04), y * (scale_out * 1.04), z_lo)) for x, y in outer_pts]
    vi_b = [bm.verts.new((x * scale_in, y * scale_in, z_lo)) for x, y in outer_pts]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([vo_t[i], vo_t[j], vi_t[j], vi_t[i]])
        bm.faces.new([vo_b[i], vo_b[j], vo_t[j], vo_t[i]])
        bm.faces.new([vi_t[i], vi_t[j], vi_b[j], vi_b[i]])
    bm.faces.new(list(reversed(vo_b)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def render_sts2_gems():
    """Render 6 StS2 relic-grade 3D gemstones in weathered forged-iron/bronze bezels with crisp hue & luminance parity."""
    specs = [
        # fname, kind, base_rgb, glow_rgb, bezel_rgb, sigil_icon, ortho_s
        ("gem_crimson.webp", "diamond",    (0.88, 0.08, 0.10), (1.00, 0.34, 0.22), (0.38, 0.24, 0.13), "fire.png",        2.94),
        ("gem_azure.webp",   "hex_shield", (0.04, 0.32, 0.90), (0.24, 0.72, 1.00), (0.30, 0.33, 0.40), "shield.png",      2.90),
        ("gem_jade.webp",    "octagon",    (0.08, 0.62, 0.20), (0.34, 1.00, 0.44), (0.28, 0.30, 0.18), "skull.png",       2.90),
        ("gem_gold.webp",    "sun_crown",  (0.86, 0.48, 0.03), (1.00, 0.82, 0.20), (0.40, 0.28, 0.10), "crown_a.png",     2.90),
        ("gem_violet.webp",  "crystal",    (0.54, 0.12, 0.88), (0.86, 0.42, 1.00), (0.30, 0.24, 0.38), "sword.png",       3.02),
        ("gem_pearl.webp",   "chalice",    (0.92, 0.34, 0.56), (1.00, 0.78, 0.88), (0.42, 0.28, 0.24), "suit_hearts.png", 2.92),
    ]
    for fname, kind, base_rgb, glow_rgb, bezel_rgb, icon_name, ortho_s in specs:
        clear_scene()
        setup_cycles(512, 512, transparent=True, samples=28, freestyle=True, line_thick=2.8, exposure=0.06, color_transform="Standard")
        setup_world((0.10, 0.09, 0.08), strength=0.45)

        # Crisp directional jewel studio lighting — rich facets + uniform readable luminance across all 6 gems!
        add_area_light("Key", (-2.4, 2.4, 4.0), (0, 0, 0), (1.0, 0.96, 0.88), 108.0, size=1.6)
        add_area_light("Rim", (2.8, -2.4, 2.4), (0, 0, 0), glow_rgb, 84.0, size=2.0)
        add_point_light("InnerFire", (0.0, 0.0, 0.24), glow_rgb, 14.0, radius=0.28)

        bm_gem, outer = make_faceted_gem_mesh(kind, radius=1.0, height=0.68)
        mat_gem = make_painterly_material(
            "GemMat", base_rgb, roughness=0.16, metallic=0.10,
            emission_rgb=base_rgb, emission_strength=0.42,
            noise_scale=6.0, bump_strength=0.06, transmission=0.12, ior=1.72, coat=0.95
        )
        add_mesh_object("Gem", bm_gem, mat_gem, rot_deg=(10, -8, 0), smooth=False)

        bm_bez = make_bezel_mesh(outer, scale_out=1.15, scale_in=0.90, z_hi=0.22, z_lo=-0.26)
        mat_bez = make_painterly_material(
            "BezelMat", bezel_rgb, roughness=0.38, metallic=0.86,
            noise_scale=18.0, bump_strength=0.24
        )
        add_mesh_object("Bezel", bm_bez, mat_bez, rot_deg=(10, -8, 0), smooth=False)

        add_cam((0.0, -0.35, 3.85), (0.0, 0.0, 0.0), ortho_scale=ortho_s)
        im = render_to_pil(f"{kind}.png")

        # Etch crisp inlaid metal/light sigil from CC0 Kenney Board Game Icons onto the table facet!
        ico_path = KENNEY_ICONS / icon_name
        if ico_path.exists():
            ico = Image.open(ico_path).convert("RGBA").resize((192, 192), Image.Resampling.LANCZOS)
            iarr = np.array(ico, dtype=np.float32)
            ia = iarr[:, :, 3]
            shadow = Image.new("RGBA", (192, 192), (16, 10, 8, 0))
            sarr = np.array(shadow)
            sarr[:, :, 3] = np.clip(ia * 0.85, 0, 255).astype(np.uint8)
            shadow = Image.fromarray(sarr, "RGBA").filter(ImageFilter.GaussianBlur(1.5))

            glow_col = tuple(int(min(255, c * 255 * 0.55 + 125)) for c in glow_rgb)
            inlay = Image.new("RGBA", (192, 192), (*glow_col, 0))
            garr = np.array(inlay)
            garr[:, :, 3] = np.clip(ia * 0.92, 0, 255).astype(np.uint8)
            inlay = Image.fromarray(garr, "RGBA")

            ox, oy = (512 - 192) // 2, (512 - 192) // 2
            im.alpha_composite(shadow, (ox + 4, oy + 6))
            im.alpha_composite(inlay, (ox, oy))

        # Slight jewel contrast & chroma polish so all 6 colors separate instantly on the 8x8 board!
        im = ImageEnhance.Color(im).enhance(1.22)
        im = painterly_paper_grade(im, grain_strength=0.024, warm_lift=False, ink_outline=2, is_transparent=True)
        out = im.resize((256, 256), Image.Resampling.LANCZOS)
        save_webp(out, f"gems/{fname}", quality=92)


# ==============================================================================
# 2. STYLED 3D DUNGEON DIORAMA BACKDROPS (CYCLES + FREESTYLE INK + WARM TORCHLIGHT)
# ==============================================================================

def add_continuous_stone_floor(rgb=(0.24, 0.20, 0.16), z=-0.02):
    """Add a broad sculpted basalt sub-floor beneath modular tiles so zero pure-black foreground voids ever appear!"""
    bpy.ops.mesh.primitive_plane_add(size=30.0, location=(0.0, 2.0, z))
    fl = bpy.context.active_object
    set_material(fl, make_painterly_material("SubFloorStone", rgb, roughness=0.80, metallic=0.05, noise_scale=6.5, bump_strength=0.26))
    return fl


def render_sts2_backdrops():
    """Render 3 atmospheric StS2-style dark-fantasy battle arenas + 1 epic cover keyart from Kenney 3D Dungeon/Graveyard/Castle kits."""
    # ACT 1: Ashen Threshold — Weathered Iron-Stone Crypt Bridge with warm amber braziers, archways, gravestones, eerie sage fog
    def build_act1():
        clear_scene()
        setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.6, exposure=0.68, color_transform="AgX")
        setup_world((0.14, 0.13, 0.11), strength=0.90)
        add_continuous_stone_floor((0.26, 0.21, 0.17), z=-0.01)

        # Warm weathered limestone / basalt ground & crypt walls
        stone_meshes = []
        for x in range(-5, 6):
            for y in range(-4, 4):
                _, ms = import_glb("Modular Dungeon Kit", "template-floor-detail" if (x + y) % 2 == 0 else "template-floor",
                                   loc=(x * 2.0, y * 2.0, 0.0), scale=1.0)
                stone_meshes.extend(ms)
        # Rear fortified dungeon stone wall + barred iron gate centerpiece
        for x in (-4, -3, -2, 2, 3, 4):
            _, ms = import_glb("Modular Dungeon Kit", "template-wall-detail-a" if abs(x) == 2 else "template-wall",
                               loc=(x * 2.0, 5.2, 0.0), rot_deg=(0, 0, 180), scale=1.15)
            stone_meshes.extend(ms)
        _, ms = import_glb("Modular Dungeon Kit", "gate-metal-bars", loc=(0.0, 5.4, 0.0), rot_deg=(0, 0, 180), scale=1.45)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "crypt-large", loc=(-4.6, 4.0, 0.0), rot_deg=(0, 0, -20), scale=1.25)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "crypt-a", loc=(4.8, 4.1, 0.0), rot_deg=(0, 0, 22), scale=1.25)
        stone_meshes.extend(ms)
        for px in (-5.6, -2.5, 2.5, 5.6):
            _, ms = import_glb("Graveyard Kit", "column-large", loc=(px, 3.3, 0.0), scale=1.35)
            stone_meshes.extend(ms)
        # Foreground flanking stone pillars & iron fence hints for parallax depth
        _, ms = import_glb("Graveyard Kit", "pillar-obelisk", loc=(-5.8, -0.4, 0.0), rot_deg=(0, 0, 14), scale=1.25)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "pillar-obelisk", loc=(5.8, -0.2, 0.0), rot_deg=(0, 0, -18), scale=1.25)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "altar-stone", loc=(0.0, 3.5, 0.0), scale=1.2)
        stone_meshes.extend(ms)
        for gx, gy, gr in [(-3.8, 2.1, 15), (3.9, 2.2, -18), (-1.9, 4.2, 8), (2.0, 4.3, -12)]:
            _, ms = import_glb("Graveyard Kit", "gravestone-cross" if gx < 0 else "gravestone-bevel", loc=(gx, gy, 0.0), rot_deg=(0, 0, gr), scale=1.15)
            stone_meshes.extend(ms)

        tint_imported_meshes(stone_meshes, (0.58, 0.52, 0.44), roughness_floor=0.72, metallic=0.06, ao_mul=0.65, bump=0.22)

        # Glowing iron braziers + candles casting signature StS2 warm amber torchlight pools!
        brazier_meshes = []
        for bx, by in [(-2.4, 2.6), (2.4, 2.6), (-4.2, 1.0), (4.2, 1.0)]:
            _, ms = import_glb("Graveyard Kit", "fire-basket", loc=(bx, by, 0.0), scale=1.25)
            brazier_meshes.extend(ms)
            # Ember orb inside fire basket
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.24, location=(bx, by, 0.88))
            ember = bpy.context.active_object
            set_material(ember, make_painterly_material("Ember", (1.0, 0.55, 0.14), emission_rgb=(1.0, 0.52, 0.12), emission_strength=9.0))
            add_point_light(f"Torch_{bx}", (bx, by - 0.25, 1.35), (1.0, 0.64, 0.26), 360.0, radius=0.55)
        tint_imported_meshes(brazier_meshes, (0.38, 0.34, 0.30), roughness_floor=0.52, metallic=0.65, ao_mul=0.6, bump=0.18)

        # Eerie sage-teal moonlight streaming through the barred rear gate (warm-vs-cool StS2 contrast!)
        add_area_light("GateMoon", (0.0, 7.8, 3.8), (0.0, 1.2, 0.6), (0.48, 0.78, 0.74), 1350.0, size=3.8)
        add_area_light("StageKey", (-3.5, -4.5, 5.2), (0.0, 1.2, 0.8), (1.0, 0.86, 0.66), 620.0, size=4.8)

        add_cam((0.0, -5.6, 2.35), (0.0, 2.4, 1.15), lens=34.0)
        im = render_to_pil("act1.png")
        im = painterly_paper_grade(im, grain_strength=0.040, warm_lift=True, is_transparent=False)
        # Atmospheric vignette framing the arena stage
        im = apply_sts2_vignette(im, (18, 14, 11), strength=0.48)
        save_webp(im, "backdrops/bg_ashen_threshold.webp", quality=88, rgb_only=True)

    # ACT 2: Sunken Ziggurat — Dramatic shadowed emerald-moss ruined temple + golden lantern torchlight (deep StS2 contrast!)
    def build_act2():
        clear_scene()
        setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.6, exposure=0.22, color_transform="AgX")
        setup_world((0.04, 0.09, 0.08), strength=0.52)
        add_continuous_stone_floor((0.14, 0.22, 0.18), z=-0.01)

        stone_meshes = []
        for x in range(-5, 6):
            for y in range(-4, 4):
                _, ms = import_glb("Retro Fantasy Kit", "floor-flat" if (x + y) % 2 else "floor",
                                   loc=(x * 2.0, y * 2.0, 0.0), scale=1.05)
                stone_meshes.extend(ms)
        # Stepped ruined temple colonnade & towers in background
        for x in (-4.4, -2.2, 2.2, 4.4):
            _, ms = import_glb("Retro Fantasy Kit", "column-damaged" if abs(x) > 3 else "column",
                               loc=(x, 3.6, 0.0), scale=1.55)
            stone_meshes.extend(ms)
        _, ms = import_glb("Castle Kit", "stairs-stone", loc=(0.0, 4.4, 0.0), rot_deg=(0, 0, 180), scale=1.6)
        stone_meshes.extend(ms)
        _, ms = import_glb("Castle Kit", "tower-hexagon-base", loc=(-4.8, 5.2, 0.0), scale=1.45)
        stone_meshes.extend(ms)
        _, ms = import_glb("Castle Kit", "tower-hexagon-base", loc=(4.8, 5.2, 0.0), scale=1.45)
        stone_meshes.extend(ms)
        _, ms = import_glb("Nature Kit", "statue_obelisk", loc=(0.0, 5.6, 0.6), scale=2.2)
        stone_meshes.extend(ms)
        for rx, ry in [(-5.4, 0.6), (5.4, 0.8), (-3.2, 4.8), (3.4, 4.7)]:
            _, ms = import_glb("Nature Kit", "statue_columnDamaged", loc=(rx, ry, 0.0), scale=1.8)
            stone_meshes.extend(ms)
        tint_imported_meshes(stone_meshes, (0.28, 0.42, 0.36), roughness_floor=0.72, metallic=0.06, ao_mul=0.72, bump=0.24)

        # Glowing jade crystals & lanterns
        crys_meshes = []
        for cx, cy, sc in [(-3.0, 2.5, 1.3), (3.1, 2.6, 1.4), (-1.4, 4.4, 1.1), (1.5, 4.5, 1.1)]:
            _, ms = import_glb("Tower Defense Kit", "detail-crystal-large", loc=(cx, cy, 0.0), rot_deg=(0, 0, cx * 20), scale=sc)
            crys_meshes.extend(ms)
            add_point_light(f"Crys_{cx}", (cx, cy - 0.2, 1.1), (0.18, 0.88, 0.58), 165.0, radius=0.45)
        for m in crys_meshes:
            set_material(m, make_painterly_material("JadeCrys", (0.10, 0.62, 0.44), roughness=0.20, emission_rgb=(0.18, 0.92, 0.60), emission_strength=3.8, transmission=0.35))

        # Warm amber sanctuary lanterns flanking center for rich complementary gold-on-jade contrast!
        for lx in (-2.0, 2.0):
            _, lms = import_glb("Fantasy Town Kit", "lantern", loc=(lx, 1.8, 1.2), scale=1.5)
            add_point_light(f"Lantern_{lx}", (lx, 1.6, 1.45), (1.0, 0.68, 0.24), 260.0, radius=0.40)

        add_area_light("SkyBeam", (0.0, 6.2, 6.2), (0.0, 1.2, 0.5), (0.28, 0.82, 0.68), 640.0, size=3.8)
        add_area_light("FrontWarm", (-3.8, -4.4, 4.6), (0.0, 1.0, 0.8), (1.0, 0.82, 0.54), 290.0, size=4.2)

        add_cam((0.0, -5.6, 2.35), (0.0, 2.4, 1.20), lens=34.0)
        im = render_to_pil("act2.png")
        im = ImageEnhance.Color(im).enhance(1.28)
        im = painterly_paper_grade(im, grain_strength=0.040, warm_lift=True, is_transparent=False)
        im = apply_sts2_vignette(im, (10, 18, 14), strength=0.58)
        save_webp(im, "backdrops/bg_sunken_ziggurat.webp", quality=88, rgb_only=True)

    # ACT 3: Obsidian Sanctum — Colossal cathedral throne hall in burnished bronze, crimson-gold eclipse & basalt arches
    def build_act3():
        clear_scene()
        setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.6, exposure=0.72, color_transform="AgX")
        setup_world((0.15, 0.10, 0.09), strength=0.88)
        add_continuous_stone_floor((0.24, 0.18, 0.16), z=-0.01)

        stone_meshes = []
        for x in range(-5, 6):
            for y in range(-4, 4):
                _, ms = import_glb("Modular Cave Kit", "template-floor-detail" if (x + y) % 2 else "template-floor",
                                   loc=(x * 2.0, y * 2.0, 0.0), scale=1.0)
                stone_meshes.extend(ms)
        for x in (-4.8, -2.6, 2.6, 4.8):
            _, ms = import_glb("Castle Kit", "tower-square-arch" if abs(x) < 3 else "tower-square-mid-windows",
                               loc=(x, 4.6, 0.0), scale=1.5)
            stone_meshes.extend(ms)
        _, ms = import_glb("Castle Kit", "gate", loc=(0.0, 5.2, 0.0), scale=1.65)
        stone_meshes.extend(ms)
        for gx in (-5.5, 5.5):
            _, ms = import_glb("Graveyard Kit", "column-large", loc=(gx, 0.4, 0.0), scale=1.55)
            stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "altar-stone", loc=(0.0, 3.6, 0.0), scale=1.45)
        stone_meshes.extend(ms)
        tint_imported_meshes(stone_meshes, (0.44, 0.36, 0.34), roughness_floor=0.66, metallic=0.14, ao_mul=0.65, bump=0.22)

        # Towering golden-crimson eclipsed sun ring suspended behind the sanctum gate!
        bpy.ops.mesh.primitive_torus_add(major_radius=1.55, minor_radius=0.12, location=(0.0, 6.2, 3.4), rotation=(math.radians(90), 0, 0))
        ring = bpy.context.active_object
        set_material(ring, make_painterly_material("EclipseGold", (0.98, 0.72, 0.22), roughness=0.25, metallic=0.85, emission_rgb=(1.0, 0.64, 0.18), emission_strength=6.5))
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1.22, location=(0.0, 6.35, 3.4))
        disc = bpy.context.active_object
        set_material(disc, make_painterly_material("EclipseCore", (0.04, 0.03, 0.03), roughness=0.95))

        for bx in (-2.8, 2.8):
            _, bms = import_glb("Graveyard Kit", "fire-basket", loc=(bx, 2.5, 0.0), scale=1.35)
            tint_imported_meshes(bms, (0.45, 0.34, 0.24), roughness_floor=0.42, metallic=0.72)
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.26, location=(bx, 2.5, 0.96))
            set_material(bpy.context.active_object, make_painterly_material("CrimsonFire", (0.95, 0.24, 0.18), emission_rgb=(1.0, 0.32, 0.14), emission_strength=10.0))
            add_point_light(f"Braz_{bx}", (bx, 2.2, 1.4), (1.0, 0.44, 0.20), 420.0, radius=0.55)

        add_area_light("EclipseBack", (0.0, 7.2, 4.2), (0.0, 1.5, 0.8), (1.0, 0.68, 0.28), 1450.0, size=4.2)
        add_area_light("FrontFill", (-3.5, -4.5, 4.6), (0.0, 1.0, 0.8), (0.94, 0.78, 0.64), 560.0, size=4.6)

        add_cam((0.0, -5.6, 2.35), (0.0, 2.4, 1.25), lens=34.0)
        im = render_to_pil("act3.png")
        im = painterly_paper_grade(im, grain_strength=0.040, warm_lift=True, is_transparent=False)
        im = apply_sts2_vignette(im, (19, 13, 11), strength=0.48)
        save_webp(im, "backdrops/bg_obsidian_sanctum.webp", quality=88, rgb_only=True)

    # COVER KEYART: Dramatic Spire Sanctum Altar with glowing brass-bezel relic gems orbiting a stone spire under a golden eclipse!
    def build_cover():
        clear_scene()
        setup_cycles(1280, 720, transparent=False, samples=34, freestyle=True, line_thick=1.7, exposure=0.72, color_transform="AgX")
        setup_world((0.15, 0.13, 0.10), strength=0.92)
        add_continuous_stone_floor((0.26, 0.21, 0.16), z=-0.01)

        stone_meshes = []
        for x in range(-5, 6):
            for y in range(-4, 5):
                _, ms = import_glb("Modular Dungeon Kit", "template-floor-detail" if (x + y) % 2 == 0 else "template-floor",
                                   loc=(x * 2.0, y * 2.0, 0.0), scale=1.0)
                stone_meshes.extend(ms)
        _, ms = import_glb("Castle Kit", "stairs-stone-square", loc=(0.0, 2.4, 0.0), rot_deg=(0, 0, 180), scale=1.7)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "altar-stone", loc=(0.0, 2.0, 0.55), scale=1.4)
        stone_meshes.extend(ms)
        _, ms = import_glb("Graveyard Kit", "detail-chalice", loc=(0.0, 2.0, 1.48), scale=2.2)
        stone_meshes.extend(ms)
        for tx, ty, sc in [(-4.2, 4.6, 1.55), (4.2, 4.6, 1.55), (-2.3, 5.8, 1.75), (2.3, 5.8, 1.75)]:
            _, ms = import_glb("Castle Kit", "tower-square-top-roof-high" if abs(tx) < 3 else "tower-square-arch", loc=(tx, ty, 0.0), scale=sc)
            stone_meshes.extend(ms)
        for px in (-4.8, 4.8):
            _, ms = import_glb("Graveyard Kit", "column-large", loc=(px, 0.4, 0.0), scale=1.6)
            stone_meshes.extend(ms)
        tint_imported_meshes(stone_meshes, (0.56, 0.50, 0.42), roughness_floor=0.68, metallic=0.10, ao_mul=0.64, bump=0.22)

        # Towering golden-bronze sun-moon astrolabe ring above the altar
        bpy.ops.mesh.primitive_torus_add(major_radius=1.85, minor_radius=0.09, location=(0.0, 3.8, 3.45), rotation=(math.radians(82), 0, 0))
        set_material(bpy.context.active_object, make_painterly_material("AstroGold", (0.94, 0.72, 0.28), roughness=0.28, metallic=0.90, emission_rgb=(1.0, 0.72, 0.26), emission_strength=4.5))
        bpy.ops.mesh.primitive_torus_add(major_radius=1.32, minor_radius=0.06, location=(0.0, 3.8, 3.45), rotation=(math.radians(65), math.radians(24), 0))
        set_material(bpy.context.active_object, make_painterly_material("AstroJade", (0.28, 0.80, 0.64), roughness=0.25, metallic=0.75, emission_rgb=(0.35, 0.94, 0.74), emission_strength=3.6))

        # Float all 6 sculpted 3D gemstones in an altar crescent arc!
        gem_arc = [
            ("diamond",    (0.80, 0.14, 0.16), (1.00, 0.42, 0.22), -2.4, 1.5, 2.35),
            ("hex_shield", (0.14, 0.52, 0.78), (0.48, 0.88, 1.00), -1.5, 1.8, 3.15),
            ("octagon",    (0.14, 0.62, 0.46), (0.44, 0.98, 0.72), -0.55, 1.9, 3.55),
            ("sun_crown",  (0.90, 0.60, 0.12), (1.00, 0.90, 0.45),  0.55, 1.9, 3.55),
            ("crystal",    (0.50, 0.22, 0.74), (0.84, 0.56, 1.00),  1.5, 1.8, 3.15),
            ("chalice",    (0.84, 0.34, 0.46), (1.00, 0.76, 0.82),  2.4, 1.5, 2.35),
        ]
        for idx, (kind, base, glow, gx, gy, gz) in enumerate(gem_arc):
            bm_g, outer = make_faceted_gem_mesh(kind, radius=0.40, height=0.26)
            mg = make_painterly_material(f"CovGem{idx}", base, roughness=0.14, emission_rgb=glow, emission_strength=1.2, transmission=0.42, coat=0.85)
            add_mesh_object(f"CovGem{idx}", bm_g, mg, loc=(gx, gy, gz), rot_deg=(78, 0, -gx * 8))
            bm_b = make_bezel_mesh(outer, scale_out=1.16, scale_in=0.90, z_hi=0.10, z_lo=-0.12)
            mb = make_painterly_material(f"CovBez{idx}", (0.46, 0.34, 0.18), roughness=0.38, metallic=0.85)
            add_mesh_object(f"CovBez{idx}", bm_b, mb, loc=(gx, gy, gz), rot_deg=(78, 0, -gx * 8))
            add_point_light(f"CovGL{idx}", (gx, gy - 0.3, gz), glow, 14.0, radius=0.35)

        for bx in (-2.5, 2.5):
            _, bms = import_glb("Graveyard Kit", "fire-basket", loc=(bx, 1.2, 0.0), scale=1.35)
            tint_imported_meshes(bms, (0.42, 0.34, 0.26), roughness_floor=0.45, metallic=0.7)
            add_point_light(f"CovTorch_{bx}", (bx, 1.0, 1.35), (1.0, 0.64, 0.26), 400.0, radius=0.55)

        add_area_light("CoverBack", (0.0, 6.8, 4.6), (0.0, 1.8, 1.6), (1.0, 0.78, 0.42), 1450.0, size=4.6)
        add_area_light("CoverFill", (-3.5, -4.8, 4.8), (0.0, 1.5, 1.5), (0.68, 0.88, 0.82), 560.0, size=5.0)

        add_cam((0.0, -5.8, 2.35), (0.0, 2.2, 1.85), lens=32.0)
        im = render_to_pil("cover.png")
        im = painterly_paper_grade(im, grain_strength=0.038, warm_lift=True, is_transparent=False)
        im = apply_sts2_vignette(im, (17, 13, 10), strength=0.46)
        save_webp(im, "backdrops/cover_sanctum_keyart.webp", quality=90, rgb_only=True)

    build_act1()
    build_act2()
    build_act3()
    build_cover()


def apply_sts2_vignette(im: Image.Image, edge_rgb=(12, 10, 8), strength=0.58):
    arr = np.array(im.convert("RGB"), dtype=np.float32)
    h, w, _ = arr.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / w - 0.5) * 2.0
    ny = (yy / h - 0.46) * 2.0
    dist = np.sqrt(nx * nx * 0.82 + ny * ny * 1.15)
    vig = np.clip((dist - 0.65) / 0.85, 0.0, 1.0) ** 1.8 * strength
    er = np.array(edge_rgb, dtype=np.float32)[None, None, :]
    out = arr * (1.0 - vig[:, :, None]) + er * vig[:, :, None]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGB")


# ==============================================================================
# 3. 3D HAND-INKED DARK-FANTASY HERO & ENEMY CHARACTERS (CYCLES + FREESTYLE)
# ==============================================================================

def pose_character_parts(all_objs, facing_right=True, pose="ready"):
    """Pose Kenney multi-part articulated characters dynamically for StS2 combat stances."""
    for obj in all_objs:
        n = obj.name.lower()
        if "arm-right" in n:
            if pose == "slash":
                obj.rotation_euler = Euler((math.radians(-58), math.radians(15), math.radians(-22)), "XYZ")
            elif pose == "cast":
                obj.rotation_euler = Euler((math.radians(-92), math.radians(24), math.radians(-10)), "XYZ")
            elif pose == "guard":
                obj.rotation_euler = Euler((math.radians(-42), math.radians(-18), math.radians(15)), "XYZ")
            elif pose == "heavy":
                obj.rotation_euler = Euler((math.radians(-115), math.radians(18), math.radians(-18)), "XYZ")
        elif "arm-left" in n:
            if pose == "slash":
                obj.rotation_euler = Euler((math.radians(32), math.radians(-18), math.radians(24)), "XYZ")
            elif pose == "cast":
                obj.rotation_euler = Euler((math.radians(-48), math.radians(-22), math.radians(18)), "XYZ")
            elif pose == "guard":
                obj.rotation_euler = Euler((math.radians(-68), math.radians(26), math.radians(-14)), "XYZ")
            elif pose == "heavy":
                obj.rotation_euler = Euler((math.radians(-30), math.radians(-25), math.radians(28)), "XYZ")
        elif "head" in n:
            obj.rotation_euler = Euler((math.radians(6), math.radians(0), math.radians(-12 if facing_right else 12)), "XYZ")


def add_sculpted_cape(parent, rgb, loc=(0, 0.16, 0.85), scale=1.0, sway=0.0):
    bm = bmesh.new()
    # Tapered tattered fantasy cloak flowing outward behind the character
    rows = 5
    cols = 4
    verts = []
    for r in range(rows):
        u = r / (rows - 1)
        row_v = []
        w = (0.28 + u * 0.42) * scale
        y = (u * 0.42 + u * u * 0.18) * scale
        z = -u * 0.92 * scale
        for c in range(cols):
            v = (c / (cols - 1) - 0.5) * 2.0
            curve_y = y + (1.0 - v * v) * 0.08 * scale
            jag_z = z - (0.09 * scale if (r == rows - 1 and c in (1, 2)) else 0.0)
            row_v.append(bm.verts.new((v * w + sway * u, curve_y, jag_z)))
        verts.append(row_v)
    for r in range(rows - 1):
        for c in range(cols - 1):
            bm.faces.new([verts[r][c], verts[r][c + 1], verts[r + 1][c + 1], verts[r + 1][c]])
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.03 * scale)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mat = make_painterly_material("CapeMat", rgb, roughness=0.78, metallic=0.02, noise_scale=8.0, bump_strength=0.16)
    obj = add_mesh_object("Cloak", bm, mat, loc=loc, smooth=True)
    obj.parent = parent
    return obj


def add_sculpted_crown_or_hood(parent, kind, rgb, accent_rgb, loc=(0, 0, 1.05), scale=1.0):
    if kind == "spiked_crown":
        bm = bmesh.new()
        n = 8
        r0 = 0.23 * scale
        v_bot = [bm.verts.new((math.cos(i * TAU / n) * r0, math.sin(i * TAU / n) * r0, 0.0)) for i in range(n)]
        v_top = [bm.verts.new((math.cos(i * TAU / n) * r0 * 1.12, math.sin(i * TAU / n) * r0 * 1.12, (0.30 if i % 2 == 0 else 0.11) * scale)) for i in range(n)]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new([v_bot[i], v_bot[j], v_top[j], v_top[i]])
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.035 * scale)
        mat = make_painterly_material("CrownMat", accent_rgb, roughness=0.35, metallic=0.88, bump_strength=0.18)
        o = add_mesh_object("Crown", bm, mat, loc=loc)
        o.parent = parent
    elif kind == "witch_hat":
        bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.44 * scale, radius2=0.03 * scale, depth=0.62 * scale, location=loc)
        o = bpy.context.active_object
        o.rotation_euler = Euler((math.radians(-14), math.radians(10), 0), "XYZ")
        set_material(o, make_painterly_material("HatMat", rgb, roughness=0.75, bump_strength=0.16))
        o.parent = parent
        bpy.ops.mesh.primitive_torus_add(major_radius=0.26 * scale, minor_radius=0.035 * scale, location=(loc[0], loc[1], loc[2] - 0.18 * scale))
        band = bpy.context.active_object
        set_material(band, make_painterly_material("BandMat", accent_rgb, roughness=0.35, metallic=0.82))
        band.parent = parent
    elif kind == "eclipse_halo":
        bpy.ops.mesh.primitive_torus_add(major_radius=0.58 * scale, minor_radius=0.045 * scale, location=(loc[0], loc[1] + 0.18, loc[2] + 0.05), rotation=(math.radians(90), 0, 0))
        halo = bpy.context.active_object
        set_material(halo, make_painterly_material("HaloMat", accent_rgb, roughness=0.28, metallic=0.88, emission_rgb=accent_rgb, emission_strength=3.2))
        halo.parent = parent
        for k in range(8):
            a = k * (math.pi / 4.0)
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.06 * scale, radius2=0.0, depth=0.26 * scale,
                                            location=(loc[0] + math.cos(a) * 0.68 * scale, loc[1] + 0.18, loc[2] + 0.05 + math.sin(a) * 0.68 * scale),
                                            rotation=(0, math.radians(90) - a, 0))
            ray = bpy.context.active_object
            set_material(ray, make_painterly_material(f"Ray{k}", accent_rgb, roughness=0.28, metallic=0.88, emission_rgb=accent_rgb, emission_strength=2.6))
            ray.parent = parent
    elif kind == "horned_helm":
        for side in (-1, 1):
            bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.075 * scale, radius2=0.01 * scale, depth=0.38 * scale,
                                            location=(loc[0] + side * 0.24 * scale, loc[1], loc[2] + 0.10 * scale),
                                            rotation=(math.radians(-16), math.radians(-side * 42), 0))
            h = bpy.context.active_object
            set_material(h, make_painterly_material(f"Horn{side}", accent_rgb, roughness=0.36, metallic=0.78))
            h.parent = parent


TAU = math.pi * 2.0


def render_character_unit(spec):
    """Render a 3D dark-fantasy hero or enemy sprite with Cycles + Freestyle ink lines + dramatic StS2 lighting."""
    clear_scene()
    setup_cycles(640, 640, transparent=True, samples=30, freestyle=True, line_thick=2.6, exposure=0.48, color_transform="Standard")
    setup_world((0.28, 0.25, 0.22), strength=0.88)

    facing_right = spec["facing_right"]
    yaw = 28.0 if facing_right else -28.0
    key_x = -2.6 if facing_right else 2.6
    rim_x = 2.8 if facing_right else -2.8

    # Warm painterly key light + colored supernatural rim light separating silhouette cleanly from dark arenas!
    add_area_light("CharKey", (key_x, -2.8, 3.6), (0, 0, 0.85), (1.0, 0.92, 0.80), 235.0, size=2.6)
    add_area_light("CharRim", (rim_x, 2.2, 2.6), (0, 0, 0.9), spec["rim_rgb"], 210.0, size=2.4)
    add_area_light("CharBounce", (0.0, -2.6, 0.2), (0, 0, 0.7), (0.82, 0.74, 0.64), 68.0, size=3.2)

    root = bpy.data.objects.new("UnitRoot", None)
    bpy.context.collection.objects.link(root)
    root.rotation_euler = Euler((0, 0, math.radians(yaw)), "XYZ")

    if spec["kind"] == "serpent":
        # Sculpted coiled dark-fantasy mythic hydra-serpent with glowing fangs, dorsal crest, & bronze scales!
        mat_scale = make_painterly_material("SerpScale", (0.14, 0.36, 0.28), roughness=0.42, metallic=0.18, noise_scale=16.0, bump_strength=0.28)
        mat_belly = make_painterly_material("SerpBelly", (0.58, 0.46, 0.24), roughness=0.48, metallic=0.35, noise_scale=12.0, bump_strength=0.18)
        mat_venom = make_painterly_material("SerpVenom", (0.42, 0.96, 0.48), roughness=0.18, emission_rgb=(0.40, 1.0, 0.48), emission_strength=4.5)
        mat_fang = make_painterly_material("SerpFang", (0.94, 0.92, 0.82), roughness=0.28)

        # Coiled body spline built from tapered rings
        pts = [
            (0.42, 0.10, 0.18, 0.22), (0.10, 0.38, 0.24, 0.26), (-0.34, 0.22, 0.34, 0.27),
            (-0.40, -0.18, 0.46, 0.28), (0.14, -0.34, 0.58, 0.27), (0.44, -0.02, 0.78, 0.25),
            (0.24, 0.12, 1.06, 0.22), (-0.06, -0.08, 1.32, 0.20), (-0.36, -0.16, 1.46, 0.24),
        ]
        for i in range(len(pts) - 1):
            x0, y0, z0, r0 = pts[i]
            x1, y1, z1, r1 = pts[i + 1]
            p0, p1 = Vector((x0, y0, z0)), Vector((x1, y1, z1))
            mid = (p0 + p1) * 0.5
            vec = p1 - p0
            bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=(r0 + r1) * 0.52, depth=vec.length * 1.18, location=mid)
            seg = bpy.context.active_object
            seg.rotation_euler = vec.to_track_quat("Z", "Y").to_euler()
            set_material(seg, mat_scale if i % 2 == 0 else mat_belly)
            seg.parent = root
            # Dorsal bronze spines
            bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=0.07, radius2=0.0, depth=0.22, location=mid + Vector((0, 0.08, r0 * 0.95)))
            sp = bpy.context.active_object
            set_material(sp, mat_belly)
            sp.parent = root
        # Cobra hood + fanged head facing left (-X)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.34, location=(-0.18, -0.06, 1.36))
        hood = bpy.context.active_object
        hood.scale = Vector((0.72, 1.35, 1.15))
        set_material(hood, mat_scale)
        hood.parent = root
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.27, location=(-0.44, -0.18, 1.46))
        head = bpy.context.active_object
        head.scale = Vector((1.35, 0.85, 0.78))
        set_material(head, mat_scale)
        head.parent = root
        # Glowing emerald eyes + ivory fangs
        for side in (-1, 1):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.065, location=(-0.56, -0.18 + side * 0.14, 1.54))
            eye = bpy.context.active_object
            set_material(eye, mat_venom)
            eye.parent = root
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.042, radius2=0.005, depth=0.22,
                                            location=(-0.68, -0.18 + side * 0.09, 1.30), rotation=(math.radians(175), math.radians(-12), 0))
            f = bpy.context.active_object
            set_material(f, mat_fang)
            f.parent = root
        add_cam((0.0, -3.55, 1.02), (-0.05, 0.0, 0.88), ortho_scale=2.25)
    elif spec["kind"] == "golem":
        # Heavy monolithic obsidian-and-bronze sentinel golem built from Kenney altar/stones + glowing rune core!
        mat_stone = make_painterly_material("GolStone", (0.28, 0.25, 0.23), roughness=0.72, metallic=0.18, noise_scale=12.0, bump_strength=0.30)
        mat_bronze = make_painterly_material("GolBronze", (0.56, 0.42, 0.22), roughness=0.38, metallic=0.84, noise_scale=14.0, bump_strength=0.20)
        mat_rune = make_painterly_material("GolRune", (1.0, 0.68, 0.18), emission_rgb=(1.0, 0.66, 0.16), emission_strength=5.5)

        # Massive blocky torso + armored shoulders + stone fists + glowing rune furnace core
        parts = [
            ("Torso", (0, 0, 0.96), (0.64, 0.42, 0.56), mat_stone),
            ("ChestPlate", (0, -0.18, 1.02), (0.52, 0.14, 0.40), mat_bronze),
            ("Head", (0, -0.04, 1.56), (0.30, 0.28, 0.28), mat_stone),
            ("HelmCrest", (0, -0.02, 1.76), (0.14, 0.34, 0.16), mat_bronze),
            ("ShoulderL", (-0.64, -0.04, 1.32), (0.32, 0.30, 0.28), mat_bronze),
            ("ShoulderR", (0.64, 0.04, 1.30), (0.32, 0.30, 0.28), mat_bronze),
            ("FistL", (-0.72, -0.32, 0.72), (0.28, 0.30, 0.34), mat_stone),
            ("FistR", (0.68, 0.12, 0.76), (0.26, 0.28, 0.32), mat_stone),
            ("LegL", (-0.28, 0.0, 0.30), (0.24, 0.26, 0.36), mat_stone),
            ("LegR", (0.28, 0.04, 0.30), (0.24, 0.26, 0.36), mat_stone),
        ]
        for pname, ploc, psc, pmat in parts:
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=ploc)
            o = bpy.context.active_object
            o.name = pname
            o.scale = Vector(psc)
            bpy.ops.object.modifier_add(type="BEVEL")
            o.modifiers["Bevel"].width = 0.07
            o.modifiers["Bevel"].segments = 2
            set_material(o, pmat)
            o.parent = root
        # Glowing chest rune & visor slit
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.16, location=(0, -0.27, 1.04))
        set_material(bpy.context.active_object, mat_rune)
        bpy.context.active_object.parent = root
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, -0.20, 1.56))
        v = bpy.context.active_object
        v.scale = Vector((0.24, 0.06, 0.065))
        set_material(v, mat_rune)
        v.parent = root
        # Add real Kenney round shield onto front arm
        sh_h, sh_m = import_glb("Mini Dungeon", "shield-round", loc=(-0.78, -0.45, 0.84), rot_deg=(12, 18, -32), scale=1.65, parent=root)
        tint_imported_meshes(sh_m, (0.62, 0.46, 0.24), roughness_floor=0.38, metallic=0.80)
        add_cam((0.0, -3.75, 1.08), (0.0, 0.0, 0.96), ortho_scale=2.38)
    else:
        # Load real Kenney 3D articulated character GLB!
        holder, meshes = import_glb(spec["kit"], spec["glb"], loc=(0, 0, 0), scale=spec.get("scale", 1.35), parent=root)
        all_children = []
        def collect(o):
            all_children.append(o)
            for ch in o.children:
                collect(ch)
        collect(holder)
        pose_character_parts(all_children, facing_right=facing_right, pose=spec.get("pose", "slash"))
        tint_imported_meshes(meshes, spec["tint_rgb"], roughness_floor=0.62, metallic=spec.get("metallic", 0.14), ao_mul=0.58, bump=0.18)

        # Cape / cloak for bold heroic/villainous silhouette
        if spec.get("cape_rgb"):
            add_sculpted_cape(root, spec["cape_rgb"], loc=(0, 0.20, 0.94), scale=spec.get("cape_scale", 1.05), sway=-0.12 if facing_right else 0.12)

        # Distinct headgear (crown, witch hat, eclipse halo, horned helm)
        if spec.get("headgear"):
            add_sculpted_crown_or_hood(root, spec["headgear"], spec["tint_rgb"], spec["accent_rgb"], loc=(0, 0, spec.get("head_z", 1.24)), scale=spec.get("head_scale", 1.0))

        # Sculpted / Kenney weapon props with luminous runes
        wkind = spec.get("weapon")
        wmat = make_painterly_material("WeapMetal", spec["accent_rgb"], roughness=0.28, metallic=0.86, emission_rgb=spec["glow_rgb"], emission_strength=0.75)
        if wkind == "twin_daggers":
            for sx, ly, rz in [(0.36, -0.32, -16), (-0.34, -0.14, 18)]:
                _, wm = import_glb("Mini Dungeon", "weapon-sword", loc=(sx, ly, 0.86), rot_deg=(42, 0, rz), scale=1.18, parent=root)
                for m in wm:
                    set_material(m, wmat)
        elif wkind == "staff":
            bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.04, depth=1.65, location=(0.46, -0.26, 0.92), rotation=(math.radians(14), math.radians(-12), 0))
            st = bpy.context.active_object
            set_material(st, make_painterly_material("StaffWood", (0.34, 0.24, 0.16), roughness=0.72, bump_strength=0.24))
            st.parent = root
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.16, location=(0.64, -0.44, 1.72))
            orb = bpy.context.active_object
            set_material(orb, make_painterly_material("StaffOrb", spec["glow_rgb"], roughness=0.15, emission_rgb=spec["glow_rgb"], emission_strength=5.2))
            orb.parent = root
        elif wkind == "shield_spear":
            _, sm = import_glb("Mini Dungeon", "shield-round", loc=(0.46, -0.36, 0.68), rot_deg=(8, -16, 18), scale=1.55, parent=root)
            tint_imported_meshes(sm, spec["accent_rgb"], roughness_floor=0.35, metallic=0.82)
            _, spm = import_glb("Mini Dungeon", "weapon-spear", loc=(-0.44, -0.14, 0.85), rot_deg=(48, 12, -16), scale=1.55, parent=root)
            for m in spm:
                set_material(m, wmat)
        elif wkind == "greatsword":
            _, gm = import_glb("Mini Dungeon", "weapon-sword", loc=(0.44, -0.26, 0.98), rot_deg=(36, -24, -18), scale=2.15, parent=root)
            for m in gm:
                set_material(m, wmat)
        elif wkind == "halberd_lantern":
            _, hm = import_glb("Mini Dungeon", "weapon-spear", loc=(-0.54, -0.24, 0.96), rot_deg=(28, 18, 16), scale=2.05, parent=root)
            for m in hm:
                set_material(m, wmat)
            _, lm = import_glb("Graveyard Kit", "lantern-candle", loc=(0.56, -0.36, 0.72), scale=1.45, parent=root)
            bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.13, location=(0.56, -0.36, 0.90))
            fl = bpy.context.active_object
            set_material(fl, make_painterly_material("LanternFire", spec["glow_rgb"], emission_rgb=spec["glow_rgb"], emission_strength=6.5))
            fl.parent = root
        elif wkind == "sickle":
            _, km = import_glb("Mini Dungeon", "weapon-sword", loc=(-0.38, -0.28, 0.92), rot_deg=(36, 16, 18), scale=1.35, parent=root)
            for m in km:
                set_material(m, wmat)
        elif wkind == "void_orbs":
            for sx in (-0.58, 0.58):
                bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.17, location=(sx, -0.36, 0.96))
                vo = bpy.context.active_object
                set_material(vo, make_painterly_material(f"VoidOrb{sx}", spec["glow_rgb"], emission_rgb=spec["glow_rgb"], emission_strength=5.8))
                vo.parent = root

        # Glowing eyes for unmistakable StS2 silhouette punch at combat scale!
        eye_mat = make_painterly_material("EyeGlow", spec["glow_rgb"], emission_rgb=spec["glow_rgb"], emission_strength=5.0)
        ez = spec.get("eye_z", 1.06)
        for ex in (-0.09, 0.09):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=0.036, location=(ex, -0.22, ez))
            eo = bpy.context.active_object
            set_material(eo, eye_mat)
            eo.parent = root

        add_cam((0.0, -3.6, 1.02), (0.0, 0.0, spec.get("cam_z", 0.88)), ortho_scale=spec.get("ortho", 2.22))

    im = render_to_pil(spec["fname"] + ".png")
    # Crop tightly to non-empty alpha with balanced 10% padding so units sit crisply grounded at uniform visual scale!
    im = normalize_sprite_framing(im, target_size=384, pad_ratio=0.09)
    im = painterly_paper_grade(im, grain_strength=0.032, warm_lift=True, ink_outline=2, is_transparent=True)
    save_webp(im, f"{spec['folder']}/{spec['fname']}", quality=90)


def normalize_sprite_framing(im: Image.Image, target_size=384, pad_ratio=0.09):
    arr = np.array(im)
    ys, xs = np.where(arr[:, :, 3] > 20)
    if len(xs) == 0:
        return im.resize((target_size, target_size), Image.Resampling.LANCZOS)
    x0, x1 = int(xs.min()), int(xs.max()) + 1
    y0, y1 = int(ys.min()), int(ys.max()) + 1
    crop = im.crop((x0, y0, x1, y1))
    cw, ch = crop.size
    inner = int(target_size * (1.0 - pad_ratio * 2.0))
    scale = min(inner / max(1, cw), inner / max(1, ch))
    nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target_size, target_size), (0, 0, 0, 0))
    # Bottom-aligned with small ground margin so feet sit on the arena shadow cleanly!
    ox = (target_size - nw) // 2
    oy = target_size - int(target_size * pad_ratio) - nh
    canvas.alpha_composite(resized, (ox, max(0, oy)))
    return canvas


def render_all_characters():
    cast = [
        # 4 HEROES (facing right)
        {
            "folder": "portraits", "fname": "hero_nyx_ranger.webp", "kind": "kenney",
            "kit": "Mini Forest", "glb": "character-archer", "facing_right": True, "pose": "slash",
            "tint_rgb": (0.48, 0.34, 0.32), "accent_rgb": (0.86, 0.24, 0.20), "glow_rgb": (1.0, 0.42, 0.22),
            "rim_rgb": (1.0, 0.56, 0.32), "cape_rgb": (0.44, 0.14, 0.14), "weapon": "twin_daggers",
            "scale": 1.48, "eye_z": 1.05, "cam_z": 0.85, "ortho": 2.25
        },
        {
            "folder": "portraits", "fname": "hero_pyre_witch.webp", "kind": "kenney",
            "kit": "Graveyard Kit", "glb": "character-vampire", "facing_right": True, "pose": "cast",
            "tint_rgb": (0.28, 0.46, 0.40), "accent_rgb": (0.78, 0.62, 0.28), "glow_rgb": (0.34, 0.98, 0.72),
            "rim_rgb": (0.40, 0.94, 0.72), "cape_rgb": (0.16, 0.30, 0.26), "headgear": "witch_hat",
            "weapon": "staff", "scale": 1.42, "head_z": 1.38, "eye_z": 1.02, "cam_z": 0.95, "ortho": 2.38
        },
        {
            "folder": "portraits", "fname": "hero_moon_warden.webp", "kind": "kenney",
            "kit": "Mini Arena", "glb": "character-soldier", "facing_right": True, "pose": "guard",
            "tint_rgb": (0.44, 0.54, 0.66), "accent_rgb": (0.72, 0.78, 0.88), "glow_rgb": (0.48, 0.86, 1.00),
            "rim_rgb": (0.56, 0.84, 1.00), "cape_rgb": (0.18, 0.28, 0.42), "weapon": "shield_spear",
            "metallic": 0.42, "scale": 1.48, "eye_z": 1.05, "cam_z": 0.86, "ortho": 2.28
        },
        {
            "folder": "portraits", "fname": "hero_solar_berserker.webp", "kind": "kenney",
            "kit": "Mini Dungeon", "glb": "character-human", "facing_right": True, "pose": "heavy",
            "tint_rgb": (0.64, 0.42, 0.26), "accent_rgb": (0.94, 0.68, 0.22), "glow_rgb": (1.00, 0.78, 0.26),
            "rim_rgb": (1.00, 0.76, 0.32), "cape_rgb": (0.54, 0.22, 0.12), "headgear": "horned_helm",
            "weapon": "greatsword", "metallic": 0.35, "scale": 1.48, "head_z": 1.18, "eye_z": 1.04, "cam_z": 0.94, "ortho": 2.45
        },
        # 5 ENEMIES & BOSSES (facing left)
        {
            "folder": "enemies", "fname": "enemy_ash_shade.webp", "kind": "kenney",
            "kit": "Graveyard Kit", "glb": "character-ghost", "facing_right": False, "pose": "slash",
            "tint_rgb": (0.36, 0.46, 0.44), "accent_rgb": (0.54, 0.78, 0.68), "glow_rgb": (0.38, 0.98, 0.72),
            "rim_rgb": (0.44, 0.92, 0.74), "cape_rgb": (0.16, 0.22, 0.22), "weapon": "sickle",
            "scale": 1.48, "eye_z": 1.04, "cam_z": 0.86, "ortho": 2.26
        },
        {
            "folder": "enemies", "fname": "enemy_obsidian_golem.webp", "kind": "golem",
            "facing_right": False, "rim_rgb": (1.0, 0.72, 0.30)
        },
        {
            "folder": "enemies", "fname": "enemy_venom_serpent.webp", "kind": "serpent",
            "facing_right": False, "rim_rgb": (0.52, 0.96, 0.48)
        },
        {
            "folder": "enemies", "fname": "boss_bone_warden.webp", "kind": "kenney",
            "kit": "Graveyard Kit", "glb": "character-skeleton", "facing_right": False, "pose": "heavy",
            "tint_rgb": (0.76, 0.70, 0.58), "accent_rgb": (0.78, 0.54, 0.24), "glow_rgb": (1.00, 0.30, 0.20),
            "rim_rgb": (1.00, 0.42, 0.24), "cape_rgb": (0.46, 0.12, 0.12), "headgear": "spiked_crown",
            "weapon": "halberd_lantern", "scale": 1.56, "head_z": 1.24, "head_scale": 1.12, "eye_z": 1.08, "cam_z": 0.96, "ortho": 2.52
        },
        {
            "folder": "enemies", "fname": "boss_eclipse_archon.webp", "kind": "kenney",
            "kit": "Graveyard Kit", "glb": "character-keeper", "facing_right": False, "pose": "cast",
            "tint_rgb": (0.42, 0.34, 0.46), "accent_rgb": (0.94, 0.72, 0.26), "glow_rgb": (0.88, 0.52, 1.00),
            "rim_rgb": (1.00, 0.76, 0.34), "cape_rgb": (0.24, 0.14, 0.28), "headgear": "eclipse_halo",
            "weapon": "void_orbs", "scale": 1.56, "head_z": 1.26, "head_scale": 1.25, "eye_z": 1.08, "cam_z": 1.02, "ortho": 2.68
        },
    ]
    for spec in cast:
        render_character_unit(spec)


# ==============================================================================
# 4. HAND-INKED ETCHED BRASS UI ICONS (FROM CC0 KENNEY BOARD GAME ICONS & CARTOGRAPHY)
# ==============================================================================

def render_sts2_icons():
    """Craft 14 StS2 antique-brass & hand-inked UI icons with 14% safe padding so zero glyphs clip against edges."""
    mapping = [
        ("icon_sword.webp",   KENNEY_ICONS / "sword.png",           (238, 228, 210), (160, 138, 106)),
        ("icon_sanctum.webp", KENNEY_ICONS / "structure_tower.png", (224, 180, 96),  (138, 96, 44)),
        ("icon_crown.webp",   KENNEY_ICONS / "crown_a.png",         (242, 192, 80),  (152, 100, 34)),
        ("icon_shard.webp",   KENNEY_ICONS / "suit_diamonds.png",   (240, 202, 112), (148, 104, 46)),
        ("icon_gold.webp",    KENNEY_ICONS / "award.png",           (246, 194, 78),  (162, 108, 30)),
        ("icon_heart.webp",   KENNEY_ICONS / "suit_hearts.png",     (222, 68, 66),   (132, 30, 32)),
        ("icon_shield.webp",  KENNEY_ICONS / "shield.png",          (106, 188, 220), (46, 96, 128)),
        ("icon_skull.webp",   KENNEY_ICONS / "skull.png",           (234, 224, 202), (142, 130, 108)),
        ("icon_flame.webp",   KENNEY_ICONS / "campfire.png",        (244, 150, 62),  (172, 70, 26)),
        ("icon_oracle.webp",  KENNEY_ICONS / "book_open.png",       (190, 148, 226), (108, 76, 146)),
        ("icon_bolt.webp",    KENNEY_ICONS / "fire.png",            (224, 172, 246), (128, 78, 168)),
        ("icon_star.webp",    KENNEY_GAME_ICONS / "star.png",       (246, 204, 96),  (168, 116, 36)),
        ("icon_check.webp",   KENNEY_GAME_ICONS / "checkmark.png",  (106, 214, 172), (46, 124, 96)),
        ("icon_dice.webp",    KENNEY_ICONS / "dice_detailed.png",   (238, 218, 172), (148, 120, 74)),
    ]
    for out_name, src_path, top_rgb, bot_rgb in mapping:
        raw = Image.open(src_path).convert("RGBA")
        # Tight-crop source glyph and center inside a 128x128 canvas with 15% safe margin so ink outline NEVER clips!
        rarr = np.array(raw)
        ys, xs = np.where(rarr[:, :, 3] > 20)
        if len(xs) > 0:
            raw = raw.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))
        cw, ch = raw.size
        inner = 92
        sc = min(inner / max(1, cw), inner / max(1, ch))
        nw, nh = max(1, int(round(cw * sc))), max(1, int(round(ch * sc)))
        resized = raw.resize((nw, nh), Image.Resampling.LANCZOS)
        src = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        src.alpha_composite(resized, ((128 - nw) // 2, (128 - nh) // 2))

        arr = np.array(src, dtype=np.float32)
        h, w = arr.shape[:2]
        yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
        grad = (np.array(top_rgb, dtype=np.float32) * (1.0 - yy[:, :, None]) +
                np.array(bot_rgb, dtype=np.float32) * yy[:, :, None])
        src_lum = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
        shaded = np.clip(grad * (0.45 + 0.65 * src_lum[:, :, None]), 0, 255)
        colored = np.zeros((h, w, 4), dtype=np.uint8)
        colored[:, :, :3] = shaded.astype(np.uint8)
        colored[:, :, 3] = arr[:, :, 3].astype(np.uint8)
        im = Image.fromarray(colored, "RGBA")
        im = painterly_paper_grade(im, grain_strength=0.02, warm_lift=False, ink_outline=3, is_transparent=True)
        out = im.resize((64, 64), Image.Resampling.LANCZOS)
        save_webp(out, f"icons/{out_name}", quality=92)


# ==============================================================================
# 5. STS2 HAND-STAINED PARCHMENT MAP, ORNATE 9-SLICE FRAMES & CARVED STONE BOARD
# ==============================================================================

def make_fbm_noise(w, h, seed=42, octaves=(4, 10, 24, 64)):
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    weight_sum = 0.0
    for idx, div in enumerate(octaves):
        gw, gh = max(3, w // div), max(3, h // div)
        grid = rng.uniform(0.0, 1.0, (gh, gw)).astype(np.float32)
        up = np.array(Image.fromarray((grid * 255).astype(np.uint8), "L").resize((w, h), Image.Resampling.BICUBIC), dtype=np.float32) / 255.0
        wt = 1.0 / (1.0 + idx * 0.65)
        acc += up * wt
        weight_sum += wt
    return acc / max(1e-5, weight_sum)


def recompose_9slice_border(b_im: Image.Image, src_c: int, dst_c: int, size: int = 128) -> Image.Image:
    """Recompose a 96x96 Kenney Fantasy UI Border into exact `dst_c` corners inside `size x size` so 44px buttons NEVER cross/invert corners!"""
    sw, sh = b_im.size
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    mid_dst = size - 2 * dst_c
    # 4 corners
    out.paste(b_im.crop((0, 0, src_c, src_c)).resize((dst_c, dst_c), Image.Resampling.LANCZOS), (0, 0))
    out.paste(b_im.crop((sw - src_c, 0, sw, src_c)).resize((dst_c, dst_c), Image.Resampling.LANCZOS), (size - dst_c, 0))
    out.paste(b_im.crop((0, sh - src_c, src_c, sh)).resize((dst_c, dst_c), Image.Resampling.LANCZOS), (0, size - dst_c))
    out.paste(b_im.crop((sw - src_c, sh - src_c, sw, sh)).resize((dst_c, dst_c), Image.Resampling.LANCZOS), (size - dst_c, size - dst_c))
    # 4 straight edges
    out.paste(b_im.crop((src_c, 0, sw - src_c, src_c)).resize((mid_dst, dst_c), Image.Resampling.LANCZOS), (dst_c, 0))
    out.paste(b_im.crop((src_c, sh - src_c, sw - src_c, sh)).resize((mid_dst, dst_c), Image.Resampling.LANCZOS), (dst_c, size - dst_c))
    out.paste(b_im.crop((0, src_c, src_c, sh - src_c)).resize((dst_c, mid_dst), Image.Resampling.LANCZOS), (0, dst_c))
    out.paste(b_im.crop((sw - src_c, src_c, sw, sh - src_c)).resize((dst_c, mid_dst), Image.Resampling.LANCZOS), (size - dst_c, dst_c))
    return out


def build_9slice_panel(border_idx, fill_top, fill_bot, border_hi, border_lo, out_name, size=128, stain_seed=11, src_corner=24, dst_corner=20):
    """Compose a watertight painterly 9-slice UI panel with exact `dst_corner` margins & ZERO transparent moat gaps!"""
    fbm = make_fbm_noise(size, size, seed=stain_seed, octaves=(4, 12, 28))
    yy = np.linspace(0.0, 1.0, size, dtype=np.float32)[:, None]
    base = (np.array(fill_top, dtype=np.float32) * (1.0 - yy[:, :, None]) +
            np.array(fill_bot, dtype=np.float32) * yy[:, :, None])
    # Organic brush/stone/parchment mottling
    base = np.clip(base + (fbm[:, :, None] - 0.5) * 24.0, 0, 255)
    # Subtle inner inset bevel shadow near edges
    edge_x = np.minimum(np.arange(size), size - 1 - np.arange(size))[None, :]
    edge_y = np.minimum(np.arange(size), size - 1 - np.arange(size))[:, None]
    edge_d = np.minimum(edge_x, edge_y).astype(np.float32)
    inset_shade = np.clip((edge_d - 4.0) / 14.0, 0.0, 1.0)
    base *= (0.76 + 0.24 * inset_shade[:, :, None])

    # Top inner warm specular sheen line
    top_hl = np.clip(1.0 - np.abs(edge_y - 9.0) / 3.0, 0.0, 1.0) * (edge_x > 10)
    base = np.clip(base + top_hl[:, :, None] * 18.0, 0, 255)

    panel = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fill_im = Image.fromarray(base.astype(np.uint8), "RGB").convert("RGBA")
    # Fill solidly inside the outer hull of the border (flood-fill exterior only -> ZERO internal transparent moat!)
    bdr_path = KENNEY_UI / "Border" / f"panel-border-{border_idx:03d}.png"
    if bdr_path.exists():
        raw_b = Image.open(bdr_path).convert("RGBA")
        b_im = recompose_9slice_border(raw_b, src_corner, dst_corner, size)
        ba = np.array(b_im, dtype=np.float32)[:, :, 3]
        # Compute watertight interior mask by flood-filling from outside (0,0) stopped by the outer border stroke
        blocked = ba > 30
        outside = np.zeros((size, size), dtype=bool)
        stack = []
        for x in range(size):
            for y in (0, size - 1):
                if not blocked[y, x] and not outside[y, x]:
                    outside[y, x] = True
                    stack.append((y, x))
        for y in range(size):
            for x in (0, size - 1):
                if not blocked[y, x] and not outside[y, x]:
                    outside[y, x] = True
                    stack.append((y, x))
        while stack:
            cy, cx = stack.pop()
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < size and 0 <= nx < size and not outside[ny, nx] and not blocked[ny, nx]:
                    outside[ny, nx] = True
                    stack.append((ny, nx))
        inside_alpha = np.where(outside, 0, 255).astype(np.uint8)
        fill_im.putalpha(Image.fromarray(inside_alpha, "L"))
        panel.alpha_composite(fill_im)

        bgrad = (np.array(border_hi, dtype=np.float32) * (1.0 - yy[:, :, None]) +
                 np.array(border_lo, dtype=np.float32) * yy[:, :, None])
        bgrad = np.clip(bgrad + (fbm[:, :, None] - 0.5) * 18.0, 0, 255)
        b_col = np.zeros((size, size, 4), dtype=np.uint8)
        b_col[:, :, :3] = bgrad.astype(np.uint8)
        b_col[:, :, 3] = ba.astype(np.uint8)
        b_layer = Image.fromarray(b_col, "RGBA")
        b_ink = Image.new("RGBA", (size, size), (14, 10, 8, 255))
        b_ink.putalpha(b_layer.split()[3].filter(ImageFilter.MaxFilter(3)))
        panel.alpha_composite(b_ink)
        panel.alpha_composite(b_layer)
    else:
        panel.alpha_composite(fill_im)

    save_webp(panel, f"ui/{out_name}", quality=92)


def render_sts2_ui_chrome():
    """Generate Slay-the-Spire-2 style aged parchment map, ornate 9-slice stone/iron/parchment panels, dividers & carved board well."""
    # 1. Authentic Slay the Spire 2 Hand-Stained Aged Cartography Parchment (960x1280) with subtle compass & mountain watermarks!
    W, H = 960, 1280
    fbm = make_fbm_noise(W, H, seed=707, octaves=(4, 12, 32, 96))
    fine = make_fbm_noise(W, H, seed=909, octaves=(2, 6))
    # Warm aged calfskin vellum base (#d8c69c -> #b89f72) with darkened scorched edges!
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    nx = (xx / W - 0.5) * 2.0
    ny = (yy / H - 0.5) * 2.0
    edge_x = np.abs(nx)
    edge_y = np.abs(ny)
    burn = np.clip((np.maximum(edge_x * 1.06, edge_y * 0.96) - 0.68) / 0.36, 0.0, 1.0) ** 1.65

    parch = np.zeros((H, W, 3), dtype=np.float32)
    parch[:, :, 0] = 216.0 + (fbm - 0.5) * 44.0 + (fine - 0.5) * 14.0
    parch[:, :, 1] = 196.0 + (fbm - 0.5) * 42.0 + (fine - 0.5) * 12.0
    parch[:, :, 2] = 152.0 + (fbm - 0.5) * 38.0 + (fine - 0.5) * 10.0
    # Darken outer margins into smoky burned-edge leather/sepia like the StS2 scroll!
    burn_col = np.array([62.0, 44.0, 28.0], dtype=np.float32)[None, None, :]
    parch = parch * (1.0 - burn[:, :, None] * 0.78) + burn_col * (burn[:, :, None] * 0.78)
    parch_im = Image.fromarray(np.clip(parch, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # Subtle sepia cartography watermarks (compass rose, distant peaks, ruined spire, trees) from CC0 Kenney Cartography Pack!
    watermarks = [
        ("compass.png",       (W - 140, H - 150), 118, 0.24),
        ("rocksMountain.png", (76, 170),          128, 0.16),
        ("rocksMountain.png", (W - 190, 240),     124, 0.15),
        ("castleTall.png",    (W // 2 - 58, 34),  116, 0.18),
        ("treePines.png",     (58, 560),          94,  0.14),
        ("treePines.png",     (W - 152, 680),     96,  0.14),
        ("runis.png",         (62, 920),          104, 0.16),
        ("towerWatch.png",    (W - 156, 940),     92,  0.15),
    ]
    for cname, pos, sz, alpha_mul in watermarks:
        cp = KENNEY_CARTO / cname
        if cp.exists():
            ci = Image.open(cp).convert("RGBA").resize((sz, sz), Image.Resampling.LANCZOS)
            carr = np.array(ci, dtype=np.float32)
            # Tint into faded sepia ink
            lum = (0.299 * carr[:, :, 0] + 0.587 * carr[:, :, 1] + 0.114 * carr[:, :, 2]) / 255.0
            ink_strength = (1.0 - lum) * (carr[:, :, 3] / 255.0)
            sepia = np.zeros_like(carr)
            sepia[:, :, 0] = 74.0
            sepia[:, :, 1] = 52.0
            sepia[:, :, 2] = 32.0
            sepia[:, :, 3] = np.clip(ink_strength * 255.0 * alpha_mul, 0, 255)
            parch_im.alpha_composite(Image.fromarray(sepia.astype(np.uint8), "RGBA"), pos)

    # Subtle hand-drawn double sepia ink scroll border inside margins
    d = ImageDraw.Draw(parch_im)
    d.rectangle([18, 18, W - 19, H - 19], outline=(82, 58, 34, 130), width=3)
    d.rectangle([26, 26, W - 27, H - 27], outline=(98, 72, 42, 85), width=1)
    save_webp(parch_im, "ui/parchment_map.webp", quality=86, rgb_only=True)

    # 2. Ornate 9-Slice UI Panels & Buttons (Weathered Iron-Stone, Warm Brass, Aged Parchment, Burnished Crimson CTA)
    # Using verified Kenney Fantasy UI Border silhouettes:
    # - 027: ornate corner-flourish Gothic frame (modals, hero portrait, primary cards)
    # - 010: riveted iron-stone stepped corners (drawers, secondary cards)
    # - 007: clean double-notched fantasy button border (buttons & pills)
    # - 001: crisp corner-bracket stone plaque (compact bars & tooltips)
    # Exact recomposed corner widths: 28px ornate/parchment, 20px stone card, 18px buttons (18*2=36px < 44px -> ZERO crossover!)
    build_9slice_panel(27, (44, 38, 34), (24, 20, 18), (222, 182, 108), (132, 94, 46), "panel_ornate_9slice.webp", stain_seed=21, src_corner=28, dst_corner=28)
    build_9slice_panel(10, (36, 33, 30), (20, 18, 16), (168, 142, 98),  (88, 74, 54),  "panel_stone_9slice.webp",  stain_seed=31, src_corner=20, dst_corner=20)
    build_9slice_panel(27, (224, 208, 174), (190, 168, 128), (118, 86, 48), (64, 44, 24), "panel_parchment_9slice.webp", stain_seed=41, src_corner=28, dst_corner=26)
    build_9slice_panel(7,  (154, 42, 36), (92, 20, 18), (236, 188, 108), (146, 94, 40), "btn_primary_9slice.webp", stain_seed=51, src_corner=24, dst_corner=18)
    build_9slice_panel(7,  (56, 48, 42), (32, 27, 24), (176, 148, 104), (96, 80, 58),  "btn_secondary_9slice.webp", stain_seed=61, src_corner=24, dst_corner=18)
    build_9slice_panel(7,  (176, 124, 36), (108, 70, 18), (248, 218, 134), (154, 104, 34), "btn_gold_9slice.webp", stain_seed=71, src_corner=24, dst_corner=18)

    # 3. Brass Ornamental Divider from Kenney Fantasy UI Borders
    div_src = Image.open(KENNEY_UI / "Divider Fade" / "divider-fade-003.png").convert("RGBA")
    darr = np.array(div_src, dtype=np.float32)
    out_div = np.zeros_like(darr)
    out_div[:, :, 0] = 208.0
    out_div[:, :, 1] = 166.0
    out_div[:, :, 2] = 94.0
    out_div[:, :, 3] = darr[:, :, 3]
    save_webp(Image.fromarray(out_div.astype(np.uint8), "RGBA"), "ui/divider_brass.webp", quality=92)

    # 4. Carved Weathered Basalt Stone Altar Masonry Texture for the 8x8 Board & Widescreen Altar Table!
    BS = 512
    bfbm = make_fbm_noise(BS, BS, seed=303, octaves=(4, 14, 36))
    bfine = make_fbm_noise(BS, BS, seed=404, octaves=(2, 8))
    bmicro = make_fbm_noise(BS, BS, seed=505, octaves=(1, 4))
    stone = np.zeros((BS, BS, 3), dtype=np.float32)
    # Warm textured weathered iron-basalt masonry with organic chisel grain (kills flat-area reading!)
    grain = (bfbm - 0.5) * 38.0 + (bfine - 0.5) * 20.0 + (bmicro - 0.5) * 11.0
    stone[:, :, 0] = 44.0 + grain
    stone[:, :, 1] = 39.0 + grain * 0.92
    stone[:, :, 2] = 33.0 + grain * 0.80
    stone_im = Image.fromarray(np.clip(stone, 0, 255).astype(np.uint8), "RGB")
    sd = ImageDraw.Draw(stone_im)
    # Subtle hand-chiseled ashlar stone block mortar seams & highlight lips
    for row_i, sy in enumerate(range(0, BS, 64)):
        sd.line([(0, sy), (BS, sy)], fill=(20, 17, 14), width=2)
        sd.line([(0, sy + 2), (BS, sy + 2)], fill=(58, 50, 41), width=1)
        x_off = (row_i % 2) * 64
        for sx in range(x_off, BS, 128):
            sd.line([(sx, sy), (sx, min(BS - 1, sy + 64))], fill=(20, 17, 14), width=2)
            sd.line([(sx + 2, sy + 2), (sx + 2, min(BS - 1, sy + 63))], fill=(56, 48, 39), width=1)
    save_webp(stone_im, "ui/board_stone_well.webp", quality=88, rgb_only=True)


if __name__ == "__main__":
    only = set()
    if "--" in sys.argv:
        extra = sys.argv[sys.argv.index("--") + 1:]
        only = set(extra)
    print(f"=== Rendering Slay-the-Spire-2 Dark-Fantasy Asset Suite (only={only or 'ALL'}) ===")
    if not only or "gems" in only:
        render_sts2_gems()
    if not only or "chars" in only:
        render_all_characters()
    if not only or "backdrops" in only:
        render_sts2_backdrops()
    if not only or "icons" in only:
        render_sts2_icons()
    if not only or "ui" in only:
        render_sts2_ui_chrome()
    print("=== All StS2 Sanctum assets rendered cleanly! ===")
