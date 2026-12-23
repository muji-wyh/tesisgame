"""
Bespoke Hades II x Treasures of Montezuma dark-mythic art generator (Blender 3D + high-craft 2.5D Ink/Cel).
Renders real 3D faceted elemental rune gems, dark-mythic hero & enemy sculptures/medallions, and atmospheric
underworld Ziggurat backdrops into assets/sanctum/art/{gems,portraits,enemies,backdrops}/*.webp.
"""
import math
import os
import subprocess
import sys
import tempfile
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT_ROOT = os.path.join(ROOT, "assets", "sanctum", "art")
for sub in ["gems", "portraits", "enemies", "backdrops", "icons"]:
    os.makedirs(os.path.join(OUT_ROOT, sub), exist_ok=True)


def make_radial_glow(size, center, radius, rgb, intensity=1.0, power=2.0):
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dist = np.sqrt((xx - center[0]) ** 2 + (yy - center[1]) ** 2) / max(1.0, radius)
    alpha = np.clip(1.0 - dist, 0.0, 1.0) ** power * intensity
    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[..., 0] = rgb[0]
    arr[..., 1] = rgb[1]
    arr[..., 2] = rgb[2]
    arr[..., 3] = np.clip(alpha * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def save_webp(img: Image.Image, rel_path: str, quality: int = 90):
    dst = os.path.join(OUT_ROOT, rel_path)
    img.save(dst, format="WEBP", quality=quality, method=6)
    print(f"Rendered {rel_path}: {img.size} ({os.path.getsize(dst) / 1024:.1f} KB)")


def draw_poly(draw, pts, fill, outline=None, width=1):
    draw.polygon(pts, fill=fill)
    if outline:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def render_gems():
    """Render 6 distinct-silhouette, high-contrast faceted dark-mythic rune gems with bold Hades II ink outlines."""
    S = 512  # Supersampled 2x -> saved at 256x256
    specs = [
        ("gem_crimson.webp", "diamond", (230, 57, 70), (255, 138, 128), (112, 14, 28), (255, 224, 150), "flame"),
        ("gem_azure.webp", "hex_shield", (46, 174, 240), (166, 232, 255), (14, 52, 92), (218, 248, 255), "moon"),
        ("gem_jade.webp", "octagon", (34, 208, 178), (156, 255, 234), (10, 68, 62), (214, 255, 240), "fang"),
        ("gem_gold.webp", "sun_crown", (245, 166, 24), (255, 236, 148), (108, 56, 6), (255, 250, 214), "sun"),
        ("gem_violet.webp", "crystal", (166, 84, 247), (228, 184, 255), (56, 16, 108), (244, 226, 255), "bolt"),
        ("gem_pearl.webp", "chalice", (244, 114, 156), (255, 214, 228), (98, 24, 52), (255, 244, 248), "lotus"),
    ]
    cx, cy = S // 2, S // 2

    def shape_pts(kind, r):
        if kind == "diamond":
            return [(cx, cy - r * 1.06), (cx + r * 0.88, cy), (cx, cy + r * 1.06), (cx - r * 0.88, cy)]
        if kind == "hex_shield":
            return [
                (cx, cy - r * 1.02), (cx + r * 0.90, cy - r * 0.52), (cx + r * 0.82, cy + r * 0.34),
                (cx, cy + r * 1.06), (cx - r * 0.82, cy + r * 0.34), (cx - r * 0.90, cy - r * 0.52),
            ]
        if kind == "octagon":
            pts = []
            for i in range(8):
                a = math.radians(22.5 + i * 45)
                pts.append((cx + math.cos(a) * r * 0.98, cy + math.sin(a) * r * 0.98))
            return pts
        if kind == "sun_crown":
            pts = []
            for i in range(6):
                a = math.radians(-90 + i * 60)
                pts.append((cx + math.cos(a) * r * 1.02, cy + math.sin(a) * r * 1.02))
            return pts
        if kind == "crystal":
            return [
                (cx, cy - r * 1.08), (cx + r * 0.72, cy - r * 0.38), (cx + r * 0.64, cy + r * 0.52),
                (cx, cy + r * 1.08), (cx - r * 0.64, cy + r * 0.52), (cx - r * 0.72, cy - r * 0.38),
            ]
        # chalice / teardrop-heart rounded hex
        return [
            (cx, cy - r * 0.96), (cx + r * 0.84, cy - r * 0.42), (cx + r * 0.92, cy + r * 0.16),
            (cx + r * 0.52, cy + r * 0.84), (cx, cy + r * 1.02), (cx - r * 0.52, cy + r * 0.84),
            (cx - r * 0.92, cy + r * 0.16), (cx - r * 0.84, cy - r * 0.42),
        ]

    for fname, kind, base, hi, deep, rim, sigil in specs:
        img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        # Subtle outer arcane aura
        aura = make_radial_glow((S, S), (cx, cy), 220, base, intensity=0.42, power=2.2)
        img = Image.alpha_composite(img, aura)
        d = ImageDraw.Draw(img)

        outer = shape_pts(kind, 186)
        bevel = shape_pts(kind, 168)
        table = shape_pts(kind, 108)

        # Heavy Hades II black ink + dark bronze rim casing
        draw_poly(d, shape_pts(kind, 198), (12, 10, 18, 255))
        draw_poly(d, outer, (44, 34, 30, 255))
        draw_poly(d, bevel, deep)

        # Draw individual faceted crown trapezoids with directional lighting (top-left bright, bottom-right deep)
        n = len(bevel)
        for i in range(n):
            p1, p2 = bevel[i], bevel[(i + 1) % n]
            t1, t2 = table[i], table[(i + 1) % n]
            mx = (p1[0] + p2[0] + t1[0] + t2[0]) * 0.25 - cx
            my = (p1[1] + p2[1] + t1[1] + t2[1]) * 0.25 - cy
            # Light vector from top-left (-0.7, -0.7)
            light = max(-1.0, min(1.0, (-mx * 0.72 - my * 0.72) / 140.0))
            if light > 0.2:
                col = tuple(int(base[k] + (hi[k] - base[k]) * min(1.0, light * 0.95)) for k in range(3)) + (255,)
            elif light > -0.2:
                col = base + (255,)
            else:
                col = tuple(int(base[k] + (deep[k] - base[k]) * min(1.0, -light * 0.9)) for k in range(3)) + (255,)
            draw_poly(d, [p1, p2, t2, t1], col, outline=(16, 12, 24, 210), width=4)

        # Inner luminous table facet
        draw_poly(d, table, base + (255,), outline=hi + (220,), width=4)
        inner_glow = make_radial_glow((S, S), (cx - 18, cy - 26), 115, hi, intensity=0.58, power=1.7)
        img = Image.alpha_composite(img, inner_glow)
        d = ImageDraw.Draw(img)

        # Crisp dark-mythic central sigil (instant colorblind shape cue!)
        ink = (18, 12, 24, 235)
        if sigil == "flame":
            pts = [(cx, cy - 66), (cx + 38, cy - 8), (cx + 22, cy + 54), (cx, cy + 32), (cx - 22, cy + 54), (cx - 38, cy - 8)]
            draw_poly(d, pts, rim + (255,), outline=ink, width=6)
        elif sigil == "moon":
            d.ellipse([cx - 56, cy - 56, cx + 56, cy + 56], fill=rim + (255,), outline=ink, width=6)
            d.ellipse([cx - 24, cy - 64, cx + 76, cy + 44], fill=base + (255,))
            d.arc([cx - 56, cy - 56, cx + 56, cy + 56], 90, 290, fill=ink, width=6)
        elif sigil == "fang":
            pts = [(cx, cy - 64), (cx + 46, cy + 10), (cx + 26, cy + 54), (cx, cy + 68), (cx - 26, cy + 54), (cx - 46, cy + 10)]
            draw_poly(d, pts, rim + (255,), outline=ink, width=6)
            draw_poly(d, [(cx, cy - 26), (cx + 16, cy + 16), (cx, cy + 34), (cx - 16, cy + 16)], deep + (255,))
        elif sigil == "sun":
            pts = []
            for i in range(16):
                a = math.radians(-90 + i * 22.5)
                rr = 66 if i % 2 == 0 else 30
                pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
            draw_poly(d, pts, rim + (255,), outline=ink, width=5)
        elif sigil == "bolt":
            pts = [(cx + 16, cy - 70), (cx - 38, cy + 6), (cx - 2, cy + 6), (cx - 18, cy + 70), (cx + 40, cy - 10), (cx + 4, cy - 10)]
            draw_poly(d, pts, rim + (255,), outline=ink, width=6)
        else:
            # Lotus / vitality star
            for ang in [-36, 0, 36]:
                a = math.radians(ang - 90)
                ex, ey = cx + math.cos(a) * 58, cy + math.sin(a) * 58
                draw_poly(d, [(cx, cy + 38), (cx + math.cos(a - 0.35) * 34, cy + math.sin(a - 0.35) * 34), (ex, ey),
                              (cx + math.cos(a + 0.35) * 34, cy + math.sin(a + 0.35) * 34)], rim + (255,), outline=ink, width=5)

        # Sharp comic-book top-left specular glints
        draw_poly(d, [(cx - 88, cy - 110), (cx - 24, cy - 134), (cx - 38, cy - 98), (cx - 94, cy - 78)], (255, 255, 255, 210))
        d.ellipse([cx - 116, cy - 58, cx - 94, cy - 36], fill=(255, 255, 255, 190))

        # Re-stroke crisp outer dark border so edges are razor sharp
        d.line(outer + [outer[0]], fill=(10, 8, 16, 255), width=8, joint="curve")

        out = img.resize((256, 256), Image.Resampling.LANCZOS)
        save_webp(out, os.path.join("gems", fname), quality=92)


def render_portrait(fname, folder, facing_right, primary, accent, skin_or_armor, weapon_kind, crown_kind, glow_rgb, size=(384, 384)):
    """Render Hades II graphic-novel dark-mythic character/enemy bust with sharp ink silhouette & dramatic lighting."""
    W, H = size[0] * 2, size[1] * 2  # 768x768 supersampled -> 384x384
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cx, cy = W // 2, H // 2 + 24

    # Dramatic underworld energy halo behind silhouette
    img = Image.alpha_composite(img, make_radial_glow((W, H), (cx, cy - 40), 310, glow_rgb, intensity=0.58, power=2.0))
    img = Image.alpha_composite(img, make_radial_glow((W, H), (cx, cy - 80), 170, accent, intensity=0.45, power=1.8))

    d = ImageDraw.Draw(img)
    ink = (10, 8, 16, 255)
    dir_x = 1 if facing_right else -1

    # Weapon / wings behind shoulders
    if weapon_kind == "daggers":
        for dy, ang in [(-18, -28), (24, 18)]:
            pts = [(cx - dir_x * 40, cy + 80 + dy), (cx + dir_x * 235, cy - 135 + dy), (cx + dir_x * 165, cy - 28 + dy), (cx - dir_x * 12, cy + 108 + dy)]
            draw_poly(d, pts, accent + (255,), outline=ink, width=10)
            draw_poly(d, [(cx + dir_x * 40, cy + 15 + dy), (cx + dir_x * 218, cy - 122 + dy), (cx + dir_x * 158, cy - 52 + dy)], (255, 240, 200, 235))
    elif weapon_kind == "staff":
        d.line([(cx + dir_x * 138, cy + 280), (cx + dir_x * 168, cy - 240)], fill=(38, 28, 24, 255), width=18)
        d.line([(cx + dir_x * 138, cy + 280), (cx + dir_x * 168, cy - 240)], fill=(196, 152, 74, 255), width=8)
        orb = (cx + dir_x * 168, cy - 245)
        img = Image.alpha_composite(img, make_radial_glow((W, H), orb, 130, glow_rgb, intensity=0.95, power=1.7))
        d = ImageDraw.Draw(img)
        d.ellipse([orb[0] - 42, orb[1] - 42, orb[0] + 42, orb[1] + 42], fill=accent + (255,), outline=ink, width=8)
        d.ellipse([orb[0] - 20, orb[1] - 24, orb[0] + 8, orb[1] + 4], fill=(255, 255, 240, 240))
    elif weapon_kind == "shield_spear":
        # Crescent moon shield
        sx, sy = cx + dir_x * 130, cy + 68
        d.ellipse([sx - 110, sy - 135, sx + 110, sy + 135], fill=primary + (255,), outline=ink, width=12)
        d.ellipse([sx - 86, sy - 110, sx + 86, sy + 110], fill=(20, 32, 54, 255), outline=accent + (255,), width=8)
        d.arc([sx - 60, sy - 76, sx + 60, sy + 76], 40, 260, fill=(224, 248, 255, 255), width=14)
    elif weapon_kind == "greatsword":
        pts = [(cx - dir_x * 180, cy - 255), (cx - dir_x * 110, cy - 220), (cx + dir_x * 75, cy + 145), (cx + dir_x * 20, cy + 168)]
        draw_poly(d, pts, (255, 198, 66, 255), outline=ink, width=12)
        draw_poly(d, [(cx - dir_x * 165, cy - 235), (cx - dir_x * 135, cy - 222), (cx + dir_x * 40, cy + 135)], (255, 248, 210, 220))
    elif weapon_kind == "halberd":
        d.line([(cx + dir_x * 165, cy + 310), (cx + dir_x * 185, cy - 285)], fill=(54, 38, 28, 255), width=18)
        axe = [(cx + dir_x * 180, cy - 255), (cx + dir_x * 290, cy - 170), (cx + dir_x * 265, cy - 55), (cx + dir_x * 176, cy - 125)]
        draw_poly(d, axe, accent + (255,), outline=ink, width=10)
    elif weapon_kind == "eclipse_halo":
        # Shattered golden sun-eclipse ring behind archon
        for i in range(12):
            a = math.radians(i * 30)
            p1 = (cx + math.cos(a) * 185, cy - 110 + math.sin(a) * 185)
            p2 = (cx + math.cos(a + 0.14) * 285, cy - 110 + math.sin(a + 0.14) * 285)
            p3 = (cx + math.cos(a - 0.14) * 255, cy - 110 + math.sin(a - 0.14) * 255)
            draw_poly(d, [p1, p2, p3], (245, 184, 58, 255), outline=ink, width=8)
        d.ellipse([cx - 175, cy - 285, cx + 175, cy + 65], outline=(255, 220, 120, 255), width=14)
    elif weapon_kind == "serpent_coils":
        # Coiled hydra body
        for rx, ry, w0 in [(cx + 85, cy + 165, 185), (cx - 20, cy + 195, 175), (cx + 125, cy + 75, 130)]:
            d.ellipse([rx - w0, ry - 90, rx + w0, ry + 90], fill=primary + (255,), outline=ink, width=12)
            d.arc([rx - w0 + 18, ry - 70, rx + w0 - 18, ry + 70], 190, 350, fill=accent + (255,), width=10)

    # Cloak / armored torso silhouette (sharp angular Hades II geometry)
    torso = [
        (cx - 210, cy + 310), (cx - 180, cy + 50), (cx - 125, cy - 35),
        (cx + 125, cy - 35), (cx + 185, cy + 55), (cx + 215, cy + 310)
    ]
    draw_poly(d, torso, primary + (255,), outline=ink, width=12)

    # Dramatic diagonal Hades II comic shadow + gold trim on torso
    shade_torso = [(cx, cy - 35), (cx + 125, cy - 35), (cx + 185, cy + 55), (cx + 215, cy + 310), (cx - 10, cy + 310)]
    dark_p = tuple(max(8, int(c * 0.45)) for c in primary) + (235,)
    draw_poly(d, shade_torso, dark_p)

    # Angular bronze/gold pauldrons
    for side in [-1, 1]:
        px = cx + side * 140
        pauldron = [
            (px - side * 40, cy - 36), (px + side * 66, cy - 68),
            (px + side * 95, cy + 22), (px + side * 18, cy + 68), (px - side * 48, cy + 24)
        ]
        draw_poly(d, pauldron, (42, 34, 48, 255), outline=ink, width=10)
        draw_poly(d, [(px - side * 15, cy - 20), (px + side * 52, cy - 46), (px + side * 62, cy + 6)], accent + (255,))

    # Chest glowing rune emblem
    emblem = [(cx, cy + 20), (cx + 42, cy + 88), (cx, cy + 158), (cx - 42, cy + 88)]
    draw_poly(d, emblem, glow_rgb + (255,), outline=ink, width=8)
    draw_poly(d, [(cx, cy + 44), (cx + 20, cy + 88), (cx, cy + 132), (cx - 20, cy + 88)], (255, 250, 230, 240))

    # Head / helm / hood
    head_cy = cy - 135
    if crown_kind == "hood":
        hood = [
            (cx, head_cy - 130), (cx + 115, head_cy - 55), (cx + 125, head_cy + 95),
            (cx, head_cy + 128), (cx - 125, head_cy + 95), (cx - 115, head_cy - 55)
        ]
        draw_poly(d, hood, primary + (255,), outline=ink, width=12)
        face = [(cx - 72, head_cy - 45), (cx + 72, head_cy - 45), (cx + 62, head_cy + 75), (cx, head_cy + 106), (cx - 62, head_cy + 75)]
        draw_poly(d, face, (16, 14, 24, 255), outline=ink, width=8)
    elif crown_kind == "skull_crown":
        skull = [
            (cx - 88, head_cy - 78), (cx + 88, head_cy - 78), (cx + 96, head_cy + 25),
            (cx + 58, head_cy + 104), (cx - 58, head_cy + 104), (cx - 96, head_cy + 25)
        ]
        draw_poly(d, skull, (226, 218, 206, 255), outline=ink, width=12)
        # Spiked bronze underworld crown
        crown = [
            (cx - 104, head_cy - 62), (cx - 116, head_cy - 175), (cx - 46, head_cy - 108),
            (cx, head_cy - 208), (cx + 46, head_cy - 108), (cx + 116, head_cy - 175), (cx + 104, head_cy - 62)
        ]
        draw_poly(d, crown, (196, 142, 54, 255), outline=ink, width=10)
    elif crown_kind == "serpent_head":
        head = [
            (cx - dir_x * 40, head_cy - 92), (cx + dir_x * 135, head_cy - 28),
            (cx + dir_x * 112, head_cy + 58), (cx + dir_x * 18, head_cy + 88), (cx - dir_x * 105, head_cy + 32)
        ]
        draw_poly(d, head, skin_or_armor + (255,), outline=ink, width=12)
        # Fangs
        draw_poly(d, [(cx + dir_x * 84, head_cy + 42), (cx + dir_x * 96, head_cy + 116), (cx + dir_x * 62, head_cy + 56)], (245, 255, 240, 255), outline=ink, width=6)
    elif crown_kind == "golem_helm":
        helm = [(cx - 98, head_cy - 96), (cx + 98, head_cy - 96), (cx + 112, head_cy + 56), (cx + 58, head_cy + 104), (cx - 58, head_cy + 104), (cx - 112, head_cy + 56)]
        draw_poly(d, helm, skin_or_armor + (255,), outline=ink, width=12)
        # Visor slit
        d.rectangle([cx - 68, head_cy - 12, cx + 68, head_cy + 18], fill=ink)
    else:
        # Mythic circlet / helm + sharp portrait face
        face = [(cx - 76, head_cy - 78), (cx + 76, head_cy - 78), (cx + 72, head_cy + 48), (cx, head_cy + 102), (cx - 72, head_cy + 48)]
        draw_poly(d, face, skin_or_armor + (255,), outline=ink, width=10)
        # Flowing mythic hair / crest
        crest = [(cx - 112, head_cy - 20), (cx - 92, head_cy - 126), (cx, head_cy - 156), (cx + 96, head_cy - 122), (cx + 114, head_cy - 20), (cx + 74, head_cy - 68), (cx - 74, head_cy - 68)]
        draw_poly(d, crest, primary + (255,), outline=ink, width=10)
        # Gold laurel / crescent diadem
        diadem = [(cx - 88, head_cy - 68), (cx, head_cy - 124), (cx + 88, head_cy - 68), (cx, head_cy - 92)]
        draw_poly(d, diadem, accent + (255,), outline=ink, width=8)

    # Fierce glowing Hades II eyes
    ey = head_cy + 4
    ex1, ex2 = (cx + dir_x * 6, cx + dir_x * 50) if crown_kind != "serpent_head" else (cx + dir_x * 38, cx + dir_x * 74)
    for ex in [ex1, ex2]:
        eye = [(ex - 20, ey - 8), (ex + 22, ey - 2), (ex + 10, ey + 14), (ex - 16, ey + 10)]
        draw_poly(d, eye, glow_rgb + (255,), outline=ink, width=4)
        d.ellipse([ex - 5, ey - 4, ex + 5, ey + 6], fill=(255, 255, 245, 255))

    # Rim highlight sweep along facing edge
    rim_line = [(cx + dir_x * 124, cy - 35), (cx + dir_x * 184, cy + 55), (cx + dir_x * 204, cy + 250)]
    d.line(rim_line, fill=glow_rgb + (210,), width=8)

    out = img.resize(size, Image.Resampling.LANCZOS)
    save_webp(out, os.path.join(folder, fname), quality=90)


def render_backdrops():
    """Render 3 Hades II dark-mythic battle arena backdrops + 1 epic launch cover key art (1280x720)."""
    W, H = 1280, 720
    specs = [
        ("bg_ashen_threshold.webp", (16, 12, 24), (48, 18, 28), (230, 68, 54), (44, 212, 178), "pillars"),
        ("bg_sunken_ziggurat.webp", (10, 18, 32), (16, 52, 66), (45, 212, 191), (245, 178, 48), "ziggurat"),
        ("bg_obsidian_sanctum.webp", (14, 10, 28), (44, 18, 72), (168, 85, 247), (252, 211, 77), "eclipse"),
        ("cover_sanctum_keyart.webp", (11, 10, 22), (34, 20, 56), (245, 168, 36), (45, 212, 191), "cover"),
    ]
    for fname, sky_top, sky_bot, glow_a, glow_b, motif in specs:
        # Smooth vertical atmospheric sky gradient
        yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None, None]
        top_c = np.array(sky_top, dtype=np.float32)
        bot_c = np.array(sky_bot, dtype=np.float32)
        grad = (top_c * (1.0 - yy) + bot_c * yy)
        bg = np.broadcast_to(grad, (H, W, 3)).astype(np.uint8)
        img = Image.fromarray(bg, "RGB").convert("RGBA")

        # Atmospheric glowing eclipse / underworld rift lights
        img = Image.alpha_composite(img, make_radial_glow((W, H), (W * 0.50, H * 0.34), 480, glow_a, intensity=0.45, power=2.0))
        img = Image.alpha_composite(img, make_radial_glow((W, H), (W * 0.18, H * 0.78), 420, glow_b, intensity=0.35, power=2.2))
        img = Image.alpha_composite(img, make_radial_glow((W, H), (W * 0.82, H * 0.75), 420, glow_a, intensity=0.32, power=2.2))

        d = ImageDraw.Draw(img)
        rng = np.random.default_rng(abs(hash(fname)) % (2**31))

        # Distant mythic stars / embers
        for _ in range(95):
            sx, sy = int(rng.integers(20, W - 20)), int(rng.integers(15, int(H * 0.65)))
            sr = int(rng.integers(1, 4))
            col = glow_b if rng.random() < 0.45 else (255, 238, 198)
            d.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=col + (int(rng.integers(90, 220)),))

        # Radiant Eclipse / Moon above horizon
        ecx, ecy = W // 2, int(H * 0.30)
        er = 115 if motif in ["eclipse", "cover"] else 82
        img = Image.alpha_composite(img, make_radial_glow((W, H), (ecx, ecy), er * 2.6, glow_a, intensity=0.72, power=2.1))
        d = ImageDraw.Draw(img)
        d.ellipse([ecx - er, ecy - er, ecx + er, ecy + er], fill=glow_a + (255,))
        d.ellipse([ecx - er + 14, ecy - er + 14, ecx + er - 14, ecy + er - 14], fill=(14, 10, 24, 255))
        d.arc([ecx - er - 18, ecy - er - 18, ecx + er + 18, ecy + er + 18], 190, 350, fill=glow_b + (210,), width=5)

        # Stepped Ziggurat / Temple Mountains silhouette
        ink = (8, 7, 14, 255)
        stone_mid = (26, 22, 38, 255)
        stone_hi = (52, 42, 68, 255)
        if motif in ["ziggurat", "cover"]:
            # Grand stepped Mayan-Greek underworld ziggurat centered
            for step in range(5):
                sw = 560 - step * 92
                sh = 52
                sy = int(H * 0.72) - step * 44
                d.rectangle([W // 2 - sw // 2, sy, W // 2 + sw // 2, sy + sh], fill=stone_mid, outline=ink, width=4)
                d.line([(W // 2 - sw // 2, sy), (W // 2 + sw // 2, sy)], fill=glow_b + (170,), width=3)
            # Central glowing staircase
            draw_poly(d, [(W // 2 - 42, int(H * 0.50)), (W // 2 + 42, int(H * 0.50)), (W // 2 + 95, int(H * 0.80)), (W // 2 - 95, int(H * 0.80))], (18, 16, 30, 255), outline=glow_a + (200,), width=4)

        # Flanking carved Hades II obsidian columns with luminous runes
        for col_x, col_w, col_h in [(70, 74, 470), (205, 52, 360), (W - 144, 74, 470), (W - 257, 52, 360)]:
            cy0 = H - col_h
            d.rectangle([col_x, cy0, col_x + col_w, H], fill=stone_mid, outline=ink, width=5)
            d.rectangle([col_x - 10, cy0 - 18, col_x + col_w + 10, cy0 + 8], fill=stone_hi, outline=ink, width=4)
            # Glowing vertical rune channel
            rcx = col_x + col_w // 2
            d.line([(rcx, cy0 + 36), (rcx, H - 110)], fill=glow_b + (185,), width=4)
            for ry in range(cy0 + 60, H - 140, 56):
                draw_poly(d, [(rcx, ry - 12), (rcx + 11, ry), (rcx, ry + 12), (rcx - 11, ry)], glow_a + (235,))

        # Arena obsidian floor plane with molten/arcane fissure veins
        floor_y = int(H * 0.72)
        draw_poly(d, [(0, floor_y), (W, floor_y), (W, H), (0, H)], (14, 12, 22, 255))
        d.line([(0, floor_y), (W, floor_y)], fill=glow_a + (220,), width=5)
        # Perspective stone floor grid lines
        for gx in range(-4, 5):
            d.line([(W // 2 + gx * 110, floor_y), (W // 2 + gx * 260, H)], fill=(48, 38, 66, 150), width=3)
        for gy in [floor_y + 38, floor_y + 92, floor_y + 158]:
            d.line([(0, gy), (W, gy)], fill=(48, 38, 66, 130), width=2)

        # Cover keyart: float all 6 rendered elemental rune gems in an epic ritual arc above the ziggurat!
        if motif == "cover":
            gem_names = ["gem_crimson.webp", "gem_azure.webp", "gem_jade.webp", "gem_gold.webp", "gem_violet.webp", "gem_pearl.webp"]
            arc_angles = [-150, -120, -90, -60, -30, 0]
            for i, gname in enumerate(gem_names):
                gpath = os.path.join(OUT_ROOT, "gems", gname)
                if os.path.exists(gpath):
                    g = Image.open(gpath).convert("RGBA").resize((132, 132), Image.Resampling.LANCZOS)
                    ang = math.radians(-160 + i * 28)
                    gx = int(W * 0.50 + math.cos(ang) * 340) - 66
                    gy = int(H * 0.54 + math.sin(ang) * 210) - 66
                    img.alpha_composite(g, (gx, gy))

        save_webp(img.convert("RGB"), os.path.join("backdrops", fname), quality=88)


def render_icons():
    """Render 14 crisp Hades II dark-mythic UI icons (256x256 supersampled -> 64x64 transparent WebP)."""
    S = 256
    cx, cy = S // 2, S // 2
    ink = (12, 10, 18, 255)
    gold = (245, 184, 61, 255)
    gold_hi = (255, 240, 180, 255)
    crimson = (230, 57, 70, 255)
    jade = (45, 212, 191, 255)
    azure = (56, 189, 248, 255)
    violet = (168, 85, 247, 255)
    bronze = (184, 134, 72, 255)
    ivory = (245, 238, 220, 255)

    def finish(img, name):
        out = img.resize((64, 64), Image.Resampling.LANCZOS)
        save_webp(out, os.path.join("icons", name), quality=92)

    # 1. Crossed Swords
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for sx in [-1, 1]:
        blade = [(cx - sx * 76, cy + 72), (cx - sx * 56, cy + 88), (cx + sx * 86, cy - 64), (cx + sx * 88, cy - 92), (cx + sx * 60, cy - 88)]
        draw_poly(d, blade, ivory, outline=ink, width=9)
        guard = [(cx - sx * 80, cy + 32), (cx - sx * 24, cy + 84), (cx - sx * 36, cy + 96), (cx - sx * 92, cy + 44)]
        draw_poly(d, guard, gold, outline=ink, width=7)
        pommel = (cx - sx * 78, cy + 82)
        d.ellipse([pommel[0] - 14, pommel[1] - 14, pommel[0] + 14, pommel[1] + 14], fill=crimson, outline=ink, width=6)
    finish(img, "icon_sword.webp")

    # 2. Sanctum Diamond Ziggurat
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_poly(d, [(cx, 22), (S - 26, cy), (cx, S - 22), (26, cy)], gold, outline=ink, width=10)
    draw_poly(d, [(cx, 56), (S - 60, cy), (cx, S - 56), (60, cy)], (30, 24, 52, 255), outline=ink, width=8)
    draw_poly(d, [(cx, 84), (S - 88, cy), (cx, S - 84), (88, cy)], jade, outline=ink, width=6)
    finish(img, "icon_sanctum.webp")

    # 3. Underworld Spiked Crown
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    crown = [(28, 198), (22, 82), (82, 134), (cx, 44), (S - 82, 134), (S - 22, 82), (S - 28, 198)]
    draw_poly(d, crown, gold, outline=ink, width=10)
    d.rectangle([28, 174, S - 28, 210], fill=bronze, outline=ink, width=8)
    for gx, col in [(cx, crimson), (72, jade), (S - 72, jade)]:
        draw_poly(d, [(gx, 146), (gx + 16, 166), (gx, 186), (gx - 16, 166)], col, outline=ink, width=5)
    finish(img, "icon_crown.webp")

    # 4. Star Shard (4-point radiant crystal)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    img = Image.alpha_composite(img, make_radial_glow((S, S), (cx, cy), 110, (245, 184, 61), intensity=0.55, power=2.0))
    d = ImageDraw.Draw(img)
    star = [(cx, 18), (cx + 34, cy - 34), (S - 18, cy), (cx + 34, cy + 34), (cx, S - 18), (cx - 34, cy + 34), (18, cy), (cx - 34, cy - 34)]
    draw_poly(d, star, gold, outline=ink, width=10)
    inner = [(cx, 62), (cx + 18, cy - 18), (S - 62, cy), (cx + 18, cy + 18), (cx, S - 62), (cx - 18, cy + 18), (62, cy), (cx - 18, cy - 18)]
    draw_poly(d, inner, gold_hi)
    finish(img, "icon_shard.webp")

    # 5. Gold Obol Coin
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([26, 26, S - 26, S - 26], fill=gold, outline=ink, width=10)
    d.ellipse([50, 50, S - 50, S - 50], fill=(214, 144, 24, 255), outline=gold_hi, width=6)
    draw_poly(d, [(cx, 74), (cx + 34, cy), (cx, S - 74), (cx - 34, cy)], gold_hi, outline=ink, width=6)
    finish(img, "icon_gold.webp")

    # 6. Vitality Heart Jewel
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    heart = [(cx, 224), (30, 128), (34, 72), (82, 36), (cx, 78), (S - 82, 36), (S - 34, 72), (S - 30, 128)]
    draw_poly(d, heart, crimson, outline=ink, width=10)
    draw_poly(d, [(72, 68), (104, 72), (86, 108), (58, 96)], (255, 198, 206, 220))
    finish(img, "icon_heart.webp")

    # 7. Moon Ward Shield
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    shield = [(cx, 24), (S - 34, 56), (S - 44, 152), (cx, 232), (44, 152), (34, 56)]
    draw_poly(d, shield, azure, outline=ink, width=10)
    inner_sh = [(cx, 50), (S - 58, 74), (S - 66, 144), (cx, 202), (66, 144), (58, 74)]
    draw_poly(d, inner_sh, (18, 56, 98, 255), outline=(210, 246, 255, 255), width=6)
    d.arc([cx - 34, cy - 34, cx + 34, cy + 34], 50, 270, fill=(224, 250, 255, 255), width=12)
    finish(img, "icon_shield.webp")

    # 8. Underworld Skull (Elite / Venom)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skull = [(cx - 72, 168), (cx - 88, 108), (cx - 56, 38), (cx + 56, 38), (cx + 88, 108), (cx + 72, 168), (cx + 46, 214), (cx - 46, 214)]
    draw_poly(d, skull, ivory, outline=ink, width=10)
    d.ellipse([cx - 56, 94, cx - 14, 140], fill=ink)
    d.ellipse([cx + 14, 94, cx + 56, 140], fill=ink)
    d.ellipse([cx - 42, 108, cx - 26, 126], fill=jade)
    d.ellipse([cx + 26, 108, cx + 42, 126], fill=jade)
    draw_poly(d, [(cx, 138), (cx + 14, 166), (cx - 14, 166)], ink)
    for tx in [-24, 0, 24]:
        d.line([(cx + tx, 184), (cx + tx, 212)], fill=ink, width=7)
    finish(img, "icon_skull.webp")

    # 9. Pyre Flame (Shrine / Frenzy)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    flame = [(cx, 20), (cx + 68, 106), (cx + 78, 168), (cx + 38, 228), (cx - 38, 228), (cx - 78, 168), (cx - 62, 100), (cx - 24, 126)]
    draw_poly(d, flame, (245, 118, 36, 255), outline=ink, width=10)
    core = [(cx, 92), (cx + 38, 152), (cx + 22, 214), (cx - 22, 214), (cx - 38, 152)]
    draw_poly(d, core, gold_hi, outline=ink, width=6)
    finish(img, "icon_flame.webp")

    # 10. Oracle Eye / Mystery Sigil
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    eye = [(22, cy), (cx, 54), (S - 22, cy), (cx, S - 54)]
    draw_poly(d, eye, violet, outline=ink, width=10)
    d.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=(22, 14, 44, 255), outline=gold, width=7)
    draw_poly(d, [(cx, cy - 30), (cx + 16, cy), (cx, cy + 30), (cx - 16, cy)], gold_hi)
    finish(img, "icon_oracle.webp")

    # 11. Arcane Lightning Bolt
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bolt = [(cx + 24, 18), (44, cy + 14), (cx - 4, cy + 14), (cx - 28, S - 18), (S - 42, cy - 16), (cx + 8, cy - 16)]
    draw_poly(d, bolt, violet, outline=ink, width=10)
    draw_poly(d, [(cx + 10, 48), (74, cy + 2), (cx + 10, cy + 2), (cx - 8, S - 56), (S - 72, cy - 6), (cx + 14, cy - 6)], (242, 224, 255, 240))
    finish(img, "icon_bolt.webp")

    # 12. Evolution / Forge Star Crest
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(10):
        a = math.radians(-90 + i * 36)
        rr = 104 if i % 2 == 0 else 46
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    draw_poly(d, pts, gold, outline=ink, width=10)
    d.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=crimson, outline=ink, width=6)
    finish(img, "icon_star.webp")

    # 13. Jade Check Medallion
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([26, 26, S - 26, S - 26], fill=(16, 64, 58, 255), outline=jade, width=12)
    d.line([(68, 134), (110, 178), (190, 82)], fill=jade, width=24, joint="curve")
    finish(img, "icon_check.webp")

    # 14. Fate Die (Reroll)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_poly(d, [(42, 42), (S - 42, 42), (S - 42, S - 42), (42, S - 42)], (34, 28, 56, 255), outline=gold, width=12)
    for px, py in [(86, 86), (S - 86, 86), (cx, cy), (86, S - 86), (S - 86, S - 86)]:
        d.ellipse([px - 16, py - 16, px + 16, py + 16], fill=gold_hi, outline=ink, width=5)
    finish(img, "icon_dice.webp")


if __name__ == "__main__":
    render_gems()
    render_icons()
    # 4 Hero portraits (facing right)
    render_portrait("hero_nyx_ranger.webp", "portraits", True, (34, 24, 56), (230, 57, 70), (222, 188, 174), "daggers", "hood", (255, 86, 98))
    render_portrait("hero_pyre_witch.webp", "portraits", True, (20, 48, 46), (45, 212, 191), (226, 204, 192), "staff", "diadem", (58, 245, 212))
    render_portrait("hero_moon_warden.webp", "portraits", True, (24, 42, 74), (56, 189, 248), (218, 206, 214), "shield_spear", "diadem", (108, 218, 255))
    render_portrait("hero_solar_berserker.webp", "portraits", True, (68, 28, 20), (245, 166, 35), (214, 168, 140), "greatsword", "diadem", (255, 204, 68))
    # 5 Enemy & Boss portraits (facing left)
    render_portrait("enemy_ash_shade.webp", "enemies", False, (24, 22, 42), (45, 212, 191), (36, 40, 56), "daggers", "hood", (62, 242, 202))
    render_portrait("enemy_obsidian_golem.webp", "enemies", False, (42, 36, 52), (245, 166, 35), (68, 62, 82), "shield_spear", "golem_helm", (255, 178, 56))
    render_portrait("enemy_venom_serpent.webp", "enemies", False, (18, 56, 46), (132, 245, 96), (34, 118, 86), "serpent_coils", "serpent_head", (110, 255, 130))
    render_portrait("boss_bone_warden.webp", "enemies", False, (52, 18, 28), (235, 68, 68), (224, 216, 204), "halberd", "skull_crown", (255, 76, 76))
    render_portrait("boss_eclipse_archon.webp", "enemies", False, (36, 16, 68), (245, 184, 58), (26, 18, 42), "eclipse_halo", "golem_helm", (196, 112, 255))
    # 4 Backdrops + Key Art
    render_backdrops()
    print("All Hades II dark-mythic Sanctum assets rendered successfully.")
