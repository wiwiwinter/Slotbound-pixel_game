"""Generate 7 high-craft 16-bit SNES/GBA RPG Overworld Map Landmarks for Devil's Gamble.

Features 5-tone hue-shifted color ramps, beveled masonry brickwork, organic shading,
ambient warm bounce light, canonical #140F1C 1px dark outlines, and 100% transparent ground:
  - assets/sprites/map/nodes/landmark_combat.png   (48x48) Medieval Raider Outpost & War Standard
  - assets/sprites/map/nodes/landmark_elite.png    (48x48) Obsidian Horned Skull Keep
  - assets/sprites/map/nodes/landmark_boss.png     (60x60) Monumental Demon Citadel Gate
  - assets/sprites/map/nodes/landmark_rest.png     (48x48) Stitched Canvas Pavilion & Campfire
  - assets/sprites/map/nodes/landmark_merchant.png (48x48) Wandering Broker Bazaar Stall
  - assets/sprites/map/nodes/landmark_treasure.png (48x48) Gilded Reliquary Chest on Carved Dais
  - assets/sprites/map/nodes/landmark_mystery.png  (48x48) Floating Arcane Waystone & Rune Circle
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "sprites" / "map" / "nodes"
OUT_DIR.mkdir(parents=True, exist_ok=True)

INK = (20, 15, 28, 255)
TRANSP = (0, 0, 0, 0)

# Hue-shifted 16-bit ramps (cool shadows -> rich midtones -> warm highlights)
STONE_0 = (38, 33, 52, 255)
STONE_1 = (64, 57, 78, 255)
STONE_2 = (98, 90, 112, 255)
STONE_3 = (142, 134, 152, 255)
STONE_4 = (192, 186, 198, 255)

OBSID_0 = (26, 20, 38, 255)
OBSID_1 = (46, 38, 64, 255)
OBSID_2 = (74, 62, 98, 255)
OBSID_3 = (110, 96, 136, 255)

SAND_0 = (110, 78, 48, 255)
SAND_1 = (154, 116, 74, 255)
SAND_2 = (196, 158, 108, 255)
SAND_3 = (232, 202, 152, 255)

WOOD_0 = (56, 32, 22, 255)
WOOD_1 = (92, 54, 32, 255)
WOOD_2 = (134, 84, 48, 255)
WOOD_3 = (176, 120, 72, 255)

GOLD_0 = (116, 64, 18, 255)
GOLD_1 = (178, 112, 28, 255)
GOLD_2 = (232, 174, 52, 255)
GOLD_3 = (255, 222, 108, 255)
GOLD_4 = (255, 250, 210, 255)

CRIM_0 = (82, 18, 30, 255)
CRIM_1 = (138, 28, 40, 255)
CRIM_2 = (194, 46, 54, 255)
CRIM_3 = (238, 92, 82, 255)

STEEL_0 = (62, 70, 92, 255)
STEEL_1 = (108, 120, 146, 255)
STEEL_2 = (164, 178, 202, 255)
STEEL_3 = (228, 236, 250, 255)

CANV_0 = (126, 98, 74, 255)
CANV_1 = (176, 146, 110, 255)
CANV_2 = (222, 198, 156, 255)
CANV_3 = (250, 238, 206, 255)

FIRE_0 = (164, 38, 20, 255)
FIRE_1 = (224, 88, 24, 255)
FIRE_2 = (250, 162, 42, 255)
FIRE_3 = (255, 226, 94, 255)
FIRE_4 = (255, 252, 218, 255)

BONE_0 = (118, 108, 104, 255)
BONE_1 = (172, 162, 152, 255)
BONE_2 = (220, 212, 198, 255)
BONE_3 = (248, 244, 232, 255)

ARC_0 = (64, 32, 122, 255)
ARC_1 = (124, 66, 206, 255)
ARC_2 = (182, 124, 250, 255)
CYAN_1 = (78, 186, 236, 255)
CYAN_2 = (158, 236, 255, 255)
CYAN_3 = (238, 252, 255, 255)

EMER_1 = (44, 158, 92, 255)
EMER_2 = (102, 224, 142, 255)


def new_canvas(w: int = 48, h: int = 48) -> Image.Image:
    return Image.new("RGBA", (w, h), TRANSP)


def put(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def rect(img: Image.Image, x: int, y: int, w: int, h: int, col: tuple) -> None:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(img, xx, yy, col)


def line(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple, thick: int = 1) -> None:
    dx = abs(x1 - x0)
    dy = abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx - dy
    x, y = x0, y0
    while True:
        rect(img, x, y, thick, thick, col)
        if x == x1 and y == y1:
            break
        e2 = 2 * err
        if e2 > -dy:
            err -= dy
            x += sx
        if e2 < dx:
            err += dx
            y += sy


def ellipse(img: Image.Image, cx: int, cy: int, rx: int, ry: int, col: tuple) -> None:
    for dy in range(-ry, ry + 1):
        ny = dy / max(1.0, float(ry))
        span = int(round(rx * math.sqrt(max(0.0, 1.0 - ny * ny))))
        rect(img, cx - span, cy + dy, span * 2 + 1, 1, col)


def draw_beveled_brick_wall(img: Image.Image, x: int, y: int, w: int, h: int, ramp: tuple) -> None:
    c0, c1, c2, c3 = ramp
    rect(img, x, y, w, h, c1)
    for row_i, by in enumerate(range(y, y + h, 4)):
        bh = min(4, y + h - by)
        offset = 3 if (row_i % 2 == 1) else 0
        for bx in range(x - offset, x + w, 6):
            x0 = max(x, bx)
            x1 = min(x + w, bx + 5)
            if x1 <= x0:
                continue
            bw = x1 - x0
            # Left-lit masonry shade gradient
            frac = (x0 - x) / max(1.0, float(w))
            body = c2 if frac < 0.45 else c1
            rect(img, x0, by, bw, bh, body)
            if bh >= 2:
                rect(img, x0, by, bw, 1, c3 if frac < 0.35 else c2)
            if x1 < x + w:
                rect(img, x1, by, 1, bh, c0)
        if by + bh - 1 < y + h:
            rect(img, x, by + bh - 1, w, 1, c0)


def draw_stepped_plinth(img: Image.Image, cx: int, base_y: int, rx: int, warm: bool = False) -> None:
    c0, c1, c2, c3 = (SAND_0, SAND_1, SAND_2, SAND_3) if warm else (STONE_0, STONE_1, STONE_2, STONE_3)
    ellipse(img, cx, base_y, rx, 5, c0)
    ellipse(img, cx, base_y - 1, rx - 1, 4, c1)
    ellipse(img, cx, base_y - 2, rx - 2, 3, c2)
    ellipse(img, cx - 2, base_y - 3, max(4, rx - 6), 2, c3)
    # Carved stone cracks
    for sx in range(cx - rx + 5, cx + rx - 4, 7):
        put(img, sx, base_y - 1, c0)
        put(img, sx, base_y, c0)


def add_canonical_outline(img: Image.Image) -> Image.Image:
    out = img.copy()
    w, h = img.size
    src = img.load()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        dst[x, y] = INK
                        break
    return out


def build_combat() -> None:
    """Medieval Raider Outpost: Stone bastion base, lashed wooden palisade, billowing crimson banner & sword/shield."""
    img = new_canvas(48, 48)
    draw_stepped_plinth(img, 24, 41, 17, warm=False)

    # Angled wooden palisade stakes with lashed horizontal crossbeam
    stakes = [(8, 17), (12, 19), (16, 18), (31, 18), (35, 19), (39, 16)]
    for sx, sh in stakes:
        y0 = 38 - sh
        rect(img, sx, y0, 3, sh, WOOD_0)
        rect(img, sx, y0 + 1, 2, sh - 1, WOOD_2)
        put(img, sx + 1, y0, WOOD_3)
        put(img, sx, y0 + 1, WOOD_3)
    # Crossbeam & rope lashings
    rect(img, 8, 28, 32, 3, WOOD_1)
    rect(img, 8, 28, 32, 1, WOOD_3)
    for rx in (12, 35):
        rect(img, rx, 27, 2, 5, CANV_2)
        put(img, rx, 27, CANV_3)

    # Tall iron-tipped War Standard pole + billowing crimson banner
    rect(img, 30, 6, 2, 32, WOOD_1)
    rect(img, 30, 6, 1, 32, WOOD_3)
    rect(img, 29, 4, 4, 3, GOLD_2)
    put(img, 30, 3, GOLD_4)
    # Flowing multi-tone banner with swallowtail notch
    for bx in range(15, 30):
        wave = int(round(math.sin((bx - 15) * 0.45) * 1.4))
        bh = 12 if bx > 18 else (10 if bx > 16 else 8)
        y0 = 8 + wave
        rect(img, bx, y0, 1, bh, CRIM_1)
        rect(img, bx, y0, 1, 3, CRIM_3 if bx > 20 else CRIM_2)
        rect(img, bx, y0 + bh - 2, 1, 2, CRIM_0)
        if bx == 15:
            put(img, bx, y0 + bh // 2, TRANSP)
    # Golden sword/diamond emblem on banner
    rect(img, 22, 11, 3, 5, GOLD_2)
    rect(img, 23, 10, 1, 7, GOLD_4)
    rect(img, 21, 13, 5, 1, GOLD_3)

    # Heroic Heater Shield + Diagonal Steel Broadsword leaning on outpost
    # Broadsword behind shield
    line(img, 11, 16, 28, 33, STEEL_1, 2)
    line(img, 11, 16, 27, 32, STEEL_3, 1)
    rect(img, 25, 31, 6, 2, GOLD_3)
    rect(img, 28, 33, 2, 3, WOOD_2)
    put(img, 29, 36, GOLD_4)
    # Iron-rimmed Heater Shield front-left
    rect(img, 12, 23, 12, 11, STEEL_0)
    rect(img, 13, 24, 10, 9, CRIM_2)
    rect(img, 13, 24, 10, 2, CRIM_3)
    rect(img, 14, 34, 8, 2, STEEL_0)
    rect(img, 15, 34, 6, 1, CRIM_1)
    rect(img, 16, 36, 4, 1, STEEL_0)
    # Gold cross boss on shield
    rect(img, 17, 25, 2, 9, GOLD_2)
    rect(img, 14, 28, 8, 2, GOLD_2)
    rect(img, 17, 25, 1, 4, GOLD_4)

    add_canonical_outline(img).save(OUT_DIR / "landmark_combat.png")


def build_elite() -> None:
    """Obsidian Horned Skull Keep: Beveled gothic tower, horned skull relief, ember archway & twin braziers."""
    img = new_canvas(48, 48)
    draw_stepped_plinth(img, 24, 42, 18, warm=False)

    # Beveled obsidian watchtower masonry
    draw_beveled_brick_wall(img, 13, 13, 22, 26, (OBSID_0, OBSID_1, OBSID_2, OBSID_3))

    # Jagged gothic battlements + iron spikes
    for mx in (11, 17, 23, 29, 34):
        w = 4 if mx < 34 else 3
        rect(img, mx, 8, w, 6, OBSID_2)
        rect(img, mx, 8, w, 2, OBSID_3)
        rect(img, mx + 1, 5, 2, 3, STEEL_1)
        put(img, mx + 1, 5, STEEL_3)

    # Ember-lit gothic archway at base
    rect(img, 19, 28, 10, 11, OBSID_0)
    rect(img, 20, 29, 8, 10, INK)
    rect(img, 21, 30, 6, 9, FIRE_0)
    rect(img, 22, 32, 4, 7, FIRE_1)
    rect(img, 23, 34, 2, 4, FIRE_3)
    # Archway keystone
    rect(img, 22, 27, 4, 2, GOLD_2)
    put(img, 23, 27, GOLD_4)

    # 3D-shaded Horned Bone Skull Crest on upper keep
    rect(img, 19, 16, 10, 8, BONE_1)
    rect(img, 20, 15, 8, 3, BONE_3)
    rect(img, 20, 18, 8, 5, BONE_2)
    rect(img, 21, 23, 6, 2, BONE_0)
    # Teeth notches
    for tx in (22, 24, 26):
        put(img, tx, 24, INK)
    # Sweeping curved horns
    line(img, 18, 17, 13, 12, BONE_2, 2)
    put(img, 13, 11, BONE_3)
    line(img, 29, 17, 34, 12, BONE_2, 2)
    put(img, 35, 11, BONE_3)
    # Deep glowing crimson eyes
    rect(img, 20, 19, 3, 2, INK)
    rect(img, 21, 19, 2, 2, FIRE_2)
    put(img, 21, 19, FIRE_4)
    rect(img, 25, 19, 3, 2, INK)
    rect(img, 25, 19, 2, 2, FIRE_2)
    put(img, 25, 19, FIRE_4)

    # Twin wrought-iron burning braziers flanking keep
    for bx in (6, 37):
        rect(img, bx + 1, 32, 3, 7, OBSID_1)
        rect(img, bx, 29, 5, 3, GOLD_1)
        rect(img, bx, 29, 5, 1, GOLD_3)
        rect(img, bx, 25, 5, 4, FIRE_0)
        rect(img, bx + 1, 22, 3, 6, FIRE_2)
        rect(img, bx + 2, 24, 1, 3, FIRE_4)
        put(img, bx + 2, 20, FIRE_3)

    add_canonical_outline(img).save(OUT_DIR / "landmark_elite.png")


def build_boss() -> None:
    """Monumental Demon Citadel Gate (60x60): Twin spires, demon horns, portcullis & roaring hellfire portal."""
    img = new_canvas(60, 60)
    draw_stepped_plinth(img, 30, 54, 24, warm=False)

    # Main citadel keep masonry
    draw_beveled_brick_wall(img, 15, 19, 30, 32, (OBSID_0, OBSID_1, OBSID_2, OBSID_3))

    # Twin gothic blood-roofed spires
    for sx in (7, 43):
        draw_beveled_brick_wall(img, sx, 15, 10, 36, (OBSID_0, OBSID_1, OBSID_2, OBSID_3))
        # Steep crimson tiled spire roof
        for ry in range(11):
            w = max(2, 10 - (ry * 8 // 10))
            x0 = sx + (10 - w) // 2
            y = 14 - ry
            rect(img, x0, y, w, 1, CRIM_1)
            rect(img, x0, y, max(1, w // 3), 1, CRIM_3)
        put(img, sx + 4, 3, GOLD_4)
        put(img, sx + 5, 3, GOLD_3)
        # Burning gothic lancet window
        rect(img, sx + 4, 22, 2, 7, FIRE_1)
        rect(img, sx + 4, 24, 2, 4, FIRE_3)
        put(img, sx + 4, 25, FIRE_4)

    # Central horned crown pediment
    rect(img, 22, 12, 16, 8, OBSID_2)
    rect(img, 23, 11, 14, 2, GOLD_2)
    rect(img, 24, 11, 12, 1, GOLD_4)
    # Massive ivory demon horns
    line(img, 21, 14, 15, 6, BONE_1, 3)
    line(img, 20, 13, 15, 6, BONE_3, 1)
    line(img, 37, 14, 43, 6, BONE_1, 3)
    line(img, 38, 13, 43, 6, BONE_3, 1)
    # Glowing ruby sentinel eye
    rect(img, 27, 14, 6, 4, CRIM_0)
    rect(img, 28, 15, 4, 2, FIRE_2)
    rect(img, 29, 15, 2, 2, FIRE_4)

    # Roaring Hellfire Portal + spiked iron portcullis
    rect(img, 21, 29, 18, 22, GOLD_1)
    rect(img, 22, 30, 16, 21, FIRE_0)
    rect(img, 23, 31, 14, 20, FIRE_1)
    rect(img, 25, 33, 10, 18, FIRE_2)
    rect(img, 27, 36, 6, 14, FIRE_3)
    rect(img, 28, 40, 4, 8, FIRE_4)
    # Portcullis iron bars + spikes
    for gx in (24, 29, 34):
        rect(img, gx, 30, 2, 12, OBSID_0)
        put(img, gx, 42, STEEL_2)
    rect(img, 22, 35, 16, 2, OBSID_0)
    rect(img, 22, 35, 16, 1, STEEL_1)

    add_canonical_outline(img).save(OUT_DIR / "landmark_boss.png")


def build_rest() -> None:
    """Adventurer's Camp: Stitched parchment pavilion tent, rolled mat, & cobblestone campfire with warm glow."""
    img = new_canvas(48, 48)
    # Warm sunlit earth patch under camp
    ellipse(img, 24, 40, 18, 5, SAND_0)
    ellipse(img, 24, 39, 16, 4, SAND_1)
    ellipse(img, 31, 39, 9, 3, SAND_2)  # warm firelight bounce on ground!

    # Pitched stitched canvas pavilion tent (left-center)
    for row in range(19):
        y = 12 + row
        half = 2 + int(row * 0.72)
        x0 = max(5, 18 - half)
        x1 = min(32, 18 + half)
        rect(img, x0, y, x1 - x0 + 1, 1, CANV_2)
        # Sunlit left slope
        rect(img, x0, y, max(2, (x1 - x0) // 3), 1, CANV_3)
        # Shaded right slope + subtle firelight rim on bottom right
        rect(img, max(x0, x1 - 4), y, 5, 1, CANV_1)
        if row > 10:
            put(img, x1, y, FIRE_2)
    # Vertical canvas seam lines
    for sy in range(15, 31, 2):
        put(img, 14, sy, CANV_0)
        put(img, 22, sy, CANV_0)
    # Wooden ridge pole + crimson heraldic pennant
    rect(img, 17, 7, 2, 6, WOOD_2)
    rect(img, 19, 7, 7, 4, CRIM_2)
    rect(img, 19, 7, 6, 1, CRIM_3)
    rect(img, 19, 10, 5, 1, CRIM_0)
    # Tent doorway + cozy glowing interior
    rect(img, 14, 22, 8, 9, WOOD_0)
    rect(img, 15, 23, 6, 8, INK)
    rect(img, 16, 25, 4, 6, FIRE_0)
    rect(img, 17, 27, 2, 4, FIRE_2)
    # Tent stakes & guy ropes
    rect(img, 5, 31, 2, 4, WOOD_2)
    rect(img, 30, 31, 2, 4, WOOD_2)

    # Cobblestone-ringed Campfire (right-front)
    ellipse(img, 33, 36, 8, 4, STONE_0)
    for sx, sy in [(26, 35), (29, 37), (33, 38), (37, 37), (39, 35)]:
        rect(img, sx, sy, 3, 2, STONE_2)
        put(img, sx, sy, STONE_4)
    # Crossed charred logs
    rect(img, 28, 34, 10, 2, WOOD_1)
    rect(img, 30, 33, 6, 2, WOOD_0)
    # 5-tone crackling campfire flame
    rect(img, 29, 27, 8, 7, FIRE_0)
    rect(img, 30, 24, 6, 9, FIRE_1)
    rect(img, 31, 21, 4, 10, FIRE_2)
    rect(img, 32, 24, 3, 6, FIRE_3)
    rect(img, 32, 27, 2, 3, FIRE_4)
    put(img, 32, 19, FIRE_3)
    # Floating sparks
    put(img, 29, 17, FIRE_3)
    put(img, 36, 16, FIRE_2)
    put(img, 33, 14, FIRE_4)

    add_canonical_outline(img).save(OUT_DIR / "landmark_rest.png")


def build_merchant() -> None:
    """Wandering Broker Bazaar Stall: Striped scalloped awning, dark-oak counter, hanging lantern & potion shelf."""
    img = new_canvas(48, 48)
    draw_stepped_plinth(img, 24, 42, 18, warm=True)

    # Timber support posts
    rect(img, 10, 19, 3, 20, WOOD_0)
    rect(img, 10, 19, 2, 20, WOOD_2)
    put(img, 10, 19, WOOD_3)
    rect(img, 35, 19, 3, 20, WOOD_0)
    rect(img, 35, 19, 2, 20, WOOD_2)

    # Striped crimson & gold merchant awning roof with 3D shading
    for ry in range(10):
        y = 10 + ry
        x0 = 11 - (ry * 4 // 9)
        x1 = 37 + (ry * 4 // 9)
        for x in range(x0, x1 + 1):
            stripe = ((x - 7) // 4) % 2
            if stripe == 0:
                col = CRIM_3 if ry < 3 else (CRIM_2 if ry < 7 else CRIM_1)
            else:
                col = GOLD_4 if ry < 3 else (GOLD_3 if ry < 7 else GOLD_2)
            put(img, x, y, col)
    # Scalloped valance fringe
    for vx in range(7, 41, 4):
        rect(img, vx, 20, 3, 2, CRIM_0 if ((vx // 4) % 2 == 0) else GOLD_1)
        put(img, vx + 1, 22, CRIM_1 if ((vx // 4) % 2 == 0) else GOLD_2)

    # Shaded stall interior + glowing wares
    rect(img, 13, 22, 22, 9, (32, 22, 34, 255))
    # Hanging brass lantern casting warm light
    rect(img, 17, 22, 1, 2, GOLD_2)
    rect(img, 15, 24, 5, 5, FIRE_2)
    rect(img, 16, 25, 3, 3, FIRE_4)
    # Colorful RPG potion bottles on shelf
    rect(img, 23, 26, 3, 4, CYAN_1)
    put(img, 23, 26, CYAN_3)
    rect(img, 27, 25, 3, 5, CRIM_2)
    put(img, 27, 25, CRIM_3)
    rect(img, 31, 26, 3, 4, EMER_1)
    put(img, 31, 26, EMER_2)

    # Dark-Oak Bazaar Counter with wood plank seams & gold emblem
    rect(img, 9, 30, 30, 9, WOOD_0)
    rect(img, 10, 30, 28, 2, WOOD_3)
    rect(img, 10, 32, 28, 6, WOOD_2)
    rect(img, 10, 35, 28, 1, WOOD_0)
    # Gold scales/coin badge on counter front
    rect(img, 20, 33, 8, 4, GOLD_1)
    rect(img, 21, 33, 6, 3, GOLD_3)
    rect(img, 22, 33, 4, 1, GOLD_4)
    # Gold coin crate at right corner
    rect(img, 34, 34, 7, 6, WOOD_1)
    rect(img, 35, 33, 5, 2, GOLD_3)
    put(img, 36, 33, GOLD_4)

    add_canonical_outline(img).save(OUT_DIR / "landmark_merchant.png")


def build_treasure() -> None:
    """Gilded Reliquary Chest Dais: Carved sandstone plinth, ornate mahogany & gold chest with glowing lid."""
    img = new_canvas(48, 48)
    draw_stepped_plinth(img, 24, 41, 18, warm=True)

    # Scattered gleaming gold coins & emerald gem on dais
    for cx, cy in [(9, 36), (12, 37), (35, 36), (38, 37), (15, 38), (32, 38)]:
        rect(img, cx, cy, 3, 2, GOLD_2)
        put(img, cx, cy, GOLD_4)
    rect(img, 33, 35, 3, 3, EMER_1)
    put(img, 34, 35, EMER_2)

    # Ornate mahogany chest base
    rect(img, 11, 24, 26, 14, WOOD_0)
    rect(img, 12, 25, 24, 12, WOOD_2)
    rect(img, 12, 25, 24, 2, WOOD_3)
    rect(img, 12, 31, 24, 1, WOOD_1)

    # Barrel-domed lid with warm golden radiance cracking through the rim!
    rect(img, 10, 14, 28, 10, WOOD_1)
    rect(img, 11, 13, 26, 10, WOOD_2)
    rect(img, 13, 12, 22, 4, WOOD_3)
    # Radiant golden seam where lid opens slightly
    rect(img, 11, 23, 26, 2, GOLD_3)
    rect(img, 13, 23, 22, 1, GOLD_4)

    # Hammered gold iron bands & corner rivets
    for bx in (12, 33):
        rect(img, bx, 13, 3, 24, GOLD_1)
        rect(img, bx, 13, 2, 23, GOLD_3)
        put(img, bx, 14, GOLD_4)
    rect(img, 10, 22, 28, 2, GOLD_2)
    rect(img, 10, 22, 28, 1, GOLD_4)

    # Ornate Ruby Lockplate
    rect(img, 20, 20, 8, 9, GOLD_1)
    rect(img, 21, 21, 6, 7, GOLD_3)
    rect(img, 22, 22, 4, 5, CRIM_2)
    rect(img, 23, 23, 2, 2, FIRE_4)

    # Sparkle stars above chest
    rect(img, 36, 9, 1, 5, GOLD_4)
    rect(img, 34, 11, 5, 1, GOLD_4)
    put(img, 13, 9, GOLD_3)

    add_canonical_outline(img).save(OUT_DIR / "landmark_treasure.png")


def build_mystery() -> None:
    """Floating Arcane Waystone: Carved rune plinth, glowing magic circle, cracked obsidian obelisk & shards."""
    img = new_canvas(48, 48)
    draw_stepped_plinth(img, 24, 42, 15, warm=False)

    # Luminous arcane magic circle on plinth top
    ellipse(img, 24, 38, 11, 3, ARC_1)
    ellipse(img, 24, 38, 8, 2, CYAN_1)
    ellipse(img, 24, 38, 5, 1, CYAN_3)

    # Hovering tapered cracked obsidian obelisk with faceted 3D lighting
    for row in range(26):
        y = 7 + row
        if row < 5:
            half = 2 + row
        elif row > 21:
            half = max(2, 7 - (row - 21))
        else:
            half = 7
        x0 = 24 - half
        rect(img, x0, y, half * 2, 1, OBSID_1)
        # Left bevel highlight
        rect(img, x0, y, max(2, half // 2), 1, OBSID_3 if row < 12 else OBSID_2)
        # Right shadow bevel
        rect(img, 24 + half - 2, y, 2, 1, OBSID_0)
    # Arcane crack lines
    line(img, 19, 12, 22, 15, ARC_2, 1)
    line(img, 27, 25, 30, 27, ARC_1, 1)

    # Luminous etched '?' arcane sigil down center
    rect(img, 21, 14, 6, 2, CYAN_2)
    rect(img, 22, 14, 4, 1, CYAN_3)
    rect(img, 25, 16, 2, 3, CYAN_2)
    rect(img, 23, 19, 3, 2, CYAN_3)
    rect(img, 23, 21, 2, 2, CYAN_2)
    rect(img, 23, 25, 2, 2, CYAN_3)

    # 3 Faceted floating violet/cyan crystal shards orbiting the obelisk
    shards = [(9, 18, ARC_2, CYAN_3), (36, 14, CYAN_1, CYAN_3), (35, 27, ARC_1, ARC_2)]
    for sx, sy, c_body, c_hi in shards:
        rect(img, sx, sy, 3, 5, c_body)
        rect(img, sx + 1, sy - 1, 1, 7, c_body)
        put(img, sx + 1, sy, c_hi)

    add_canonical_outline(img).save(OUT_DIR / "landmark_mystery.png")


def main() -> None:
    build_combat()
    build_elite()
    build_boss()
    build_rest()
    build_merchant()
    build_treasure()
    build_mystery()
    print(f"Generated 7 high-craft 16-bit RPG Overworld Landmarks in {OUT_DIR}")


if __name__ == "__main__":
    main()
