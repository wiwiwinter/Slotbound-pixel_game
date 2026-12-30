#!/usr/bin/env python3
"""Revamps all 16 remaining low-res / low-color UI & reward icons in
assets/sprites/ui/ and assets/sprites/ui/icons/ into rich 24x24 multi-tone
16-bit dark-fantasy pixel art matching items/, relics/, and symbols/.
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets" / "sprites" / "ui"
ICONS_DIR = UI_DIR / "icons"

INK = (20, 15, 28, 255)

# Rich 5-tone dark-fantasy pixel-art ramps
GOLD = [
    (96, 54, 16, 255),
    (164, 102, 24, 255),
    (224, 158, 42, 255),
    (252, 212, 92, 255),
    (255, 246, 198, 255),
]
STEEL = [
    (46, 48, 64, 255),
    (86, 94, 118, 255),
    (142, 154, 180, 255),
    (198, 212, 234, 255),
    (242, 248, 255, 255),
]
RUBY = [
    (74, 14, 26, 255),
    (138, 24, 42, 255),
    (204, 44, 58, 255),
    (244, 96, 104, 255),
    (255, 206, 204, 255),
]
EMERALD = [
    (18, 56, 36, 255),
    (32, 104, 62, 255),
    (56, 168, 96, 255),
    (114, 226, 142, 255),
    (210, 255, 214, 255),
]
ARCANE = [
    (42, 24, 88, 255),
    (86, 52, 158, 255),
    (138, 94, 222, 255),
    (118, 204, 248, 255),
    (232, 248, 255, 255),
]
WOOD = [
    (46, 24, 18, 255),
    (84, 48, 28, 255),
    (126, 76, 42, 255),
    (168, 108, 62, 255),
    (210, 148, 92, 255),
]
BONE = [
    (78, 68, 76, 255),
    (132, 120, 124, 255),
    (186, 174, 168, 255),
    (228, 218, 206, 255),
    (252, 246, 236, 255),
]
FIRE = [
    (132, 24, 24, 255),
    (208, 62, 28, 255),
    (246, 134, 34, 255),
    (255, 208, 74, 255),
    (255, 250, 206, 255),
]


def new_im(w=24, h=24):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(px, w, h, x, y, c):
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = c


def rect(px, w, h, x0, y0, x1, y1, c):
    for y in range(max(0, y0), min(h, y1)):
        for x in range(max(0, x0), min(w, x1)):
            px[x, y] = c


def disk(px, w, h, cx, cy, r, c):
    r2 = r * r
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                put(px, w, h, x, y, c)


def outline(im: Image.Image, col=INK) -> Image.Image:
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


def make_gear_relic() -> Image.Image:
    """Ornate golden ruby-inlaid chalice/ring amulet (replaces flat purple gear_relic.png)."""
    im = new_im()
    px = im.load()
    # Gold ring band (elliptical shaded torus)
    for y in range(6, 21):
        for x in range(4, 20):
            dx = (x - 11.5) / 6.8
            dy = (y - 13.5) / 5.8
            d = math.sqrt(dx * dx + dy * dy)
            if 0.62 <= d <= 1.02:
                shade = -dx * 0.5 - dy * 0.6
                if shade > 0.45:
                    c = GOLD[4]
                elif shade > 0.15:
                    c = GOLD[3]
                elif shade > -0.2:
                    c = GOLD[2]
                elif shade > -0.5:
                    c = GOLD[1]
                else:
                    c = GOLD[0]
                px[x, y] = c
    # Ornate bezel crown setting on top of ring
    rect(px, 24, 24, 7, 4, 17, 11, GOLD[1])
    rect(px, 24, 24, 8, 3, 16, 10, GOLD[2])
    rect(px, 24, 24, 8, 3, 15, 5, GOLD[3])
    # Faceted glowing ruby gem inside setting
    rect(px, 24, 24, 9, 4, 15, 9, RUBY[1])
    rect(px, 24, 24, 9, 4, 14, 8, RUBY[2])
    rect(px, 24, 24, 9, 4, 13, 6, RUBY[3])
    rect(px, 24, 24, 10, 4, 12, 6, RUBY[4])
    # Prongs & sparkle
    for rx, ry in [(8, 4), (15, 4), (8, 9), (15, 9)]:
        put(px, 24, 24, rx, ry, GOLD[4])
    put(px, 24, 24, 11, 2, GOLD[4])
    return outline(im)


def make_icon_coin() -> Image.Image:
    """Gleaming 16-bit stamped gold sovereign coin."""
    im = new_im()
    px = im.load()
    cx, cy = 11.5, 11.5
    for y in range(24):
        for x in range(24):
            d = math.hypot(x - cx, y - cy)
            if d <= 8.8:
                light = -(x - cx) * 0.08 - (y - cy) * 0.09
                if d >= 7.0:
                    # Raised outer rim
                    c = GOLD[4] if light > 0.35 else (GOLD[3] if light > 0.0 else (GOLD[1] if light > -0.4 else GOLD[0]))
                elif d >= 6.0:
                    # Recessed inner groove
                    c = GOLD[0] if light < 0.1 else GOLD[1]
                else:
                    c = GOLD[3] if light > 0.25 else (GOLD[2] if light > -0.2 else GOLD[1])
                px[x, y] = c
    # Embossed crown / diamond crest in center
    rect(px, 24, 24, 9, 12, 15, 15, GOLD[3])
    rect(px, 24, 24, 8, 9, 10, 13, GOLD[4])
    rect(px, 24, 24, 11, 8, 13, 13, GOLD[4])
    rect(px, 24, 24, 14, 9, 16, 13, GOLD[3])
    rect(px, 24, 24, 9, 15, 15, 16, GOLD[0])
    # Specular glint
    put(px, 24, 24, 7, 6, GOLD[4])
    put(px, 24, 24, 8, 6, GOLD[4])
    put(px, 24, 24, 7, 7, GOLD[4])
    return outline(im)


def make_icon_shield() -> Image.Image:
    """Riveted steel & antique-gold heater shield."""
    im = new_im()
    px = im.load()
    for y in range(3, 22):
        # Tapered medieval heater shield silhouette
        if y <= 11:
            half_w = 8
        else:
            half_w = max(1, int(round(8.0 * (1.0 - ((y - 11.0) / 10.5) ** 1.35))))
        x0, x1 = 12 - half_w, 12 + half_w
        for x in range(x0, x1):
            is_rim = (y <= 4 or x <= x0 + 1 or x >= x1 - 2 or y >= 20)
            if is_rim:
                c = GOLD[3] if (x < 12 and y < 12) else (GOLD[2] if y < 15 else GOLD[1])
            else:
                # Brushed steel left bright, right shaded
                if x < 11:
                    c = STEEL[3] if y < 10 else STEEL[2]
                elif x == 11:
                    c = STEEL[4] if y < 11 else STEEL[2]
                else:
                    c = STEEL[1] if y < 13 else STEEL[0]
            px[x, y] = c
    # Central gold cross-emblem + specular boss
    rect(px, 24, 24, 11, 5, 13, 18, GOLD[2])
    rect(px, 24, 24, 11, 5, 12, 16, GOLD[3])
    rect(px, 24, 24, 6, 9, 18, 11, GOLD[2])
    rect(px, 24, 24, 6, 9, 16, 10, GOLD[3])
    rect(px, 24, 24, 11, 9, 13, 11, GOLD[4])
    return outline(im)


def make_icon_settings_gear() -> Image.Image:
    """Forged antique-brass 8-tooth clockwork gear with dark iron hub."""
    im = new_im()
    px = im.load()
    cx, cy = 11.5, 11.5
    for y in range(24):
        for x in range(24):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            tooth = math.cos(ang * 8.0) > 0.25
            outer_r = 9.2 if tooth else 7.2
            if 3.2 <= d <= outer_r:
                light = -dx * 0.08 - dy * 0.09
                if d < 4.5:
                    c = STEEL[1] if light > 0 else STEEL[0]
                elif light > 0.35:
                    c = GOLD[4]
                elif light > 0.05:
                    c = GOLD[3]
                elif light > -0.25:
                    c = GOLD[2]
                elif light > -0.55:
                    c = GOLD[1]
                else:
                    c = GOLD[0]
                px[x, y] = c
    return outline(im)


def make_icon_book() -> Image.Image:
    """Leather-bound open grimoire with parchment pages, ink runes & crimson ribbon."""
    im = new_im()
    px = im.load()
    # Dark leather cover
    rect(px, 24, 24, 3, 6, 21, 19, WOOD[0])
    rect(px, 24, 24, 4, 7, 20, 18, RUBY[1])
    rect(px, 24, 24, 4, 17, 20, 19, GOLD[1])
    # Left & right curved parchment pages
    for side in (-1, 1):
        for i in range(7):
            x = (11 - i) if side < 0 else (12 + i)
            arch = 1 if (1 <= i <= 5) else 0
            y0 = 6 - arch
            y1 = 16 - arch
            for y in range(y0, y1):
                if i == 0:
                    c = BONE[1]  # Spine shadow
                elif side < 0:
                    c = BONE[4] if y < 10 else BONE[3]
                else:
                    c = BONE[3] if y < 10 else BONE[2]
                px[x, y] = c
    # Tiny ink rune lines on pages
    for ly in (8, 10, 12):
        rect(px, 24, 24, 6, ly, 10, ly + 1, WOOD[1])
        rect(px, 24, 24, 14, ly, 18, ly + 1, WOOD[1])
    # Crimson bookmark ribbon hanging from spine
    rect(px, 24, 24, 11, 14, 13, 21, RUBY[2])
    put(px, 24, 24, 11, 15, RUBY[3])
    put(px, 24, 24, 12, 20, RUBY[1])
    return outline(im)


def make_icon_sanctuary() -> Image.Image:
    """Gothic stone sanctuary temple with emerald brazier hearth & gilded roof."""
    im = new_im()
    px = im.load()
    # Stepped stone base
    rect(px, 24, 24, 3, 18, 21, 21, STEEL[1])
    rect(px, 24, 24, 4, 17, 20, 19, STEEL[2])
    rect(px, 24, 24, 4, 17, 19, 18, STEEL[3])
    # Dark sanctuary interior + glowing emerald altar hearth
    rect(px, 24, 24, 6, 9, 18, 17, (24, 18, 34, 255))
    rect(px, 24, 24, 9, 11, 15, 17, EMERALD[1])
    rect(px, 24, 24, 10, 12, 14, 17, EMERALD[2])
    rect(px, 24, 24, 11, 12, 13, 15, EMERALD[4])
    # 4 fluted marble/stone columns
    for cx in (5, 8, 15, 18):
        rect(px, 24, 24, cx, 9, cx + 2, 17, STEEL[2])
        rect(px, 24, 24, cx, 9, cx + 1, 17, STEEL[3])
    # Gilded triangular pediment roof
    for row in range(6):
        x0 = 3 + row
        x1 = 21 - row
        y = 8 - row
        rect(px, 24, 24, x0, y, x1, y + 1, GOLD[2] if row < 4 else GOLD[3])
    rect(px, 24, 24, 4, 8, 20, 9, GOLD[1])
    rect(px, 24, 24, 11, 2, 13, 4, GOLD[4])
    return outline(im)


def make_icon_heart() -> Image.Image:
    """Glossy faceted ruby heart crystal."""
    im = new_im()
    px = im.load()
    for y in range(4, 21):
        for x in range(3, 21):
            nx = (x - 11.5) / 6.6
            ny = -(y - 12.2) / 6.2
            # Heart implicit equation
            eq = (nx * nx + ny * ny - 1.0) ** 3 - nx * nx * (ny ** 3)
            if eq <= 0.0:
                light = -nx * 0.5 + ny * 0.6
                if light > 0.55:
                    c = RUBY[4]
                elif light > 0.15:
                    c = RUBY[3]
                elif light > -0.25:
                    c = RUBY[2]
                elif light > -0.55:
                    c = RUBY[1]
                else:
                    c = RUBY[0]
                px[x, y] = c
    rect(px, 24, 24, 7, 7, 9, 9, RUBY[4])
    return outline(im)


def make_icon_skull(with_crown: bool = False) -> Image.Image:
    """Richly shaded bone skull (optionally with 5-point jeweled gold boss crown)."""
    im = new_im()
    px = im.load()
    cy_off = 2 if with_crown else 0
    # Cranium dome
    disk(px, 24, 24, 11.5, 9.5 + cy_off, 6.2, BONE[2])
    disk(px, 24, 24, 10.5, 8.2 + cy_off, 4.8, BONE[3])
    disk(px, 24, 24, 9.6, 7.2 + cy_off, 2.5, BONE[4])
    # Cheekbones & jaw
    rect(px, 24, 24, 7, 13 + cy_off, 17, 17 + cy_off, BONE[2])
    rect(px, 24, 24, 8, 16 + cy_off, 16, 19 + cy_off, BONE[1])
    # Teeth notches
    for tx in (9, 11, 13, 15):
        put(px, 24, 24, tx, 17 + cy_off, BONE[3])
        put(px, 24, 24, tx, 18 + cy_off, INK)
    # Recessed dark eye sockets + ruby glint
    rect(px, 24, 24, 7, 10 + cy_off, 10, 13 + cy_off, INK)
    rect(px, 24, 24, 14, 10 + cy_off, 17, 13 + cy_off, INK)
    if with_crown:
        put(px, 24, 24, 8, 11 + cy_off, RUBY[3])
        put(px, 24, 24, 15, 11 + cy_off, RUBY[3])
    else:
        put(px, 24, 24, 8, 11 + cy_off, RUBY[2])
        put(px, 24, 24, 15, 11 + cy_off, RUBY[2])
    # Nasal cavity
    rect(px, 24, 24, 11, 13 + cy_off, 13, 15 + cy_off, INK)

    if with_crown:
        # 5-point jeweled gold crown sitting atop cranium
        rect(px, 24, 24, 6, 5, 18, 8, GOLD[2])
        rect(px, 24, 24, 6, 6, 18, 8, GOLD[1])
        for px_c, ph in [(6, 3), (9, 2), (11, 1), (14, 2), (17, 3)]:
            rect(px, 24, 24, px_c, ph, px_c + 2, 6, GOLD[3])
            put(px, 24, 24, px_c, ph, GOLD[4])
        # Center ruby jewel
        rect(px, 24, 24, 11, 5, 13, 7, RUBY[3])
        put(px, 24, 24, 11, 5, RUBY[4])
    return outline(im)


def make_icon_crossed_swords() -> Image.Image:
    """Rich shaded crossed knight's broadswords with beveled steel blades & gilded hilts."""
    im = new_im()
    px = im.load()

    def draw_blade(flip: bool):
        for i in range(13):
            x = (19 - i) if not flip else (4 + i)
            y = 4 + i
            # Wide 3px beveled steel blade
            put(px, 24, 24, x, y, STEEL[3] if not flip else STEEL[2])
            put(px, 24, 24, x - 1 if not flip else x + 1, y, STEEL[4] if i < 9 else STEEL[3])
            put(px, 24, 24, x, y + 1, STEEL[1])
        # Gilded crossguard
        gx = 7 if not flip else 16
        gy = 16
        for d in range(-2, 3):
            cx = gx + d
            cy = gy + (d if not flip else -d)
            put(px, 24, 24, cx, cy, GOLD[3] if d <= 0 else GOLD[1])
            put(px, 24, 24, cx, cy + 1, GOLD[0])
        # Leather grip & ruby pommel
        hx = 5 if not flip else 18
        hy = 18
        put(px, 24, 24, hx + (1 if not flip else -1), hy - 1, WOOD[2])
        put(px, 24, 24, hx, hy, WOOD[1])
        rect(px, 24, 24, hx - 1, hy + 1, hx + 1, hy + 3, GOLD[2])
        put(px, 24, 24, hx, hy + 1, RUBY[3])

    draw_blade(True)
    draw_blade(False)
    return outline(im)


def make_icon_elite_demon() -> Image.Image:
    """Fierce shaded horned crimson demon crest with curved bone horns & golden eyes."""
    im = new_im()
    px = im.load()
    # Curved bone horns
    for side in (-1, 1):
        for t in range(8):
            hx = int(round(11.5 + side * (5.0 + t * 0.55)))
            hy = int(round(10.0 - t * 0.95 + (t * t) * 0.04))
            rect(px, 24, 24, hx, hy, hx + 2, hy + 2, BONE[3] if t > 3 else BONE[2])
            if t == 7:
                put(px, 24, 24, hx, hy, BONE[4])
    # Sculpted crimson demon head
    disk(px, 24, 24, 11.5, 13.0, 5.8, RUBY[1])
    disk(px, 24, 24, 11.0, 12.0, 4.6, RUBY[2])
    disk(px, 24, 24, 10.2, 10.8, 2.5, RUBY[3])
    # Pointed chin / jaw
    rect(px, 24, 24, 9, 17, 15, 20, RUBY[1])
    rect(px, 24, 24, 10, 19, 14, 21, RUBY[0])
    # Fierce slanted golden-amber eyes
    rect(px, 24, 24, 8, 12, 11, 14, INK)
    rect(px, 24, 24, 13, 12, 16, 14, INK)
    put(px, 24, 24, 9, 12, GOLD[4])
    put(px, 24, 24, 10, 13, GOLD[3])
    put(px, 24, 24, 14, 12, GOLD[4])
    put(px, 24, 24, 13, 13, GOLD[3])
    # Fangs
    put(px, 24, 24, 9, 17, BONE[4])
    put(px, 24, 24, 14, 17, BONE[4])
    return outline(im)


def make_icon_merchant_pouch() -> Image.Image:
    """Plump stitched leather coin pouch tied with crimson cord & gleaming gold coins."""
    im = new_im()
    px = im.load()
    # Pouch ruffled top
    rect(px, 24, 24, 8, 4, 15, 8, WOOD[2])
    rect(px, 24, 24, 9, 4, 13, 7, WOOD[3])
    # Plump round leather body
    disk(px, 24, 24, 11.0, 14.2, 6.2, WOOD[1])
    disk(px, 24, 24, 10.2, 13.4, 5.0, WOOD[2])
    disk(px, 24, 24, 9.2, 12.2, 3.0, WOOD[3])
    put(px, 24, 24, 8, 11, WOOD[4])
    # Crimson drawstring cord + bow
    rect(px, 24, 24, 8, 8, 15, 10, RUBY[2])
    rect(px, 24, 24, 9, 8, 13, 9, RUBY[3])
    put(px, 24, 24, 15, 9, RUBY[3])
    put(px, 24, 24, 16, 10, RUBY[2])
    # Gleaming gold coins piled beside pouch
    disk(px, 24, 24, 16.5, 17.5, 3.0, GOLD[2])
    disk(px, 24, 24, 16.0, 17.0, 2.0, GOLD[3])
    put(px, 24, 24, 15, 16, GOLD[4])
    disk(px, 24, 24, 13.5, 19.0, 2.2, GOLD[2])
    put(px, 24, 24, 13, 18, GOLD[4])
    return outline(im)


def make_icon_treasure_chest() -> Image.Image:
    """Ornate oak & brass dungeon treasure chest with glowing golden lid seam."""
    im = new_im()
    px = im.load()
    # Rounded chest lid (y=5..11)
    rect(px, 24, 24, 5, 5, 19, 11, WOOD[2])
    rect(px, 24, 24, 6, 5, 18, 7, WOOD[3])
    rect(px, 24, 24, 4, 7, 20, 11, WOOD[2])
    # Glowing gold seam
    rect(px, 24, 24, 4, 11, 20, 13, GOLD[4])
    # Chest base (y=13..20)
    rect(px, 24, 24, 4, 13, 20, 20, WOOD[1])
    rect(px, 24, 24, 5, 13, 19, 18, WOOD[2])
    # Brass corner & vertical bands
    for bx in (4, 8, 15, 19):
        rect(px, 24, 24, bx, 6, bx + 1, 20, GOLD[2])
        rect(px, 24, 24, bx, 6, bx + 1, 11, GOLD[3])
    rect(px, 24, 24, 4, 19, 20, 20, GOLD[1])
    # Center golden lock plate
    rect(px, 24, 24, 10, 10, 14, 15, GOLD[2])
    rect(px, 24, 24, 10, 10, 13, 13, GOLD[3])
    put(px, 24, 24, 11, 12, INK)
    put(px, 24, 24, 12, 12, INK)
    return outline(im)


def make_icon_rest_campfire() -> Image.Image:
    """Warm crackling sanctuary campfire with crossed charred logs & layered flames."""
    im = new_im()
    px = im.load()
    # Crossed charred logs at base
    for i in range(12):
        put(px, 24, 24, 5 + i, 18 + (i // 4) - 1, WOOD[1])
        put(px, 24, 24, 5 + i, 19 + (i // 4) - 1, WOOD[0])
        put(px, 24, 24, 18 - i, 18 + (i // 4) - 1, WOOD[2])
        put(px, 24, 24, 18 - i, 19 + (i // 4) - 1, WOOD[0])
    # Layered 5-tone fire silhouette
    for y in range(4, 19):
        t = (y - 4.0) / 14.0
        half_w = int(round(math.sin(t * math.pi * 0.85) * 6.5))
        sway = int(round(math.sin(t * 4.5) * 1.1))
        for x in range(12 - half_w + sway, 12 + half_w + sway + 1):
            dist_c = abs(x - (12 + sway)) / max(1.0, float(half_w))
            if t > 0.45 and dist_c < 0.35:
                c = FIRE[4]
            elif t > 0.30 and dist_c < 0.60:
                c = FIRE[3]
            elif dist_c < 0.82:
                c = FIRE[2]
            else:
                c = FIRE[1] if t > 0.25 else FIRE[0]
            put(px, 24, 24, x, y, c)
    # Floating ember sparks
    put(px, 24, 24, 8, 4, FIRE[3])
    put(px, 24, 24, 16, 6, FIRE[4])
    return outline(im)


def make_icon_prism() -> Image.Image:
    """Faceted arcane crystal prism (amethyst + cyan facets + white specular star)."""
    im = new_im()
    px = im.load()
    for y in range(3, 21):
        dy = abs(y - 11.5)
        half_w = max(0, int(round((9.0 - dy) * 0.72)))
        for x in range(12 - half_w, 12 + half_w + 1):
            if y < 11:
                c = ARCANE[4] if x < 10 else (ARCANE[3] if x < 12 else ARCANE[2])
            else:
                c = ARCANE[2] if x < 12 else (ARCANE[1] if x < 15 else ARCANE[0])
            px[x, y] = c
    # Crisp inner facet highlight edge
    for y in range(5, 19):
        put(px, 24, 24, 12, y, ARCANE[4] if y < 11 else ARCANE[3])
    rect(px, 24, 24, 9, 8, 11, 10, ARCANE[4])
    return outline(im)


def make_icon_heal_vial() -> Image.Image:
    """24x24 emerald healing elixir vial with cork stopper & specular glass gleam."""
    im = new_im()
    px = im.load()
    # Cork stopper & glass neck
    rect(px, 24, 24, 10, 3, 14, 6, WOOD[3])
    rect(px, 24, 24, 11, 3, 13, 5, WOOD[4])
    rect(px, 24, 24, 9, 6, 15, 9, STEEL[3])
    rect(px, 24, 24, 10, 6, 13, 9, STEEL[4])
    # Rounded flask belly filled with glowing emerald potion
    disk(px, 24, 24, 11.5, 14.5, 6.2, EMERALD[1])
    disk(px, 24, 24, 11.0, 14.0, 5.2, EMERALD[2])
    disk(px, 24, 24, 10.2, 12.8, 3.2, EMERALD[3])
    # Upper glass air gap + bright crescent reflection
    rect(px, 24, 24, 8, 9, 16, 11, STEEL[2])
    rect(px, 24, 24, 9, 9, 14, 11, STEEL[4])
    rect(px, 24, 24, 7, 12, 9, 15, EMERALD[4])
    put(px, 24, 24, 8, 11, STEEL[4])
    return outline(im)


def make_icon_forge_anvil() -> Image.Image:
    """24x24 forged iron blacksmith anvil with glowing ember hammer."""
    im = new_im()
    px = im.load()
    # Anvil horn & top face
    rect(px, 24, 24, 4, 11, 20, 15, STEEL[2])
    rect(px, 24, 24, 6, 10, 19, 12, STEEL[3])
    rect(px, 24, 24, 7, 10, 16, 11, STEEL[4])
    rect(px, 24, 24, 3, 11, 6, 13, STEEL[1])
    # Waist & heavy flared base
    rect(px, 24, 24, 9, 15, 16, 18, STEEL[1])
    rect(px, 24, 24, 6, 18, 19, 21, STEEL[0])
    rect(px, 24, 24, 7, 18, 18, 20, STEEL[1])
    # Hammer resting diagonally on anvil
    for i in range(6):
        put(px, 24, 24, 13 + i, 9 - i, WOOD[2])
        put(px, 24, 24, 14 + i, 9 - i, WOOD[3])
    rect(px, 24, 24, 9, 4, 15, 9, GOLD[2])
    rect(px, 24, 24, 10, 4, 14, 7, GOLD[3])
    put(px, 24, 24, 10, 4, GOLD[4])
    return outline(im)


def make_icon_blood_altar() -> Image.Image:
    """24x24 ornate dark-iron sacrificial chalice brimming with glowing crimson blood."""
    im = new_im()
    px = im.load()
    # Chalice bowl
    rect(px, 24, 24, 5, 5, 19, 11, STEEL[1])
    rect(px, 24, 24, 6, 6, 18, 12, STEEL[2])
    rect(px, 24, 24, 7, 11, 17, 14, STEEL[1])
    # Glowing crimson blood pool & drip
    rect(px, 24, 24, 6, 5, 18, 8, RUBY[2])
    rect(px, 24, 24, 7, 5, 15, 7, RUBY[3])
    rect(px, 24, 24, 8, 5, 12, 6, RUBY[4])
    rect(px, 24, 24, 15, 8, 17, 12, RUBY[2])
    put(px, 24, 24, 15, 12, RUBY[3])
    # Ornate stem & gilded base
    rect(px, 24, 24, 10, 14, 14, 18, STEEL[1])
    rect(px, 24, 24, 11, 14, 13, 18, STEEL[3])
    rect(px, 24, 24, 7, 18, 17, 21, GOLD[1])
    rect(px, 24, 24, 8, 18, 16, 20, GOLD[2])
    rect(px, 24, 24, 9, 18, 14, 19, GOLD[3])
    return outline(im)


def make_icon_upgrade_emblem() -> Image.Image:
    """24x24 gilded winged ascension chevron / relic star emblem."""
    im = new_im()
    px = im.load()
    # Central upward golden spear/arrow
    for row in range(11):
        hw = min(5, row // 2 + 1) if row < 8 else 2
        y = 4 + row
        rect(px, 24, 24, 12 - hw, y, 12 + hw, y + 1, GOLD[2])
        rect(px, 24, 24, 12 - hw, y, 12, y + 1, GOLD[3])
    rect(px, 24, 24, 10, 15, 14, 20, GOLD[1])
    rect(px, 24, 24, 11, 15, 13, 20, GOLD[3])
    # Side wings
    for i in range(4):
        rect(px, 24, 24, 4 + i, 10 + i, 8 + i, 13 + i, GOLD[2])
        rect(px, 24, 24, 16 - i, 10 + i, 20 - i, 13 + i, GOLD[1])
    # Center glowing arcane crystal core
    rect(px, 24, 24, 10, 9, 14, 13, ARCANE[3])
    rect(px, 24, 24, 11, 9, 13, 11, ARCANE[4])
    put(px, 24, 24, 11, 4, GOLD[4])
    return outline(im)


def main() -> None:
    targets = {
        UI_DIR / "gear_relic.png": make_gear_relic(),
        UI_DIR / "icon_coin.png": make_icon_coin(),
        UI_DIR / "icon_shield.png": make_icon_shield(),
        UI_DIR / "icon_settings_gear.png": make_icon_settings_gear(),
        UI_DIR / "icon_book.png": make_icon_book(),
        UI_DIR / "icon_sanctuary.png": make_icon_sanctuary(),
        UI_DIR / "icon_heart.png": make_icon_heart(),
        UI_DIR / "icon_skull_small.png": make_icon_skull(with_crown=False),
        UI_DIR / "icon_swords.png": make_icon_crossed_swords(),
        ICONS_DIR / "icon_normal_combat.png": make_icon_crossed_swords(),
        ICONS_DIR / "icon_elite_combat.png": make_icon_elite_demon(),
        ICONS_DIR / "icon_boss_combat.png": make_icon_skull(with_crown=True),
        ICONS_DIR / "icon_merchant.png": make_icon_merchant_pouch(),
        ICONS_DIR / "icon_treasure.png": make_icon_treasure_chest(),
        ICONS_DIR / "icon_rest.png": make_icon_rest_campfire(),
        ICONS_DIR / "icon_prism.png": make_icon_prism(),
        ICONS_DIR / "icon_heal.png": make_icon_heal_vial(),
        ICONS_DIR / "icon_forge.png": make_icon_forge_anvil(),
        ICONS_DIR / "icon_blood_altar.png": make_icon_blood_altar(),
        ICONS_DIR / "icon_upgrade.png": make_icon_upgrade_emblem(),
    }
    for path, im in targets.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        im.save(path)
    print(f"Revamped {len(targets)} UI & reward icons to rich 24x24 16-bit shaded pixel art.")


if __name__ == "__main__":
    main()
