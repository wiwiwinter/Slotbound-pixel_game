#!/usr/bin/env python3
"""Generates 16-bit dark-fantasy pixel art for:
1. 12-frame hand-pixelled Slot Lever animation sheet (456x84 = 12 x 38x84, zero cut-and-rotate).
2. Upgraded 24x24 shaded map room icons (assets/sprites/ui/icons/).
3. 15 shaded biome landmark stamps (3 per floor, assets/sprites/map/landmarks/).
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"
ICONS_DIR = ROOT / "assets" / "sprites" / "ui" / "icons"
LANDMARKS_DIR = ROOT / "assets" / "sprites" / "map" / "landmarks"

INK = (20, 14, 24, 255)
INK_SOFT = (34, 24, 38, 220)
BRASS_SPEC = (255, 242, 186, 255)
BRASS_HI = (232, 188, 92, 255)
BRASS_MID = (176, 128, 52, 255)
BRASS_DARK = (112, 76, 30, 255)
BRASS_DEEP = (68, 44, 18, 255)

RUBY_SPEC = (255, 228, 212, 255)
RUBY_HI = (228, 68, 72, 255)
RUBY_MID = (172, 30, 42, 255)
RUBY_DARK = (108, 16, 28, 255)
RUBY_DEEP = (64, 10, 18, 255)

STEEL_SPEC = (242, 246, 255, 255)
STEEL_HI = (188, 198, 214, 255)
STEEL_MID = (128, 138, 156, 255)
STEEL_DARK = (74, 80, 96, 255)

GOLD_SPEC = (255, 248, 200, 255)
GOLD_HI = (248, 198, 68, 255)
GOLD_MID = (212, 144, 32, 255)
GOLD_DARK = (138, 84, 18, 255)


def put(px, w, h, x, y, c):
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = c


def draw_rect(px, w, h, x0, y0, x1, y1, c):
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            px[x, y] = c


def add_outline(im: Image.Image, col=INK) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 20:
                        dst[x, y] = col
                        break
    return out


def draw_disk(px, w, h, cx, cy, r, c):
    r2 = r * r
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r2:
                put(px, w, h, x, y, c)


# =============================================================================
# 1. 12-FRAME HAND-PIXELLED SLOT LEVER SHEET (576x108 = 12 x 48x108)
# =============================================================================
def draw_lever_frame(angle_rad: float, foreshorten: float, knob_scale: float, impact_glint: bool = False) -> Image.Image:
    """Renders one complete 48x108 lever frame with brass wall bracket, curved drum hub,
    perspective-foreshortened brass rod, and crimson-ruby knob."""
    W, H = 48, 108
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    # 1. Wall mounting plate (left side x=7..17, y=31..79)
    draw_rect(px, W, H, 7, 31, 17, 79, BRASS_MID)
    draw_rect(px, W, H, 8, 31, 11, 79, BRASS_HI)
    draw_rect(px, W, H, 15, 31, 17, 79, BRASS_DARK)
    draw_rect(px, W, H, 7, 31, 17, 34, BRASS_SPEC)
    draw_rect(px, W, H, 7, 76, 17, 79, BRASS_DEEP)
    # Top & bottom brass mounting rivets
    for ry in (35, 71):
        draw_rect(px, W, H, 9, ry, 15, ry + 4, BRASS_DARK)
        draw_rect(px, W, H, 10, ry, 13, ry + 3, BRASS_SPEC)

    # 2. Curved brass side-track housing (x=13..22, y=39..71)
    draw_rect(px, W, H, 13, 39, 22, 71, BRASS_MID)
    draw_rect(px, W, H, 14, 39, 18, 71, BRASS_HI)
    draw_rect(px, W, H, 20, 39, 22, 71, BRASS_DARK)
    draw_rect(px, W, H, 13, 39, 21, 42, BRASS_SPEC)
    draw_rect(px, W, H, 13, 68, 21, 71, BRASS_DEEP)

    # 3. Pivot drum hub (x=19..31, y=47..67)
    hub_cx, hub_cy = 25.0, 57.0
    draw_rect(px, W, H, 20, 48, 31, 67, BRASS_MID)
    draw_rect(px, W, H, 20, 48, 31, 52, BRASS_HI)
    draw_rect(px, W, H, 20, 63, 31, 67, BRASS_DARK)
    draw_rect(px, W, H, 29, 49, 33, 66, BRASS_DARK)
    draw_rect(px, W, H, 30, 52, 33, 63, BRASS_HI if impact_glint else BRASS_MID)
    # Dark slot recess where rod emerges
    draw_rect(px, W, H, 21, 52, 27, 62, BRASS_DEEP)

    # 4. Perspective-foreshortened brass rod (base at hub_cx, hub_cy -> tip)
    arm_len = 38.0 * foreshorten
    # angle_rad: -1.32 rad (up-right rest) -> 0.0 (horizontal forward) -> +1.34 rad (down-right pulled)
    tip_x = hub_cx + math.cos(angle_rad) * arm_len * 0.52 + 2.5
    tip_y = hub_cy + math.sin(angle_rad) * arm_len
    # Keep knob cleanly inside 48x108 frame
    tip_x = max(23.0, min(36.0, tip_x))
    tip_y = max(13.0, min(94.0, tip_y))

    steps = 44
    rod_r = 2.75
    for i in range(steps + 1):
        t = i / float(steps)
        rx = hub_cx + (tip_x - hub_cx) * t
        ry = hub_cy + (tip_y - hub_cy) * t
        # Shade rod top-left bright, bottom-right dark
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                if dx * dx + dy * dy <= rod_r * rod_r:
                    ix, iy = int(round(rx + dx)), int(round(ry + dy))
                    if dx <= -1 or dy <= -1:
                        col = BRASS_SPEC if (impact_glint and t > 0.3) else BRASS_HI
                    elif dx >= 1 and dy >= 1:
                        col = BRASS_DEEP
                    elif dx >= 1 or dy >= 1:
                        col = BRASS_DARK
                    else:
                        col = BRASS_MID
                    put(px, W, H, ix, iy, col)

    # Brass collar ring right under the ruby knob
    collar_x = hub_cx + (tip_x - hub_cx) * 0.79
    collar_y = hub_cy + (tip_y - hub_cy) * 0.79
    draw_disk(px, W, H, collar_x, collar_y, 3.8, BRASS_DARK)
    draw_disk(px, W, H, collar_x - 0.6, collar_y - 0.6, 2.8, BRASS_HI)

    # 5. Crimson-ruby ball knob with consistent top-left specular highlight
    kr = 8.0 * knob_scale
    kx, ky = tip_x, tip_y
    draw_disk(px, W, H, kx, ky, kr, RUBY_DARK)
    draw_disk(px, W, H, kx - 0.8, ky - 0.8, kr - 1.2, RUBY_MID)
    draw_disk(px, W, H, kx - 1.8, ky - 2.0, kr - 3.0, RUBY_HI)
    # Crisp pixel specular gleam (fixed top-left light source!)
    sx, sy = int(round(kx - kr * 0.36)), int(round(ky - kr * 0.38))
    draw_rect(px, W, H, sx, sy, sx + 3, sy + 3, RUBY_SPEC)
    put(px, W, H, sx + 3, sy, BRASS_SPEC if impact_glint else RUBY_HI)
    # Rim bounce light on lower-right edge of ruby
    draw_rect(px, W, H, int(round(kx + kr * 0.32)), int(round(ky + kr * 0.30)), int(round(kx + kr * 0.32)) + 2, int(round(ky + kr * 0.30)) + 2, RUBY_HI)

    # Optional bottom-stop impact glint spark around hub
    if impact_glint:
        for gx, gy in [(34, 57), (37, 57), (35, 55), (35, 59), (36, 56), (36, 58)]:
            put(px, W, H, gx, gy, BRASS_SPEC)

    return add_outline(im, INK)


def build_lever_sheet():
    # 12 frames: 0=Rest, 1=Anticipation, 2..6=Pull Arc, 7=Overdrive Impact, 8..11=Recoil+Overshoot
    poses = [
        (-1.32, 1.00, 1.00, False),  # 0: Rest upright
        (-1.44, 1.02, 0.98, False),  # 1: Anticipation cock
        (-0.98, 0.94, 1.04, False),  # 2: Pull start
        (-0.48, 0.82, 1.12, False),  # 3: Upper-mid (foreshortened toward viewer)
        (0.04,  0.74, 1.18, False),  # 4: Horizontal peak (closest to camera!)
        (0.58,  0.84, 1.10, False),  # 5: Lower-mid
        (1.12,  0.96, 1.02, False),  # 6: Bottom lock
        (1.28,  1.00, 1.05, True),   # 7: Overdrive bottom-stop + brass glint!
        (0.76,  0.88, 1.08, False),  # 8: Recoil lower-mid
        (0.12,  0.76, 1.16, False),  # 9: Recoil mid-forward
        (-0.68, 0.90, 1.06, False),  # 10: Recoil upper-mid
        (-1.39, 1.01, 0.99, False),  # 11: Slight top spring overshoot
    ]
    sheet = Image.new("RGBA", (48 * len(poses), 108), (0, 0, 0, 0))
    for i, pose in enumerate(poses):
        fr = draw_lever_frame(*pose)
        sheet.paste(fr, (i * 48, 0))
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    sheet.save(KIT_DIR / "lever_anim_sheet.png", "PNG")
    print(f"Saved lever_anim_sheet.png ({sheet.size[0]}x{sheet.size[1]}, {len(poses)} frames)")


# =============================================================================
# 2. UPGRADED 24x24 SHADED MAP ROOM ICONS
# =============================================================================
def build_map_icons():
    ICONS_DIR.mkdir(parents=True, exist_ok=True)
    S = 24

    # 1) icon_normal_combat.png — Crossed forged steel swords with brass crossguards
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    for diag in (0, 1):
        for i in range(4, 19):
            x = i if diag == 0 else (S - 1 - i)
            y = i
            if i < 15:
                put(px, S, S, x, y, STEEL_SPEC if i < 9 else STEEL_HI)
                put(px, S, S, x + (1 if diag == 0 else -1), y, STEEL_MID)
                put(px, S, S, x, y + 1, STEEL_DARK)
            elif i == 15:
                # Brass crossguard
                for g in range(-2, 3):
                    gx = x + (g if diag == 1 else -g)
                    gy = y + g
                    put(px, S, S, gx, gy, BRASS_HI if g <= 0 else BRASS_DARK)
            else:
                put(px, S, S, x, y, BRASS_DARK if i < 18 else GOLD_HI)
    add_outline(im).save(ICONS_DIR / "icon_normal_combat.png", "PNG")

    # 2) icon_elite_combat.png — Horned crimson demon skull with glowing golden eyes
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    # Horns
    for side in (-1, 1):
        cx = 11.5
        for k in range(6):
            hx = int(round(cx + side * (5 + k * 0.75)))
            hy = int(round(10 - k * 1.1))
            put(px, S, S, hx, hy, BRASS_HI if k > 2 else BRASS_MID)
            put(px, S, S, hx, hy + 1, BRASS_DARK)
    # Cranium
    draw_disk(px, S, S, 11.5, 11.5, 5.5, RUBY_MID)
    draw_disk(px, S, S, 11.0, 10.5, 4.2, RUBY_HI)
    draw_rect(px, S, S, 9, 15, 15, 19, RUBY_DARK)
    draw_rect(px, S, S, 10, 16, 14, 18, RUBY_MID)
    # Glowing eyes & nasal slit
    draw_rect(px, S, S, 8, 11, 10, 13, GOLD_SPEC)
    draw_rect(px, S, S, 14, 11, 16, 13, GOLD_SPEC)
    put(px, S, S, 11, 14, INK)
    put(px, S, S, 12, 14, INK)
    add_outline(im).save(ICONS_DIR / "icon_elite_combat.png", "PNG")

    # 3) icon_boss_combat.png — Crowned abyssal overlord skull
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    # Golden 3-prong crown
    draw_rect(px, S, S, 6, 6, 18, 9, GOLD_MID)
    draw_rect(px, S, S, 6, 3, 8, 7, GOLD_HI)
    draw_rect(px, S, S, 11, 2, 13, 7, GOLD_SPEC)
    draw_rect(px, S, S, 16, 3, 18, 7, GOLD_HI)
    put(px, S, S, 11, 6, RUBY_HI)
    put(px, S, S, 12, 6, RUBY_HI)
    # Pale bone skull
    BONE_HI = (242, 232, 212, 255)
    BONE_MID = (196, 180, 158, 255)
    BONE_DARK = (128, 112, 98, 255)
    draw_disk(px, S, S, 11.5, 13.0, 5.2, BONE_MID)
    draw_disk(px, S, S, 11.0, 12.0, 4.0, BONE_HI)
    draw_rect(px, S, S, 9, 17, 15, 21, BONE_DARK)
    draw_rect(px, S, S, 10, 17, 14, 20, BONE_MID)
    # Glowing crimson boss eyes + teeth
    draw_rect(px, S, S, 8, 12, 10, 14, RUBY_HI)
    draw_rect(px, S, S, 14, 12, 16, 14, RUBY_HI)
    put(px, S, S, 9, 12, GOLD_SPEC)
    put(px, S, S, 15, 12, GOLD_SPEC)
    for tx in (10, 12, 14):
        put(px, S, S, tx, 19, INK)
    add_outline(im).save(ICONS_DIR / "icon_boss_combat.png", "PNG")

    # 4) icon_treasure.png — Iron-bound oak treasure chest with golden gleam
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    WOOD_HI = (172, 112, 58, 255)
    WOOD_MID = (124, 74, 36, 255)
    WOOD_DARK = (76, 44, 22, 255)
    draw_rect(px, S, S, 4, 8, 20, 19, WOOD_MID)
    draw_rect(px, S, S, 5, 7, 19, 11, WOOD_HI)
    draw_rect(px, S, S, 4, 16, 20, 19, WOOD_DARK)
    # Brass bands & golden crack glow
    draw_rect(px, S, S, 6, 7, 8, 19, BRASS_MID)
    draw_rect(px, S, S, 16, 7, 18, 19, BRASS_MID)
    draw_rect(px, S, S, 4, 11, 20, 13, GOLD_HI)
    draw_rect(px, S, S, 10, 11, 14, 15, GOLD_SPEC)
    put(px, S, S, 11, 13, INK)
    put(px, S, S, 12, 13, INK)
    add_outline(im).save(ICONS_DIR / "icon_treasure.png", "PNG")

    # 5) icon_merchant.png — Cinched leather & crimson-ribbon gold coin pouch
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    BAG_HI = (196, 142, 78, 255)
    BAG_MID = (146, 96, 48, 255)
    BAG_DARK = (92, 56, 28, 255)
    draw_rect(px, S, S, 9, 4, 15, 8, BAG_HI)
    draw_disk(px, S, S, 11.5, 14.5, 6.0, BAG_MID)
    draw_disk(px, S, S, 10.5, 13.5, 4.2, BAG_HI)
    draw_rect(px, S, S, 8, 18, 16, 20, BAG_DARK)
    # Crimson tie ribbon + gleaming gold coin emblem
    draw_rect(px, S, S, 8, 8, 16, 10, RUBY_HI)
    draw_disk(px, S, S, 15.5, 16.5, 3.0, GOLD_HI)
    draw_disk(px, S, S, 15.0, 16.0, 1.8, GOLD_SPEC)
    add_outline(im).save(ICONS_DIR / "icon_merchant.png", "PNG")

    # 6) icon_rest.png — Stone-ringed campfire brazier with layered flame
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    # Crossed logs + stone base
    draw_rect(px, S, S, 5, 16, 19, 20, (112, 68, 36, 255))
    draw_rect(px, S, S, 6, 18, 18, 20, (74, 44, 24, 255))
    # Layered flame (crimson outer -> orange mid -> gold core -> white tip)
    draw_disk(px, S, S, 11.5, 13.0, 5.0, (216, 62, 32, 255))
    draw_rect(px, S, S, 9, 6, 15, 13, (238, 114, 34, 255))
    draw_rect(px, S, S, 10, 4, 14, 14, (252, 182, 48, 255))
    draw_rect(px, S, S, 11, 9, 13, 15, GOLD_SPEC)
    put(px, S, S, 12, 3, GOLD_HI)
    put(px, S, S, 7, 7, (255, 168, 56, 255))
    put(px, S, S, 16, 6, (255, 168, 56, 255))
    add_outline(im).save(ICONS_DIR / "icon_rest.png", "PNG")

    # 7) icon_prism.png — Faceted arcane violet-cyan crystal shard
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = im.load()
    for y in range(3, 21):
        half = (y - 3) * 0.72 if y <= 11 else (21 - y) * 0.65
        x0 = int(round(11.5 - half))
        x1 = int(round(12.5 + half))
        for x in range(x0, x1):
            if x < 11:
                c = (158, 236, 255, 255) if y < 12 else (92, 178, 232, 255)
            elif x == 11:
                c = (242, 252, 255, 255) if y < 13 else (146, 122, 242, 255)
            else:
                c = (168, 104, 242, 255) if y < 13 else (104, 58, 178, 255)
            put(px, S, S, x, y, c)
    add_outline(im).save(ICONS_DIR / "icon_prism.png", "PNG")
    print("Saved 7 upgraded 24x24 map room icons.")


# =============================================================================
# 3. 15 SHADED 16-BIT BIOME LANDMARK STAMPS (assets/sprites/map/landmarks/)
# =============================================================================
def build_biome_landmarks():
    LANDMARKS_DIR.mkdir(parents=True, exist_ok=True)

    def save_lm(name, im):
        add_outline(im, INK_SOFT).save(LANDMARKS_DIR / f"{name}.png", "PNG")

    # --- Floor 1: Ochre Badlands ---
    # Mesa with stratified rock layers & shadow
    im = Image.new("RGBA", (28, 20), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 28, 20, 6, 5, 22, 16, (166, 118, 72, 255))
    draw_rect(px, 28, 20, 3, 11, 25, 17, (148, 102, 60, 255))
    draw_rect(px, 28, 20, 7, 5, 21, 7, (206, 162, 108, 255))
    draw_rect(px, 28, 20, 5, 10, 23, 12, (186, 138, 86, 255))
    draw_rect(px, 28, 20, 15, 7, 22, 16, (118, 78, 46, 255))
    draw_rect(px, 28, 20, 2, 16, 26, 18, (108, 76, 48, 140))
    save_lm("f1_mesa", im)

    # Saguaro cactus with ribs & cast shadow
    im = Image.new("RGBA", (20, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 20, 22, 8, 4, 12, 18, (86, 146, 84, 255))
    draw_rect(px, 20, 22, 8, 4, 10, 18, (118, 178, 106, 255))
    draw_rect(px, 20, 22, 4, 8, 8, 12, (86, 146, 84, 255))
    draw_rect(px, 20, 22, 4, 7, 6, 11, (118, 178, 106, 255))
    draw_rect(px, 20, 22, 12, 10, 16, 14, (62, 112, 64, 255))
    draw_rect(px, 20, 22, 14, 7, 16, 13, (86, 146, 84, 255))
    draw_rect(px, 20, 22, 6, 18, 15, 20, (108, 76, 48, 130))
    save_lm("f1_cactus", im)

    # Weathered desert ruin arch
    im = Image.new("RGBA", (24, 20), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 24, 20, 4, 6, 8, 17, (176, 144, 102, 255))
    draw_rect(px, 24, 20, 16, 8, 20, 17, (148, 118, 82, 255))
    draw_rect(px, 24, 20, 3, 4, 14, 7, (202, 172, 126, 255))
    draw_rect(px, 24, 20, 4, 16, 21, 18, (108, 76, 48, 130))
    save_lm("f1_ruin", im)

    # --- Floor 2: Sunken Crypt ---
    im = Image.new("RGBA", (20, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 20, 22, 6, 6, 14, 18, (112, 118, 132, 255))
    draw_rect(px, 20, 22, 7, 4, 13, 7, (146, 152, 168, 255))
    draw_rect(px, 20, 22, 11, 6, 14, 18, (76, 82, 96, 255))
    draw_rect(px, 20, 22, 7, 15, 11, 18, (78, 132, 86, 255))
    save_lm("f2_grave", im)

    im = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 22, 22, 7, 5, 15, 18, (104, 110, 126, 255))
    draw_rect(px, 22, 22, 5, 16, 17, 19, (134, 140, 156, 255))
    draw_rect(px, 22, 22, 7, 5, 11, 16, (138, 144, 160, 255))
    save_lm("f2_pillar", im)

    im = Image.new("RGBA", (18, 20), (0, 0, 0, 0))
    px = im.load()
    draw_disk(px, 18, 20, 8.5, 12.0, 4.5, (86, 78, 108, 255))
    draw_rect(px, 18, 20, 6, 6, 12, 9, (124, 114, 148, 255))
    draw_rect(px, 18, 20, 6, 15, 12, 18, (64, 58, 84, 255))
    save_lm("f2_urn", im)

    # --- Floor 3: Frost Citadel ---
    im = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    px = im.load()
    for y in range(4, 18):
        w_half = max(1, (y - 3) // 3)
        draw_rect(px, 22, 22, 10 - w_half, y, 12 + w_half, y + 1, (118, 206, 242, 255))
        draw_rect(px, 22, 22, 10 - w_half, y, 11, y + 1, (196, 242, 255, 255))
    draw_rect(px, 22, 22, 5, 11, 8, 18, (88, 168, 212, 255))
    draw_rect(px, 22, 22, 14, 10, 17, 18, (72, 144, 192, 255))
    save_lm("f3_crystal", im)

    im = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    px = im.load()
    for tier, ty in enumerate((4, 8, 12)):
        for k in range(5):
            draw_rect(px, 22, 22, 10 - k - tier, ty + k, 12 + k + tier, ty + k + 1, (72, 118, 124, 255))
        draw_rect(px, 22, 22, 10 - tier, ty, 12 + tier, ty + 2, (220, 238, 248, 255))
    draw_rect(px, 22, 22, 9, 17, 13, 20, (92, 68, 52, 255))
    save_lm("f3_pine", im)

    im = Image.new("RGBA", (18, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 18, 22, 6, 5, 12, 19, (124, 152, 178, 255))
    draw_rect(px, 18, 22, 7, 3, 11, 6, (186, 214, 236, 255))
    put(px, 18, 22, 9, 10, (132, 232, 255, 255))
    put(px, 18, 22, 9, 13, (132, 232, 255, 255))
    save_lm("f3_obelisk", im)

    # --- Floor 4: Obsidian Vault ---
    im = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 22, 22, 6, 4, 16, 7, GOLD_HI)
    draw_rect(px, 22, 22, 8, 7, 14, 17, (76, 68, 92, 255))
    draw_rect(px, 22, 22, 8, 7, 11, 17, (112, 102, 132, 255))
    draw_rect(px, 22, 22, 6, 17, 16, 20, GOLD_MID)
    save_lm("f4_column", im)

    im = Image.new("RGBA", (20, 22), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 20, 22, 6, 4, 14, 19, (56, 46, 72, 255))
    draw_rect(px, 20, 22, 7, 5, 10, 18, (88, 74, 112, 255))
    draw_rect(px, 20, 22, 9, 8, 11, 15, GOLD_HI)
    save_lm("f4_monolith", im)

    im = Image.new("RGBA", (22, 16), (0, 0, 0, 0))
    px = im.load()
    draw_disk(px, 22, 16, 11.0, 10.5, 5.5, GOLD_MID)
    draw_disk(px, 22, 16, 9.5, 9.5, 3.5, GOLD_HI)
    draw_disk(px, 22, 16, 13.5, 10.0, 3.0, GOLD_HI)
    put(px, 22, 16, 9, 8, GOLD_SPEC)
    put(px, 22, 16, 13, 9, GOLD_SPEC)
    save_lm("f4_coins", im)

    # --- Floor 5: Abyssal Throne ---
    im = Image.new("RGBA", (26, 18), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 26, 18, 4, 8, 22, 12, (62, 26, 36, 255))
    draw_rect(px, 26, 18, 6, 9, 20, 11, (226, 76, 38, 255))
    draw_rect(px, 26, 18, 9, 9, 17, 10, (255, 188, 64, 255))
    save_lm("f5_magma", im)

    im = Image.new("RGBA", (20, 22), (0, 0, 0, 0))
    px = im.load()
    for y in range(4, 19):
        hw = max(1, (y - 3) // 3)
        draw_rect(px, 20, 22, 9 - hw, y, 11 + hw, y + 1, (64, 42, 74, 255))
        draw_rect(px, 20, 22, 9 - hw, y, 10, y + 1, (108, 66, 128, 255))
    put(px, 20, 22, 10, 8, (232, 72, 118, 255))
    save_lm("f5_spire", im)

    im = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
    px = im.load()
    draw_rect(px, 20, 20, 5, 5, 15, 17, (78, 56, 86, 255))
    draw_rect(px, 20, 20, 6, 6, 10, 16, (112, 82, 124, 255))
    draw_rect(px, 20, 20, 8, 8, 12, 10, (242, 96, 148, 255))
    draw_rect(px, 20, 20, 9, 11, 11, 14, (242, 96, 148, 255))
    save_lm("f5_tablet", im)

    print("Saved 15 shaded 16-bit biome landmark stamps.")


if __name__ == "__main__":
    build_lever_sheet()
    build_map_icons()
    build_biome_landmarks()
