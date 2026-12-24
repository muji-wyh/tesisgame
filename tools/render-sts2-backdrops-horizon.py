"""Re-render the 3 Sanctum Act backdrops with the wall-to-floor horizon aligned near Y=45%-47%
(just behind the combatants' feet at Y=50.3%), leaving a broad, continuous, torchlit dungeon floor
across the entire lower half (Y=46%-100%) so Hero & Enemies stand solidly grounded on the floor
and the 8x8 rune board sits naturally in the foreground.

Runs under Blender 5.3 Cycles + Freestyle, reusing helpers from render-sts2-sanctum-art.py.
"""

import importlib.util
import math
import pathlib
import sys
import bpy
from PIL import ImageEnhance

SCRIPT_DIR = pathlib.Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("sts2_art", SCRIPT_DIR / "render-sts2-sanctum-art.py")
art = importlib.util.module_from_spec(spec)
spec.loader.exec_module(art)


def build_act1():
    """Act 1: Ashen Threshold — Weathered Iron-Stone Crypt Hall.
    Wall-floor junction at y=4.6 projects to ~45.5% screen Y; open stone floor spans Y=46%..100%!"""
    art.clear_scene()
    art.setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.55, exposure=0.66, color_transform="AgX")
    art.setup_world((0.12, 0.11, 0.09), strength=0.82)
    art.add_continuous_stone_floor((0.23, 0.18, 0.14), z=-0.015)

    # Broad walkable stone dungeon floor from foreground y=-6 to rear wall y=6 (zero holes!)
    stone_meshes = []
    for x in range(-6, 7):
        for y in range(-4, 5):
            _, ms = art.import_glb(
                "Modular Dungeon Kit",
                "template-floor-detail" if (x + y) % 2 == 0 else "template-floor",
                loc=(x * 2.0, y * 2.0, 0.0), scale=1.02
            )
            stone_meshes.extend(ms)

    # Rear fortified crypt wall & barred iron gate strictly along y=4.6..5.2 (horizon ~45.5% Y!)
    for x in (-5, -4, -3, -2, 2, 3, 4, 5):
        _, ms = art.import_glb(
            "Modular Dungeon Kit",
            "template-wall-detail-a" if abs(x) == 2 else "template-wall",
            loc=(x * 2.0, 4.7, 0.0), rot_deg=(0, 0, 180), scale=1.22
        )
        stone_meshes.extend(ms)
    _, ms = art.import_glb("Modular Dungeon Kit", "gate-metal-bars", loc=(0.0, 4.85, 0.0), rot_deg=(0, 0, 180), scale=1.55)
    stone_meshes.extend(ms)

    # Flanking crypts, columns & gravestones pushed strictly to the rear wall line (y >= 3.9) so battle floor is open!
    _, ms = art.import_glb("Graveyard Kit", "crypt-large", loc=(-5.8, 4.1, 0.0), rot_deg=(0, 0, -18), scale=1.30)
    stone_meshes.extend(ms)
    _, ms = art.import_glb("Graveyard Kit", "crypt-a", loc=(5.8, 4.1, 0.0), rot_deg=(0, 0, 20), scale=1.30)
    stone_meshes.extend(ms)
    for px in (-6.6, -3.2, 3.2, 6.6):
        _, ms = art.import_glb("Graveyard Kit", "column-large", loc=(px, 4.2, 0.0), scale=1.40)
        stone_meshes.extend(ms)
    _, ms = art.import_glb("Graveyard Kit", "altar-stone", loc=(0.0, 4.2, 0.0), scale=1.18)
    stone_meshes.extend(ms)
    for gx, gy, gr in [(-4.4, 3.95, 12), (4.5, 3.95, -14), (-2.1, 4.35, 8), (2.2, 4.35, -10)]:
        _, ms = art.import_glb(
            "Graveyard Kit",
            "gravestone-cross" if gx < 0 else "gravestone-bevel",
            loc=(gx, gy, 0.0), rot_deg=(0, 0, gr), scale=1.12
        )
        stone_meshes.extend(ms)

    # Far outer-edge foreground ruins (|x| >= 6.8) to frame widescreen corners without touching character zones!
    _, ms = art.import_glb("Graveyard Kit", "pillar-obelisk", loc=(-7.4, 0.8, 0.0), rot_deg=(0, 0, 14), scale=1.22)
    stone_meshes.extend(ms)
    _, ms = art.import_glb("Graveyard Kit", "pillar-obelisk", loc=(7.4, 0.9, 0.0), rot_deg=(0, 0, -16), scale=1.22)
    stone_meshes.extend(ms)

    art.tint_imported_meshes(stone_meshes, (0.56, 0.50, 0.42), roughness_floor=0.74, metallic=0.06, ao_mul=0.68, bump=0.22)

    # Warm amber wall-flanking iron braziers (subtle warm embers, NO giant white floating spheres!)
    brazier_meshes = []
    for bx, by in [(-2.6, 4.05), (2.6, 4.05), (-5.2, 3.6), (5.2, 3.6)]:
        _, ms = art.import_glb("Graveyard Kit", "fire-basket", loc=(bx, by, 0.0), scale=1.18)
        brazier_meshes.extend(ms)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.14, location=(bx, by, 0.82))
        ember = bpy.context.active_object
        art.set_material(ember, art.make_painterly_material(f"Ember_{bx}", (1.0, 0.45, 0.10), emission_rgb=(1.0, 0.42, 0.08), emission_strength=4.2))
        art.add_point_light(f"Torch_{bx}", (bx, by - 0.35, 1.45), (1.0, 0.62, 0.24), 380.0, radius=0.65)
    art.tint_imported_meshes(brazier_meshes, (0.36, 0.32, 0.28), roughness_floor=0.52, metallic=0.65, ao_mul=0.60, bump=0.18)

    # Soft pools of warm torchlight illuminating the open battle floor where Hero & Enemies stand
    art.add_area_light("GateMoon", (0.0, 7.6, 4.2), (0.0, 1.4, 0.4), (0.48, 0.78, 0.74), 1300.0, size=4.0)
    art.add_area_light("FloorKeyL", (-3.2, -2.5, 4.8), (-1.2, 1.6, 0.0), (1.0, 0.82, 0.56), 540.0, size=4.6)
    art.add_area_light("FloorKeyR", (3.2, -2.5, 4.8), (1.6, 1.6, 0.0), (0.96, 0.78, 0.54), 520.0, size=4.6)

    # Calibrated 3/4 StS2 camera: rear wall base (y=4.7, z=0) projects to ~37.5% screen height
    # so combatants standing at the raised ~44-46% ground line sit solidly ON the open dungeon floor
    # across both 16:10 desktop and wider 2.1:1 ultrawide browser aspect ratios!
    art.add_cam((0.0, -5.8, 3.65), (0.0, 1.0, 0.22), lens=32.0)
    im = art.render_to_pil("act1_horizon.png")
    im = art.painterly_paper_grade(im, grain_strength=0.038, warm_lift=True, is_transparent=False)
    im = art.apply_sts2_vignette(im, (16, 12, 9), strength=0.46)
    art.save_webp(im, "backdrops/bg_ashen_threshold.webp", quality=88, rgb_only=True)


def build_act2():
    """Act 2: Sunken Ziggurat — Shadowed Emerald-Moss Ruined Temple with wall-floor junction at ~45.5% Y."""
    art.clear_scene()
    art.setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.55, exposure=0.28, color_transform="AgX")
    art.setup_world((0.04, 0.09, 0.08), strength=0.55)
    art.add_continuous_stone_floor((0.15, 0.23, 0.19), z=-0.015)

    stone_meshes = []
    for x in range(-6, 7):
        for y in range(-4, 5):
            _, ms = art.import_glb(
                "Retro Fantasy Kit",
                "floor-flat" if (x + y) % 2 else "floor",
                loc=(x * 2.0, y * 2.0, 0.0), scale=1.06
            )
            stone_meshes.extend(ms)

    # Temple colonnade, stairs & towers along rear horizon (y=4.5..5.6)
    for x in (-5.2, -2.6, 2.6, 5.2):
        _, ms = art.import_glb(
            "Retro Fantasy Kit",
            "column-damaged" if abs(x) > 3.5 else "column",
            loc=(x, 4.5, 0.0), scale=1.60
        )
        stone_meshes.extend(ms)
    _, ms = art.import_glb("Castle Kit", "stairs-stone", loc=(0.0, 4.8, 0.0), rot_deg=(0, 0, 180), scale=1.65)
    stone_meshes.extend(ms)
    _, ms = art.import_glb("Castle Kit", "tower-hexagon-base", loc=(-5.6, 5.4, 0.0), scale=1.50)
    stone_meshes.extend(ms)
    _, ms = art.import_glb("Castle Kit", "tower-hexagon-base", loc=(5.6, 5.4, 0.0), scale=1.50)
    stone_meshes.extend(ms)
    _, ms = art.import_glb("Nature Kit", "statue_obelisk", loc=(0.0, 5.8, 0.6), scale=2.3)
    stone_meshes.extend(ms)
    for rx, ry in [(-7.2, 1.4), (7.2, 1.5), (-3.8, 4.7), (3.8, 4.7)]:
        _, ms = art.import_glb("Nature Kit", "statue_columnDamaged", loc=(rx, ry, 0.0), scale=1.8)
        stone_meshes.extend(ms)
    art.tint_imported_meshes(stone_meshes, (0.28, 0.42, 0.36), roughness_floor=0.72, metallic=0.06, ao_mul=0.72, bump=0.24)

    # Glowing jade crystals tucked neatly along the rear temple wall (y >= 4.0)
    crys_meshes = []
    for cx, cy, sc in [(-3.6, 4.1, 1.25), (3.6, 4.1, 1.30), (-1.7, 4.6, 1.1), (1.7, 4.6, 1.1)]:
        _, ms = art.import_glb("Tower Defense Kit", "detail-crystal-large", loc=(cx, cy, 0.0), rot_deg=(0, 0, cx * 20), scale=sc)
        crys_meshes.extend(ms)
        art.add_point_light(f"Crys_{cx}", (cx, cy - 0.3, 1.2), (0.18, 0.88, 0.58), 185.0, radius=0.50)
    for m in crys_meshes:
        art.set_material(m, art.make_painterly_material("JadeCrys", (0.10, 0.62, 0.44), roughness=0.20, emission_rgb=(0.18, 0.92, 0.60), emission_strength=3.6, transmission=0.35))

    for lx in (-2.4, 2.4):
        art.import_glb("Fantasy Town Kit", "lantern", loc=(lx, 4.0, 1.35), scale=1.45)
        art.add_point_light(f"Lantern_{lx}", (lx, 3.6, 1.55), (1.0, 0.68, 0.24), 310.0, radius=0.50)

    art.add_area_light("SkyBeam", (0.0, 6.2, 6.4), (0.0, 1.2, 0.3), (0.28, 0.82, 0.68), 680.0, size=4.2)
    art.add_area_light("FrontWarm", (-3.5, -3.0, 4.8), (0.0, 1.0, 0.0), (1.0, 0.82, 0.54), 380.0, size=4.6)

    art.add_cam((0.0, -5.8, 3.65), (0.0, 1.0, 0.22), lens=32.0)
    im = art.render_to_pil("act2_horizon.png")
    im = ImageEnhance.Color(im).enhance(1.26)
    im = art.painterly_paper_grade(im, grain_strength=0.038, warm_lift=True, is_transparent=False)
    im = art.apply_sts2_vignette(im, (10, 18, 14), strength=0.54)
    art.save_webp(im, "backdrops/bg_sunken_ziggurat.webp", quality=88, rgb_only=True)


def build_act3():
    """Act 3: Obsidian Sanctum — Colossal Throne Hall & Golden Eclipse with wall-floor junction at ~45.5% Y."""
    art.clear_scene()
    art.setup_cycles(1280, 720, transparent=False, samples=30, freestyle=True, line_thick=1.55, exposure=0.68, color_transform="AgX")
    art.setup_world((0.14, 0.09, 0.08), strength=0.84)
    art.add_continuous_stone_floor((0.22, 0.16, 0.14), z=-0.015)

    stone_meshes = []
    for x in range(-6, 7):
        for y in range(-4, 5):
            _, ms = art.import_glb(
                "Modular Cave Kit",
                "template-floor-detail" if (x + y) % 2 else "template-floor",
                loc=(x * 2.0, y * 2.0, 0.0), scale=1.02
            )
            stone_meshes.extend(ms)
    for x in (-5.4, -2.8, 2.8, 5.4):
        _, ms = art.import_glb(
            "Castle Kit",
            "tower-square-arch" if abs(x) < 3.5 else "tower-square-mid-windows",
            loc=(x, 4.9, 0.0), scale=1.55
        )
        stone_meshes.extend(ms)
    _, ms = art.import_glb("Castle Kit", "gate", loc=(0.0, 5.2, 0.0), scale=1.70)
    stone_meshes.extend(ms)
    for gx in (-7.2, 7.2):
        _, ms = art.import_glb("Graveyard Kit", "column-large", loc=(gx, 1.2, 0.0), scale=1.55)
        stone_meshes.extend(ms)
    _, ms = art.import_glb("Graveyard Kit", "altar-stone", loc=(0.0, 4.3, 0.0), scale=1.35)
    stone_meshes.extend(ms)
    art.tint_imported_meshes(stone_meshes, (0.44, 0.36, 0.34), roughness_floor=0.68, metallic=0.14, ao_mul=0.66, bump=0.22)

    # Golden-crimson eclipsed sun ring towering behind the rear gate
    bpy.ops.mesh.primitive_torus_add(major_radius=1.65, minor_radius=0.12, location=(0.0, 6.2, 3.65), rotation=(math.radians(90), 0, 0))
    art.set_material(bpy.context.active_object, art.make_painterly_material("EclipseGold", (0.98, 0.72, 0.22), roughness=0.25, metallic=0.85, emission_rgb=(1.0, 0.64, 0.18), emission_strength=6.2))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.30, location=(0.0, 6.35, 3.65))
    art.set_material(bpy.context.active_object, art.make_painterly_material("EclipseCore", (0.04, 0.03, 0.03), roughness=0.95))

    for bx in (-3.2, 3.2):
        _, bms = art.import_glb("Graveyard Kit", "fire-basket", loc=(bx, 4.1, 0.0), scale=1.25)
        art.tint_imported_meshes(bms, (0.45, 0.34, 0.24), roughness_floor=0.42, metallic=0.72)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.15, location=(bx, 4.1, 0.88))
        art.set_material(bpy.context.active_object, art.make_painterly_material(f"CrimsonFire_{bx}", (0.95, 0.24, 0.18), emission_rgb=(1.0, 0.30, 0.12), emission_strength=5.0))
        art.add_point_light(f"Braz_{bx}", (bx, 3.7, 1.55), (1.0, 0.44, 0.20), 440.0, radius=0.65)

    art.add_area_light("EclipseBack", (0.0, 7.2, 4.4), (0.0, 1.5, 0.6), (1.0, 0.68, 0.28), 1400.0, size=4.4)
    art.add_area_light("FrontFill", (-3.5, -3.2, 4.8), (0.0, 1.0, 0.0), (0.94, 0.78, 0.64), 560.0, size=4.8)

    art.add_cam((0.0, -5.8, 3.65), (0.0, 1.0, 0.22), lens=32.0)
    im = art.render_to_pil("act3_horizon.png")
    im = art.painterly_paper_grade(im, grain_strength=0.038, warm_lift=True, is_transparent=False)
    im = art.apply_sts2_vignette(im, (18, 12, 10), strength=0.46)
    art.save_webp(im, "backdrops/bg_obsidian_sanctum.webp", quality=88, rgb_only=True)


if __name__ == "__main__":
    build_act1()
    build_act2()
    build_act3()
    print("DONE: Re-rendered all 3 Act backdrops with grounded ~45.5% wall-floor horizon!")
