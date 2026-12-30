#!/usr/bin/env python3
"""Procedural 16-bit dark-fantasy pixel-art UI texture kit generator for Devil's Gamble.

Synthesizes seamless tileable 9-slice materials inspired by hand-pixelled references:
  1. 1B Dark Obsidian-Slate Hewn Stone Bricks -> slot_cabinet_chassis.png, panel_ornate_card.png
  2. Dark-Stained Medieval Oak Wood Planks    -> panel_recessed_well.png, panel_cabinet_wood.png
  3. Weathered Riveted Iron Plates (Option 1) -> all 5 btn_* variants (normal/hover/pressed)
     with riveted weathered outer frame + clean brushed-metal center for WCAG AA contrast.
  4. Hammered Riveted Icon Sockets (Family B) -> socket_stone_empty, socket_gold_active,
     socket_crimson_square, socket_emerald_square.
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"
FRAMES_DIR = ROOT / "assets" / "sprites" / "ui" / "frames"


def hash2d(x: int, y: int, seed: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def tile_value_noise(x: float, y: float, period_x: int, period_y: int, seed: int = 0) -> float:
    xi = math.floor(x)
    yi = math.floor(y)
    xf = x - xi
    yf = y - yi
    u = xf * xf * (3.0 - 2.0 * xf)
    v = yf * yf * (3.0 - 2.0 * yf)
    x0 = xi % period_x
    x1 = (xi + 1) % period_x
    y0 = yi % period_y
    y1 = (yi + 1) % period_y
    a = hash2d(x0, y0, seed)
    b = hash2d(x1, y0, seed)
    c = hash2d(x0, y1, seed)
    d = hash2d(x1, y1, seed)
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v


def tile_fbm(x: float, y: float, px_p: int, py_p: int, octaves: int = 2, seed: int = 0) -> float:
    val = 0.0
    amp = 0.5
    freq = 1
    norm = 0.0
    for i in range(octaves):
        val += amp * tile_value_noise(x * freq, y * freq, px_p * freq, py_p * freq, seed + i * 31)
        norm += amp
        amp *= 0.5
        freq *= 2
    return val / norm


def sample_hewn_stone_obsidian(x: int, y: int, tile_w: int, tile_h: int, seed: int = 7) -> tuple:
    """Seamless tileable 1B Dark Obsidian-Slate Hewn Stone bricks."""
    pal_mortar = (13, 11, 18, 255)
    pal_shadow = (23, 21, 31, 255)
    pal_mid_lo = (31, 30, 42, 255)
    pal_mid = (41, 40, 54, 255)
    pal_hi = (55, 54, 68, 255)
    pal_spec = (72, 70, 86, 255)

    tx = x % tile_w
    ty = y % tile_h
    # 4 seamless brick rows of height tile_h / 4
    n_rows = 4
    row_h = tile_h // n_rows
    row_idx = min(n_rows - 1, ty // row_h)
    ly_base = ty - row_idx * row_h

    # Seamless brick column layout per row (2 or 3 bricks summing to tile_w)
    if row_idx == 0:
        cuts = [0, 15, 29, tile_w]
    elif row_idx == 1:
        cuts = [0, 9, 24, 37, tile_w]
    elif row_idx == 2:
        cuts = [0, 17, 32, tile_w]
    else:
        cuts = [0, 11, 27, tile_w]

    b_idx = 0
    bx0, bx1 = 0, tile_w
    for i in range(len(cuts) - 1):
        if cuts[i] <= tx < cuts[i + 1]:
            bx0, bx1 = cuts[i], cuts[i + 1]
            b_idx = i
            break
    bw = bx1 - bx0
    bh = row_h

    # Subtle organic mortar wobble (seamless across period)
    wob_y = int(round((hash2d((tx // 3) % (tile_w // 3 + 1), row_idx, seed + 5) - 0.5) * 1.1))
    ly = ly_base + wob_y
    lx = tx - bx0

    in_mortar = (
        ly <= 0 or lx <= 0
        or (ly == 1 and (lx == 1 or lx >= bw - 1))
        or (ly >= bh - 1 and (lx == 1 or lx >= bw - 1))
    )
    if in_mortar:
        return pal_mortar

    sb = (hash2d(b_idx, row_idx, seed + 13) - 0.5) * 0.24
    n = tile_fbm(tx / 8.0, ty / 8.0, max(2, tile_w // 8), max(2, tile_h // 8), 2, seed + 3)
    val = 0.48 + sb + (n - 0.5) * 0.30

    if ly == 1 and 2 <= lx <= bw - 3:
        val += 0.32 if lx < bw * 0.65 else 0.14
    elif lx == 1 and 2 <= ly <= bh - 3:
        val += 0.16
    elif ly >= bh - 1:
        val -= 0.30
    elif lx >= bw - 1:
        val -= 0.20

    if val < 0.20:
        return pal_mortar
    elif val < 0.36:
        return pal_shadow
    elif val < 0.52:
        return pal_mid_lo
    elif val < 0.68:
        return pal_mid
    elif val < 0.84:
        return pal_hi
    return pal_spec


def sample_oak_wood_dark(x: int, y: int, tile_w: int, tile_h: int, seed: int = 19) -> tuple:
    """Seamless tileable Dark-Stained Medieval Oak Wood Planks (high contrast for light text)."""
    pal_seam = (22, 13, 12, 255)
    pal_dark = (40, 24, 18, 255)
    pal_mid_lo = (54, 34, 24, 255)
    pal_mid = (68, 44, 28, 255)
    pal_hi = (84, 56, 36, 255)
    pal_spec = (102, 70, 44, 255)

    tx = x % tile_w
    ty = y % tile_h
    n_planks = 4
    ph = tile_h // n_planks
    p_idx = min(n_planks - 1, ty // ph)
    ly = ty - p_idx * ph

    # Staggered vertical plank joints
    joints = [11, 28, 6, 22]
    jx = joints[p_idx % len(joints)] % tile_w

    if ly == 0 or tx == jx:
        return pal_seam
    # Subtle grain notch
    if ly == 1 and hash2d(tx // 5, p_idx, seed + 7) > 0.88:
        return pal_seam

    warp = tile_fbm(tx / 10.0, (ty + p_idx * 7) / 8.0, max(2, tile_w // 10), max(2, tile_h // 8), 2, seed + p_idx * 5) * 3.4
    grain = math.sin((ly * 0.78 + warp) * 1.32)

    tone = (hash2d(p_idx, 1 if tx > jx else 0, seed + 29) - 0.5) * 0.16
    val = 0.50 + tone + grain * 0.18
    if ly == 1:
        val += 0.20
    elif ly == ph - 1:
        val -= 0.24
    if tx == (jx + 1) % tile_w:
        val += 0.14
    elif tx == (jx - 1) % tile_w:
        val -= 0.18

    if val < 0.26:
        return pal_dark
    elif val < 0.44:
        return pal_mid_lo
    elif val < 0.62:
        return pal_mid
    elif val < 0.78:
        return pal_hi
    return pal_spec


def build_stone_chassis_panel(path: Path, size: int = 64, margin: int = 10, seed: int = 7) -> None:
    """Builds a 64x64 9-slice cabinet/modal panel with seamless 1B Hewn Stone interior
    and antique-gold + riveted dark-iron border."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    px = img.load()
    tile_w = size - 2 * margin
    tile_h = size - 2 * margin

    c_out = (14, 10, 18, 255)
    c_gold_hi = (232, 184, 78, 255)
    c_gold_mid = (174, 126, 44, 255)
    c_gold_dk = (104, 70, 26, 255)
    c_iron_hi = (78, 72, 84, 255)
    c_iron_mid = (46, 42, 54, 255)
    c_iron_dk = (24, 20, 30, 255)

    for y in range(size):
        for x in range(size):
            # Outer 1px obsidian ink
            if x == 0 or y == 0 or x == size - 1 or y == size - 1:
                px[x, y] = c_out
                continue
            # Gold outer trim (px 1..2)
            if x == 1 or y == 1:
                px[x, y] = c_gold_hi
                continue
            if x == size - 2 or y == size - 2:
                px[x, y] = c_gold_dk
                continue
            if x == 2 or y == 2 or x == size - 3 or y == size - 3:
                px[x, y] = c_gold_mid
                continue
            # Recessed dark-iron inner frame (px 3..margin-1)
            if x < margin or y < margin or x >= size - margin or y >= size - margin:
                if x == 3 or y == 3 or x == size - 4 or y == size - 4:
                    px[x, y] = c_out
                elif x == margin - 1 or y == margin - 1 or x == size - margin or y == size - margin:
                    px[x, y] = c_iron_dk
                elif x == 4 or y == 4:
                    px[x, y] = c_iron_hi
                else:
                    n = hash2d(x, y, seed + 51)
                    px[x, y] = c_iron_mid if n > 0.25 else c_iron_dk
                continue

            # Center: seamless tileable 1B Hewn Stone Bricks!
            px[x, y] = sample_hewn_stone_obsidian(x - margin, y - margin, tile_w, tile_h, seed)

    # Corner gold rivets + subtle corner bracket accents
    for cx, cy in [(5, 5), (size - 7, 5), (5, size - 7), (size - 7, size - 7)]:
        px[cx, cy] = c_gold_hi
        px[cx + 1, cy] = c_gold_mid
        px[cx, cy + 1] = c_gold_mid
        px[cx + 1, cy + 1] = c_out

    img.save(path)


def build_wood_recessed_panel(path: Path, size: int = 64, margin: int = 12, seed: int = 19, accent: str = "iron") -> None:
    """Builds a 64x64 9-slice recessed well / tray with seamless Dark-Stained Oak Wood Planks."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    px = img.load()
    tile_w = size - 2 * margin
    tile_h = size - 2 * margin

    c_out = (20, 15, 28, 255)
    if accent == "gold":
        c_bronze_hi = (255, 217, 102, 255)
        c_bronze_mid = (208, 152, 52, 255)
        c_bronze_dk = (118, 78, 24, 255)
    elif accent == "crimson":
        c_bronze_hi = (242, 139, 130, 255)
        c_bronze_mid = (182, 62, 72, 255)
        c_bronze_dk = (92, 28, 38, 255)
    else:
        c_bronze_hi = (178, 134, 62, 255)
        c_bronze_mid = (118, 82, 36, 255)
        c_bronze_dk = (56, 38, 22, 255)
    c_bevel_sh = (24, 14, 14, 255)

    for y in range(size):
        for x in range(size):
            if x == 0 or y == 0 or x == size - 1 or y == size - 1:
                px[x, y] = c_out
                continue
            if x == 1 or y == 1:
                px[x, y] = c_bronze_dk
                continue
            if x == size - 2 or y == size - 2:
                px[x, y] = c_bronze_hi
                continue
            if x == 2 or y == 2 or x == size - 3 or y == size - 3:
                px[x, y] = c_bronze_mid
                continue
            if x < margin or y < margin or x >= size - margin or y >= size - margin:
                # Inner recessed wood frame with subtle corner AO
                col = sample_oak_wood_dark(x - margin, y - margin, tile_w, tile_h, seed)
                if x <= 4 or y <= 4:
                    px[x, y] = c_bevel_sh
                else:
                    # Slightly darker outer rim
                    px[x, y] = (max(0, col[0] - 8), max(0, col[1] - 6), max(0, col[2] - 4), 255)
                continue

            px[x, y] = sample_oak_wood_dark(x - margin, y - margin, tile_w, tile_h, seed)

    # Corner iron/bronze micro-rivets inside the 12px margin (never touches content with pad_h >= 12)
    for rx, ry in [(5, 5), (size - 7, 5), (5, size - 7), (size - 7, size - 7)]:
        px[rx, ry] = c_bronze_hi
        px[rx + 1, ry + 1] = c_out

    img.save(path)


def build_weathered_iron_button(path: Path, variant: str, state: str, seed: int = 33) -> None:
    """Rounded Beveled Stone Tablet Button (64x44, 34px visual height y=5..38) inspired by ref ce1973e0.png:
    - Softly rounded 5px stepped pixel corners (4, 2, 1, 1)
    - 4px sculpted bevel rim with 45-deg faceted corner seams & bright inner chamfer ring
    - Subtle weathered stone chips in corners + fine stone/metallic grain in center (WCAG AA >= 4.5:1)
    """
    W, H = 64, 44
    y0, y1 = 5, 39  # 34px visual height (exact AGENTS.md Law 1 silhouette)
    if state == "pressed":
        y0, y1 = 6, 40

    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()

    palettes = {
        "stone": {
            "out": (16, 13, 20, 255),
            "bevel_top": (118, 110, 124, 255),
            "bevel_side": (84, 78, 94, 255),
            "bevel_bot": (44, 40, 54, 255),
            "rim": (162, 152, 168, 255),
            "face": (64, 60, 76, 255),
            "chip_dk": (38, 34, 48, 255),
            "chip_hi": (136, 126, 142, 255),
        },
        "gold": {
            "out": (22, 12, 14, 255),
            "bevel_top": (255, 226, 118, 255),
            "bevel_side": (212, 148, 42, 255),
            "bevel_bot": (126, 72, 20, 255),
            "rim": (255, 244, 182, 255),
            "face": (236, 170, 46, 255),
            "chip_dk": (164, 98, 24, 255),
            "chip_hi": (255, 232, 148, 255),
        },
        "emerald": {
            "out": (10, 18, 16, 255),
            "bevel_top": (92, 178, 114, 255),
            "bevel_side": (46, 124, 74, 255),
            "bevel_bot": (20, 64, 42, 255),
            "rim": (152, 224, 166, 255),
            "face": (34, 108, 66, 255),
            "chip_dk": (20, 70, 44, 255),
            "chip_hi": (116, 196, 136, 255),
        },
        "crimson": {
            "out": (18, 8, 12, 255),
            "bevel_top": (196, 82, 90, 255),
            "bevel_side": (144, 40, 52, 255),
            "bevel_bot": (78, 16, 26, 255),
            "rim": (236, 142, 140, 255),
            "face": (134, 30, 42, 255),
            "chip_dk": (84, 16, 26, 255),
            "chip_hi": (212, 106, 110, 255),
        },
        "arcane": {
            "out": (12, 14, 24, 255),
            "bevel_top": (92, 166, 206, 255),
            "bevel_side": (46, 104, 146, 255),
            "bevel_bot": (20, 52, 84, 255),
            "rim": (162, 218, 244, 255),
            "face": (34, 84, 122, 255),
            "chip_dk": (20, 56, 88, 255),
            "chip_hi": (122, 190, 224, 255),
        },
    }
    p = palettes[variant]

    def boost(col: tuple, delta: int) -> tuple:
        return (
            max(0, min(255, col[0] + delta)),
            max(0, min(255, col[1] + delta)),
            max(0, min(255, col[2] + delta)),
            col[3],
        )

    st_delta = 14 if state == "hover" else (-12 if state == "pressed" else 0)
    if variant == "stone" and state == "hover":
        # Keep dark obsidian-slate face for razor-sharp >=11:1 text contrast while illuminating
        # the sculpted bevel rim in warm antique gold (zero washed-out grey blending!).
        b_top = (232, 184, 78, 255)
        b_side = (182, 134, 52, 255)
        b_bot = (112, 76, 30, 255)
        rim_c = (255, 226, 128, 255)
        face_c = (54, 50, 68, 255)
        chip_dk = (36, 32, 48, 255)
        chip_hi = (224, 182, 92, 255)
    else:
        b_top = boost(p["bevel_top"], st_delta)
        b_side = boost(p["bevel_side"], st_delta // 2)
        b_bot = boost(p["bevel_bot"], st_delta // 2)
        rim_c = boost(p["rim"], st_delta // 2)
        face_c = boost(p["face"], st_delta)
        chip_dk = p["chip_dk"]
        chip_hi = boost(p["chip_hi"], st_delta // 2)

    corner_cut = [4, 2, 1, 1]
    bw = 4  # 4px sculpted rounded stone bevel

    def inside(x: int, y: int) -> bool:
        if x < 0 or x >= W or y < y0 or y >= y1:
            return False
        dy = min(y - y0, y1 - 1 - y)
        dx = min(x, W - 1 - x)
        if dy < len(corner_cut) and dx < corner_cut[dy]:
            return False
        return True

    for y in range(y0, y1):
        for x in range(0, W):
            if not inside(x, y):
                continue
            # 1px dark ink outline following the rounded silhouette
            if not (inside(x - 1, y) and inside(x + 1, y) and inside(x, y - 1) and inside(x, y + 1)):
                px[x, y] = p["out"]
                continue

            dx = min(x, W - 1 - x)
            dy = min(y - y0, y1 - 1 - y)
            ly = y - y0
            vh = y1 - y0

            if x >= bw and x <= W - 1 - bw and ly >= bw and ly <= vh - 1 - bw:
                if x == bw or x == W - 1 - bw or ly == bw or ly == vh - 1 - bw:
                    # Crisp bright inner chamfer ring
                    px[x, y] = rim_c if (ly <= vh // 2 or dx <= bw + 2) else b_side
                else:
                    # Subtle carved-stone grain (high readability behind text)
                    grain = (hash2d(x // 2, y // 2, seed + 41) - 0.5) * 9.0
                    grad = 5 if ly < vh * 0.35 else (-5 if ly > vh * 0.72 else 0)
                    px[x, y] = boost(face_c, int(round(grain + grad)))
            else:
                # Faceted 45-deg corner seams + directional stone bevel
                if dx == dy and dx <= bw:
                    px[x, y] = rim_c
                elif ly < bw:
                    px[x, y] = b_top
                elif ly > vh - 1 - bw:
                    px[x, y] = b_bot
                else:
                    px[x, y] = b_side

    # Subtle weathered stone pockmarks in outer inner-corners (just like ref ce1973e0.png!)
    for cx, cy in [(bw + 3, y0 + bw + 2), (W - bw - 6, y1 - bw - 4)]:
        px[cx, cy] = chip_dk
        px[cx + 1, cy] = chip_dk
        px[cx, cy + 1] = chip_hi

    img.save(path)


def build_grimoire_page_panel(path: Path, size: int = 64, margin: int = 12, seed: int = 59) -> None:
    """Clean recessed dark-vellum journal page (subtle parchment fiber grain + brass clasps)
    for Codex / Bestiary reading surfaces (zero noisy bricks behind bars or text)."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    px = img.load()
    tile_w = size - 2 * margin
    tile_h = size - 2 * margin

    c_out = (16, 12, 20, 255)
    c_brass_hi = (196, 152, 74, 255)
    c_brass_mid = (132, 94, 44, 255)
    c_brass_dk = (66, 46, 26, 255)
    c_vellum_base = (34, 29, 40, 255)

    for y in range(size):
        for x in range(size):
            if x == 0 or y == 0 or x == size - 1 or y == size - 1:
                px[x, y] = c_out
                continue
            if x == 1 or y == 1:
                px[x, y] = c_brass_dk
                continue
            if x == size - 2 or y == size - 2:
                px[x, y] = c_brass_hi
                continue
            if x == 2 or y == 2 or x == size - 3 or y == size - 3:
                px[x, y] = c_brass_mid
                continue
            tx = (x - margin) % tile_w
            ty = (y - margin) % tile_h
            n = tile_fbm(tx / 10.0, ty / 10.0, max(2, tile_w // 10), max(2, tile_h // 10), 2, seed)
            fiber = (hash2d(tx // 3, ty, seed + 17) - 0.5) * 6.0
            delta = int(round((n - 0.5) * 10.0 + fiber))
            if x <= 4 or y <= 4:
                delta -= 8
            px[x, y] = (
                max(0, min(255, c_vellum_base[0] + delta)),
                max(0, min(255, c_vellum_base[1] + delta)),
                max(0, min(255, c_vellum_base[2] + delta)),
                255,
            )

    for rx, ry in [(5, 5), (size - 7, 5), (5, size - 7), (size - 7, size - 7)]:
        px[rx, ry] = c_brass_hi
        px[rx + 1, ry + 1] = c_out

    img.save(path)


def build_shop_storefront_banner(path: Path) -> None:
    """316x72 16-bit pixel-art Wandering Broker storefront diorama:
    Hewn stone alcove + wooden apothecary shelves + glowing hanging lantern + hooded Broker behind oak counter."""
    W, H = 316, 72
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    px = img.load()

    # 1. Backwall: 1B Hewn Stone bricks with warm lantern falloff toward center
    lan_cx, lan_cy = W // 2, 20
    for y in range(H):
        for x in range(W):
            base = sample_hewn_stone_obsidian(x, y, 44, 44, seed=7)
            dx = (x - lan_cx) * 0.65
            dy = (y - lan_cy) * 1.15
            dist = math.sqrt(dx * dx + dy * dy)
            warm = max(0.0, 1.0 - dist / 108.0)
            r = min(255, int(base[0] + warm * 68))
            g = min(255, int(base[1] + warm * 40))
            b = min(255, int(base[2] + warm * 12))
            px[x, y] = (r, g, b, 255)

    def rect(x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
        for yy in range(max(0, y0), min(H, y1)):
            for xx in range(max(0, x0), min(W, x1)):
                px[xx, yy] = col

    # 2. Dark-oak arched shop alcove pillars (left & right frames)
    for px0 in (0, W - 14):
        for y in range(H - 14):
            for x in range(px0, px0 + 14):
                col = sample_oak_wood_dark(x, y, 40, 40, seed=19)
                px[x, y] = col
        rect(px0, 0, px0 + 1, H - 14, (14, 10, 14, 255))
        rect(px0 + 13, 0, px0 + 14, H - 14, (14, 10, 14, 255))

    # 3. Left & Right wooden apothecary shelves stocked with pixel potions, scrolls & relics
    shelf_col_hi = (132, 86, 48, 255)
    shelf_col_mid = (84, 52, 30, 255)
    shelf_col_dk = (36, 20, 16, 255)
    for sx0, sx1 in [(18, 114), (202, 298)]:
        for sy in (22, 42):
            rect(sx0, sy, sx1, sy + 1, shelf_col_hi)
            rect(sx0, sy + 1, sx1, sy + 4, shelf_col_mid)
            rect(sx0, sy + 4, sx1, sy + 5, shelf_col_dk)
            # Shelf brackets
            rect(sx0 + 6, sy + 5, sx0 + 9, sy + 9, shelf_col_dk)
            rect(sx1 - 9, sy + 5, sx1 - 6, sy + 9, shelf_col_dk)

    # Tiny shaded potions, books, and gold trinkets on shelves
    props = [
        # Left upper shelf
        (26, 13, 7, 9, (214, 46, 58, 255), (255, 164, 168, 255)),   # Ruby vial
        (38, 15, 6, 7, (52, 182, 98, 255), (178, 244, 194, 255)),   # Emerald flask
        (52, 12, 10, 10, (124, 68, 42, 255), (218, 168, 76, 255)),  # Relic box
        (70, 14, 6, 8, (76, 164, 224, 255), (196, 236, 255, 255)),  # Mana bottle
        (84, 11, 5, 11, (156, 36, 52, 255), (236, 192, 94, 255)),   # Grimoire spine
        (90, 12, 5, 10, (54, 88, 134, 255), (188, 214, 242, 255)),  # Tome 2
        (96, 13, 5, 9, (68, 116, 74, 255), (192, 228, 184, 255)),   # Tome 3
        # Left lower shelf
        (28, 34, 12, 8, (186, 128, 42, 255), (255, 232, 142, 255)), # Gold chest
        (50, 33, 6, 9, (184, 72, 212, 255), (240, 186, 255, 255)),  # Arcane elixir
        (68, 35, 8, 7, (148, 140, 152, 255), (222, 218, 228, 255)), # Iron helm
        (86, 34, 7, 8, (226, 164, 48, 255), (255, 240, 178, 255)),  # Goblet
        # Right upper shelf
        (210, 12, 5, 10, (132, 46, 78, 255), (232, 178, 112, 255)), # Scroll
        (218, 13, 5, 9, (206, 178, 124, 255), (248, 236, 198, 255)),# Parchment roll
        (232, 14, 7, 8, (224, 58, 66, 255), (255, 184, 178, 255)),  # Health jug
        (248, 13, 9, 9, (166, 122, 54, 255), (248, 214, 128, 255)), # Scales
        (268, 15, 7, 7, (62, 192, 124, 255), (192, 248, 212, 255)), # Poison vial
        (282, 13, 8, 9, (196, 144, 48, 255), (255, 232, 154, 255)), # Candelabra
        # Right lower shelf
        (214, 34, 10, 8, (112, 74, 44, 255), (198, 156, 86, 255)),  # Coin sack
        (236, 33, 8, 9, (84, 168, 224, 255), (206, 242, 255, 255)), # Crystal orb
        (256, 34, 9, 8, (186, 48, 56, 255), (246, 174, 162, 255)),  # Ruby coffer
        (276, 34, 11, 8, (124, 118, 132, 255), (218, 214, 226, 255)), # Shield
    ]
    for x0, y0, pw, ph, c_mid, c_hi in props:
        rect(x0 - 1, y0 - 1, x0 + pw + 1, y0 + ph, (16, 12, 18, 255))
        rect(x0, y0, x0 + pw, y0 + ph, c_mid)
        rect(x0 + 1, y0 + 1, x0 + max(2, pw // 2), y0 + max(2, ph // 2), c_hi)

    # 4. Hanging Brass Lantern above the Broker (center top)
    rect(lan_cx - 1, 0, lan_cx + 1, 7, (44, 36, 42, 255))  # Chain
    rect(lan_cx - 6, 6, lan_cx + 6, 8, (176, 128, 48, 255))
    rect(lan_cx - 5, 8, lan_cx + 5, 17, (255, 214, 92, 255))
    rect(lan_cx - 3, 9, lan_cx + 3, 15, (255, 248, 198, 255))
    rect(lan_cx - 6, 17, lan_cx + 6, 19, (126, 84, 32, 255))

    # 5. Hooded Wandering Broker NPC centered behind counter (y=24..56)
    bx = W // 2
    # Hooded cloak silhouette
    rect(bx - 16, 38, bx + 16, 58, (18, 12, 22, 255))
    rect(bx - 15, 39, bx + 15, 58, (64, 32, 54, 255))
    rect(bx - 13, 40, bx - 4, 58, (88, 44, 72, 255))  # Warm cloak highlight
    # Gold clasp & scarf trim
    rect(bx - 6, 42, bx + 6, 45, (196, 144, 46, 255))
    rect(bx - 2, 43, bx + 2, 47, (255, 226, 124, 255))
    # Pointed merchant hood
    rect(bx - 12, 26, bx + 12, 41, (18, 12, 22, 255))
    rect(bx - 11, 27, bx + 11, 40, (74, 38, 62, 255))
    rect(bx - 9, 24, bx + 9, 28, (94, 48, 76, 255))
    rect(bx - 5, 22, bx + 5, 25, (74, 38, 62, 255))
    # Shadowed face under hood + glowing amber merchant eyes!
    rect(bx - 7, 30, bx + 7, 39, (22, 14, 26, 255))
    rect(bx - 5, 33, bx - 2, 35, (255, 212, 82, 255))
    rect(bx + 2, 33, bx + 5, 35, (255, 212, 82, 255))
    px[bx - 4, 33] = (255, 248, 210, 255)
    px[bx + 3, 33] = (255, 248, 210, 255)
    # Broker hands resting on counter with a tiny coin pouch
    rect(bx - 22, 50, bx - 16, 56, (186, 134, 62, 255))
    rect(bx + 17, 48, bx + 26, 56, (156, 108, 44, 255))
    rect(bx + 19, 49, bx + 24, 52, (248, 198, 76, 255))

    # 6. Carved Dark-Oak Merchant Counter Ledge across bottom (y=56..71)
    for y in range(56, H):
        for x in range(W):
            if y == 56:
                px[x, y] = (18, 12, 14, 255)
            elif y == 57:
                px[x, y] = (176, 124, 64, 255)  # Warm top-edge counter catchlight
            elif y == 58:
                px[x, y] = (132, 86, 44, 255)
            elif y == H - 1:
                px[x, y] = (16, 10, 14, 255)
            else:
                px[x, y] = sample_oak_wood_dark(x, y - 56, 40, 40, seed=23)

    # Outer 1px gold/ink frame
    for x in range(W):
        px[x, 0] = (16, 12, 18, 255)
    for y in range(H):
        px[0, y] = (16, 12, 18, 255)
        px[W - 1, y] = (16, 12, 18, 255)

    img.save(path)


def build_textured_icon_socket(path: Path, variant: str, seed: int = 81) -> None:
    """Family B 48x48 compact square icon socket with hammered metal grain + riveted bevel frame."""
    S = 48
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = img.load()

    pals = {
        "stone":   ((16, 13, 20, 255), (156, 140, 114, 255), (96, 86, 76, 255), (48, 42, 48, 255), (36, 33, 46, 255), (226, 200, 146, 255)),
        "gold":    ((20, 12, 14, 255), (248, 206, 94, 255),  (186, 132, 40, 255), (104, 66, 22, 255), (52, 36, 22, 255), (255, 240, 178, 255)),
        "crimson": ((18, 8, 12, 255),  (212, 136, 122, 255), (144, 62, 62, 255), (76, 26, 32, 255), (118, 26, 38, 255), (252, 206, 186, 255)),
        "emerald": ((10, 18, 16, 255), (142, 204, 148, 255), (68, 126, 84, 255), (28, 64, 44, 255), (26, 82, 54, 255), (206, 248, 200, 255)),
    }
    c_out, c_hi, c_mid, c_dk, c_bg, c_riv = pals[variant]

    for y in range(S):
        for x in range(S):
            dx = min(x, S - 1 - x)
            dy = min(y, S - 1 - y)
            if dx + dy < 2:
                continue
            if x == 0 or y == 0 or x == S - 1 or y == S - 1 or dx + dy == 2:
                px[x, y] = c_out
                continue
            if x <= 5 or y <= 5 or x >= S - 6 or y >= S - 6:
                if x == 1 or y == 1:
                    px[x, y] = c_hi
                elif x == S - 2 or y == S - 2:
                    px[x, y] = c_dk
                elif x == 5 or y == 5 or x == S - 6 or y == S - 6:
                    px[x, y] = c_out
                else:
                    n = hash2d(x, y, seed + 19)
                    px[x, y] = c_hi if n > 0.78 else (c_dk if n < 0.22 else c_mid)
                continue
            # Hammered recessed socket interior
            n = (hash2d(x // 2, y // 2, seed + 43) - 0.5) * 12.0
            edge_ao = -10 if (x == 6 or y == 6) else (6 if (x == S - 7 or y == S - 7) else 0)
            d = int(round(n + edge_ao))
            px[x, y] = (
                max(0, min(255, c_bg[0] + d)),
                max(0, min(255, c_bg[1] + d)),
                max(0, min(255, c_bg[2] + d)),
                255,
            )

    for rx, ry in [(3, 3), (S - 5, 3), (3, S - 5), (S - 5, S - 5)]:
        px[rx, ry] = c_riv
        px[rx + 1, ry + 1] = c_out

    img.save(path)


def main() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Hewn Stone Obsidian Cabinets & Modal Cards
    build_stone_chassis_panel(KIT_DIR / "slot_cabinet_chassis.png", size=64, margin=10, seed=7)
    build_stone_chassis_panel(FRAMES_DIR / "panel_ornate_card.png", size=64, margin=12, seed=11)

    # 2. Dark-Stained Medieval Oak Wood Planks for Recessed Trays & Shop/Rest Panels
    build_wood_recessed_panel(FRAMES_DIR / "panel_recessed_well.png", size=64, margin=12, seed=19, accent="iron")
    build_wood_recessed_panel(FRAMES_DIR / "panel_recessed_well_gold.png", size=64, margin=12, seed=29, accent="gold")
    build_wood_recessed_panel(FRAMES_DIR / "panel_recessed_well_crimson.png", size=64, margin=12, seed=31, accent="crimson")
    build_wood_recessed_panel(FRAMES_DIR / "panel_cabinet_wood.png", size=64, margin=12, seed=23, accent="iron")
    build_grimoire_page_panel(FRAMES_DIR / "panel_grimoire_page.png", size=64, margin=12, seed=59)
    build_shop_storefront_banner(KIT_DIR / "shop_storefront_banner.png")

    # 3. Weathered Riveted Iron Option 1 Action Buttons (all 5 variants x 3 states)
    btn_map = [
        ("btn_stone", "stone", 31),
        ("btn_gold_ruby", "gold", 37),
        ("btn_emerald_bronze", "emerald", 41),
        ("btn_crimson_iron", "crimson", 43),
        ("btn_cyan_diamond", "arcane", 47),
    ]
    for prefix, var, sd in btn_map:
        for st in ("normal", "hover", "pressed"):
            build_weathered_iron_button(FRAMES_DIR / f"{prefix}_{st}.png", var, st, seed=sd)

    # 4. Hammered Riveted Icon Sockets (Family B)
    build_textured_icon_socket(FRAMES_DIR / "socket_stone_empty.png", "stone", seed=81)
    build_textured_icon_socket(FRAMES_DIR / "socket_gold_active.png", "gold", seed=83)
    build_textured_icon_socket(FRAMES_DIR / "socket_crimson_square.png", "crimson", seed=89)
    build_textured_icon_socket(FRAMES_DIR / "socket_emerald_square.png", "emerald", seed=97)

    print("Generated full textured UI kit (stone panels, oak wood trays, 15 weathered iron buttons, 4 riveted icon sockets).")


if __name__ == "__main__":
    main()
