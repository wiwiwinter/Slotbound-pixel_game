"""Generate rich 16-bit pixel-art battle arena backgrounds (nearest-neighbor 2x) for Devil's Gamble."""
from pathlib import Path
import math
import random
from PIL import Image

OUT_DIR = Path("assets/sprites/environment")

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def lerp_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, t))
    return (
        int(a[0] + (b[0] - a[0]) * t),
        int(a[1] + (b[1] - a[1]) * t),
        int(a[2] + (b[2] - a[2]) * t),
    )


def dither_band(img: Image.Image, y0: int, y1: int, stops: list[tuple[int, int, int]]) -> None:
    w, h = img.size
    px = img.load()
    span = max(1, y1 - y0)
    n = len(stops) - 1
    for y in range(max(0, y0), min(h, y1)):
        t = (y - y0) / float(span) * n
        idx = min(n - 1, int(t))
        frac = t - idx
        c0, c1 = stops[idx], stops[idx + 1]
        for x in range(w):
            thresh = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
            px[x, y] = c1 if frac > thresh else c0


def rect(img: Image.Image, x: int, y: int, rw: int, rh: int, col: tuple[int, int, int]) -> None:
    w, h = img.size
    px = img.load()
    for yy in range(max(0, y), min(h, y + rh)):
        for xx in range(max(0, x), min(w, x + rw)):
            px[xx, yy] = col


def dither_radial_glow(
    img: Image.Image,
    cx: int,
    cy: int,
    radius: float,
    glow_col: tuple[int, int, int],
    strength: float = 0.55,
    max_y: int = 9999,
) -> None:
    w, h = img.size
    px = img.load()
    r2 = radius * radius
    for y in range(max(0, int(cy - radius)), min(min(h, max_y), int(cy + radius) + 1)):
        for x in range(max(0, int(cx - radius)), min(w, int(cx + radius) + 1)):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= r2:
                falloff = (1.0 - math.sqrt(d2) / radius) * strength
                thresh = (BAYER4[y & 3][x & 3] + 0.5) / 16.0
                if falloff > thresh * 0.85:
                    cur = px[x, y]
                    px[x, y] = lerp_rgb(cur, glow_col, min(0.75, falloff))


def save_2x(img: Image.Image, path: Path, target_size: tuple[int, int]) -> None:
    up = img.resize(target_size, Image.Resampling.NEAREST)
    up.save(path, "PNG")


def gen_canyon() -> None:
    # Base 160x80 -> 320x160
    w, h = 160, 80
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(101)

    # 1. Warm dusk canyon sky with Bayer dithering
    dither_band(img, 0, 44, [
        hex_rgb("#5A3B47"),
        hex_rgb("#8D564E"),
        hex_rgb("#C48358"),
        hex_rgb("#E3B478"),
    ])

    # Low desert sun + pixel clouds
    dither_radial_glow(img, 126, 17, 16, hex_rgb("#FFE59E"), 0.72, 42)
    for dy in range(-5, 6):
        for dx in range(-5, 6):
            if dx * dx + dy * dy <= 22:
                px[126 + dx, 17 + dy] = hex_rgb("#FFF0B8") if (dx * dx + dy * dy <= 10) else hex_rgb("#F7C86A")
    # Stepped pixel clouds
    for cx, cy, cw in [(26, 9, 24), (78, 13, 30), (138, 8, 18)]:
        rect(img, cx, cy, cw, 2, hex_rgb("#F0C892"))
        rect(img, cx + 3, cy - 2, cw - 6, 2, hex_rgb("#F8D9A8"))
        rect(img, cx + 2, cy + 2, cw - 4, 1, hex_rgb("#B87B58"))

    # 2. Far jagged canyon mesas
    far_col = hex_rgb("#875645")
    far_hi = hex_rgb("#A66F55")
    far_sh = hex_rgb("#694136")
    mesas_far = [(4, 18, 30), (36, 14, 36), (76, 20, 28), (108, 13, 34), (144, 21, 20)]
    for mx, my, mw in mesas_far:
        rect(img, mx, my, mw, 44 - my, far_col)
        rect(img, mx + 2, my - 2, mw - 4, 2, far_col)
        rect(img, mx + 2, my - 2, mw - 6, 1, far_hi)
        # Stepped strata lines + right shadow edge
        rect(img, mx + mw - 3, my, 3, 44 - my, far_sh)
        for sy in range(my + 5, 42, 6):
            rect(img, mx + 2, sy, mw - 6, 1, far_sh)

    # 3. Midground canyon ridge wall with weathered palisade & watchtower
    ridge_col = hex_rgb("#663E2E")
    ridge_hi = hex_rgb("#8A563E")
    ridge_dk = hex_rgb("#4A2B20")
    for x in range(w):
        ry = 36 + int(math.sin(x * 0.085) * 2.5 + math.cos(x * 0.19) * 1.2)
        rect(img, x, ry, 1, 45 - ry, ridge_col)
        px[x, ry] = ridge_hi
        if x % 5 == 0:
            rect(img, x, ry + 2, 1, 43 - ry, ridge_dk)

    # Detailed frontier outpost tower on left
    rect(img, 12, 13, 18, 32, hex_rgb("#5E3828"))
    rect(img, 12, 13, 2, 32, hex_rgb("#7D4D37"))
    rect(img, 28, 13, 2, 32, hex_rgb("#3F2318"))
    # Pitched crimson roof
    rect(img, 10, 11, 22, 3, hex_rgb("#7C252C"))
    rect(img, 12, 9, 18, 2, hex_rgb("#9E353B"))
    rect(img, 14, 8, 14, 1, hex_rgb("#C4524C"))
    # Glowing lantern window
    rect(img, 17, 19, 8, 9, hex_rgb("#241519"))
    rect(img, 19, 22, 4, 5, hex_rgb("#F5B942"))
    rect(img, 20, 21, 2, 2, hex_rgb("#FFF2B8"))
    dither_radial_glow(img, 21, 24, 9, hex_rgb("#F5B942"), 0.45, 44)
    # Horizontal timber beams
    rect(img, 12, 31, 18, 2, hex_rgb("#3F2318"))
    rect(img, 12, 39, 18, 2, hex_rgb("#3F2318"))

    # Desert cacti & dead tree silhouettes on right
    def draw_cactus(cx: int, cy: int) -> None:
        c0, c1, c2 = hex_rgb("#3A5F3D"), hex_rgb("#548451"), hex_rgb("#263F2B")
        rect(img, cx, cy - 9, 3, 10, c0)
        rect(img, cx, cy - 9, 1, 9, c1)
        rect(img, cx - 3, cy - 6, 3, 2, c0)
        rect(img, cx - 3, cy - 8, 2, 2, c1)
        rect(img, cx + 3, cy - 5, 3, 2, c0)
        rect(img, cx + 4, cy - 7, 2, 2, c2)

    draw_cactus(134, 44)
    draw_cactus(147, 43)
    # Gnarled dry tree
    rect(img, 118, 31, 2, 14, hex_rgb("#3B241A"))
    rect(img, 114, 34, 4, 1, hex_rgb("#3B241A"))
    rect(img, 120, 33, 5, 1, hex_rgb("#3B241A"))
    rect(img, 124, 32, 2, 1, hex_rgb("#3B241A"))

    # 4. Textured Ochre Badlands battle floor (cracked earth, pebbles, warm shading)
    dither_band(img, 45, 80, [
        hex_rgb("#A67247"),
        hex_rgb("#B58052"),
        hex_rgb("#9B6840"),
        hex_rgb("#7F5131"),
    ])
    rect(img, 0, 44, w, 1, hex_rgb("#4A2B20"))
    rect(img, 0, 45, w, 1, hex_rgb("#D49C6A"))
    for _ in range(52):
        rx = rng.randint(2, w - 6)
        ry = rng.randint(48, h - 4)
        rw = rng.randint(2, 5)
        rect(img, rx, ry, rw, 1, hex_rgb("#7A4D2E"))
        if rng.random() < 0.5:
            rect(img, rx, ry - 1, max(1, rw - 1), 1, hex_rgb("#CC9664"))
    # Ground crack lines
    for gx, gy in [(24, 62), (76, 56), (118, 66)]:
        rect(img, gx, gy, 5, 1, hex_rgb("#633C24"))
        rect(img, gx + 4, gy + 1, 4, 1, hex_rgb("#633C24"))
        rect(img, gx + 7, gy + 2, 3, 1, hex_rgb("#633C24"))

    save_2x(img, OUT_DIR / "canyon_arena_bg.png", (320, 160))


def gen_crypt() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(202)

    # 1. Deep gothic stone wall with staggered pixel masonry
    dither_band(img, 0, 56, [
        hex_rgb("#141021"),
        hex_rgb("#1E1830"),
        hex_rgb("#261F3B"),
    ])
    mortar = hex_rgb("#100D1B")
    brick_hi = hex_rgb("#352C4F")
    brick_moss = hex_rgb("#2B403C")
    for row_i, y in enumerate(range(0, 56, 7)):
        rect(img, 0, y, w, 1, mortar)
        off = 7 if (row_i % 2 == 1) else 0
        for x in range(off, w, 14):
            rect(img, x, y, 1, 7, mortar)
            if rng.random() < 0.35:
                rect(img, x + 2, y + 1, 4, 1, brick_hi)
            if rng.random() < 0.14:
                rect(img, x + 1, y + 5, 3, 2, brick_moss)

    # 2. Three Gothic arched alcoves with flickering purple soul torches & hanging chains
    for ax in [14, 68, 122]:
        # Outer stone arch frame
        rect(img, ax, 10, 38, 46, hex_rgb("#2B2340"))
        rect(img, ax + 2, 8, 34, 2, hex_rgb("#3A3054"))
        rect(img, ax + 5, 6, 28, 2, hex_rgb("#483C66"))
        # Dark recessed interior
        rect(img, ax + 4, 12, 30, 44, hex_rgb("#120E1D"))
        rect(img, ax + 6, 10, 26, 2, hex_rgb("#120E1D"))
        rect(img, ax + 9, 8, 20, 2, hex_rgb("#120E1D"))
        # Iron grate bars in back of alcove
        for bx in range(ax + 8, ax + 32, 6):
            rect(img, bx, 12, 1, 42, hex_rgb("#1F1A2E"))
        # Wall sconce & violet soul flame
        cx = ax + 19
        rect(img, cx - 2, 32, 4, 10, hex_rgb("#4C435E"))
        rect(img, cx - 4, 30, 8, 2, hex_rgb("#6E6285"))
        dither_radial_glow(img, cx, 26, 16, hex_rgb("#8B5CF6"), 0.62, 55)
        rect(img, cx - 3, 25, 6, 5, hex_rgb("#7C4DFF"))
        rect(img, cx - 2, 22, 4, 5, hex_rgb("#C49CFF"))
        rect(img, cx - 1, 21, 2, 3, hex_rgb("#F5E8FF"))
        px[cx, 19] = hex_rgb("#FFFFFF")

    # Hanging iron chains between arches
    for chx in [58, 114]:
        for cy in range(0, 26, 3):
            rect(img, chx, cy, 2, 2, hex_rgb("#463E59"))
            px[chx, cy] = hex_rgb("#6B6082")

    # 3. Cracked flagstone crypt floor with depth perspective & scattered bones
    dither_band(img, 56, 90, [
        hex_rgb("#342C44"),
        hex_rgb("#2A2338"),
        hex_rgb("#1F192B"),
    ])
    rect(img, 0, 55, w, 1, hex_rgb("#100D1B"))
    rect(img, 0, 56, w, 1, hex_rgb("#584B70"))
    for row_i, y in enumerate(range(56, 90, 9)):
        rect(img, 0, y, w, 1, hex_rgb("#151120"))
        off = 10 if (row_i % 2 == 1) else 0
        for x in range(off, w, 20):
            rect(img, x, y, 1, 9, hex_rgb("#151120"))
            rect(img, x + 2, y + 1, 8, 1, hex_rgb("#463B5C"))
            if rng.random() < 0.25:
                rect(img, x + 5, y + 4, 4, 1, hex_rgb("#1B1628"))
                rect(img, x + 8, y + 5, 3, 1, hex_rgb("#1B1628"))
    # Subtle skull & moss props along back floor edge
    for sx in [36, 140]:
        rect(img, sx, 58, 4, 3, hex_rgb("#B5ADC4"))
        px[sx + 1, 59] = hex_rgb("#1C1726")
        px[sx + 3, 59] = hex_rgb("#1C1726")

    save_2x(img, OUT_DIR / "crypt_arena_bg.png", (348, 180))


def gen_vault() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(303)

    # 1. Crimson velvet pleated drapes with gold trim
    dither_band(img, 0, 58, [
        hex_rgb("#380F18"),
        hex_rgb("#541724"),
        hex_rgb("#42111C"),
    ])
    for x in range(0, w, 12):
        rect(img, x, 0, 3, 58, hex_rgb("#6E2030"))
        rect(img, x + 3, 0, 1, 58, hex_rgb("#872B3E"))
        rect(img, x + 8, 0, 2, 58, hex_rgb("#260910"))
    # Ornate gold frieze molding along top & wainscot
    rect(img, 0, 3, w, 2, hex_rgb("#C98E2E"))
    rect(img, 0, 5, w, 1, hex_rgb("#6E4414"))
    for x in range(4, w, 8):
        rect(img, x, 3, 3, 1, hex_rgb("#FFE07D"))
    rect(img, 0, 52, w, 2, hex_rgb("#C98E2E"))
    rect(img, 0, 54, w, 3, hex_rgb("#30121C"))

    # 2. Three fluted gilded marble columns with capitals & bases
    for cx in [22, 82, 142]:
        # Shadow behind column
        rect(img, cx + 10, 6, 3, 52, hex_rgb("#21080E"))
        # Column shaft
        rect(img, cx, 10, 10, 44, hex_rgb("#B57C24"))
        rect(img, cx + 1, 10, 2, 44, hex_rgb("#F2C45A"))
        rect(img, cx + 3, 10, 1, 44, hex_rgb("#FFF0A6"))
        rect(img, cx + 6, 10, 1, 44, hex_rgb("#8C5B16"))
        rect(img, cx + 8, 10, 2, 44, hex_rgb("#6E4410"))
        # Ornate capital & plinth
        rect(img, cx - 2, 6, 14, 4, hex_rgb("#E3AD42"))
        rect(img, cx - 2, 6, 14, 1, hex_rgb("#FFF0A6"))
        rect(img, cx - 2, 54, 14, 4, hex_rgb("#B57C24"))
        rect(img, cx - 2, 54, 14, 1, hex_rgb("#F2C45A"))

    # 3. Overflowing pixel coin mounds & sparkle glints along floor edge
    for mx in [6, 38, 56, 102, 120, 158]:
        mw = rng.randint(10, 16)
        mh = rng.randint(4, 7)
        for dy in range(mh):
            span = max(2, mw - dy * 2)
            rect(img, mx + dy, 57 - dy, span, 1, hex_rgb("#C98E2E") if dy < 2 else hex_rgb("#F5C44C"))
        px[mx + mw // 2, 57 - mh + 1] = hex_rgb("#FFF8C4")
        dither_radial_glow(img, mx + mw // 2, 56, 8, hex_rgb("#F5C44C"), 0.35, 58)

    # 4. Checkered obsidian & purple-slate marble vault floor with gold border
    rect(img, 0, 58, w, 2, hex_rgb("#F5C44C"))
    rect(img, 0, 60, w, 1, hex_rgb("#7A4F16"))
    c_a = hex_rgb("#261E33")
    c_b = hex_rgb("#1A1424")
    c_hi = hex_rgb("#382D4A")
    for row_i, y in enumerate(range(61, 90, 10)):
        for col_i, x in enumerate(range(0, w, 16)):
            col = c_a if ((row_i + col_i) % 2 == 0) else c_b
            rect(img, x, y, 16, 10, col)
            if col == c_a:
                rect(img, x + 1, y + 1, 14, 1, c_hi)

    save_2x(img, OUT_DIR / "vault_arena_bg.png", (348, 180))


def gen_abyssal() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(404)

    # 1. Deep cosmic void sky with Bayer dithering & twinkling pixel stars
    dither_band(img, 0, 56, [
        hex_rgb("#070512"),
        hex_rgb("#110B26"),
        hex_rgb("#1E123B"),
    ])
    for _ in range(44):
        sx = rng.randint(2, w - 3)
        sy = rng.randint(2, 50)
        sc = rng.choice([hex_rgb("#7DF3FF"), hex_rgb("#D8A6FF"), hex_rgb("#FFFFFF"), hex_rgb("#9B72E8")])
        px[sx, sy] = sc
        if rng.random() < 0.22:
            for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                if 0 <= sx + ox < w and 0 <= sy + oy < 54:
                    px[sx + ox, sy + oy] = lerp_rgb(px[sx + ox, sy + oy], sc, 0.45)

    # 2. Swirling pixel void rift portal in center
    cx, cy = w // 2, 27
    dither_radial_glow(img, cx, cy, 28, hex_rgb("#7C3AED"), 0.65, 56)
    for y in range(max(0, cy - 22), min(56, cy + 23)):
        for x in range(max(0, cx - 22), min(w, cx + 23)):
            dist = math.hypot(x - cx, y - cy)
            if 15.5 <= dist <= 20.5:
                px[x, y] = hex_rgb("#9B5DE5") if ((x + y) % 2 == 0) else hex_rgb("#5B2A86")
            elif 10.5 <= dist <= 13.5:
                px[x, y] = hex_rgb("#5CE1E6") if ((x ^ y) & 1) else hex_rgb("#B8F4FF")
            elif dist < 10.5:
                px[x, y] = hex_rgb("#0B071A") if dist < 7.5 else hex_rgb("#1E123B")

    # 3. Cracked obsidian monoliths with glowing cyan runes
    for ox, oy, ow, oh in [(10, 16, 16, 40), (34, 24, 13, 32), (126, 22, 13, 34), (148, 14, 16, 42)]:
        rect(img, ox, oy, ow, oh, hex_rgb("#191429"))
        rect(img, ox, oy, ow, 2, hex_rgb("#3B3059"))
        rect(img, ox, oy, 2, oh, hex_rgb("#2C2444"))
        rect(img, ox + ow - 2, oy, 2, oh, hex_rgb("#0E0B18"))
        # Glowing cyan rune strip
        rx = ox + ow // 2 - 1
        rect(img, rx, oy + 6, 2, oh - 12, hex_rgb("#5CE1E6"))
        for ry in range(oy + 9, oy + oh - 8, 6):
            rect(img, rx - 2, ry, 6, 1, hex_rgb("#9B5DE5"))

    # 4. Perspective void stone floor with glowing cyan ritual ring
    dither_band(img, 56, 90, [
        hex_rgb("#1A132C"),
        hex_rgb("#120D21"),
        hex_rgb("#0B0816"),
    ])
    rect(img, 0, 56, w, 1, hex_rgb("#C77DFF"))
    rect(img, 0, 57, w, 1, hex_rgb("#5B2A86"))
    # Perspective floor lines radiating from center horizon
    for gx in range(-40, w + 41, 22):
        for y in range(58, 90):
            t = (y - 58) / 32.0
            x = int(w * 0.5 + (gx - w * 0.5) * (1.0 + t * 0.65))
            if 0 <= x < w:
                px[x, y] = hex_rgb("#2C204A")
    # Glowing pixel ritual ellipse on arena floor
    for deg in range(0, 360, 2):
        rad = math.radians(deg)
        ex = int(w * 0.5 + math.cos(rad) * 36.0)
        ey = int(74 + math.sin(rad) * 9.0)
        if 0 <= ex < w and 58 <= ey < h:
            px[ex, ey] = hex_rgb("#5CE1E6")
            if ey + 1 < h:
                px[ex, ey + 1] = hex_rgb("#3699B8")

    save_2x(img, OUT_DIR / "abyssal_arena_bg.png", (348, 180))


def gen_boss_throne() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()

    # 1. Blood-crimson dithered cataclysm sky
    dither_band(img, 0, 56, [
        hex_rgb("#1A070C"),
        hex_rgb("#380D16"),
        hex_rgb("#571620"),
    ])

    # 2. Jagged gothic obsidian cathedral spires
    spire_dk = hex_rgb("#140D18")
    spire_hi = hex_rgb("#2D1E30")
    for sx, top_y, base_w in [(12, 16, 16), (32, 8, 18), (58, 22, 14), (116, 22, 14), (140, 8, 18), (160, 16, 16)]:
        for y in range(top_y, 56):
            frac = (y - top_y) / float(max(1, 56 - top_y))
            hw = max(1, int(base_w * 0.5 * frac))
            rect(img, sx - hw, y, hw * 2, 1, spire_dk)
            px[max(0, sx - hw), y] = spire_hi

    # 3. Twin blazing iron braziers with dithered firelight
    for bx in [42, 132]:
        dither_radial_glow(img, bx, 28, 20, hex_rgb("#F25F3A"), 0.65, 56)
        rect(img, bx - 6, 36, 12, 20, hex_rgb("#261D2C"))
        rect(img, bx - 6, 36, 2, 20, hex_rgb("#42344D"))
        rect(img, bx - 8, 34, 16, 3, hex_rgb("#4E3D59"))
        # Layered pixel flame (outer -> mid -> hot core)
        for fy in range(18, 34):
            frac = (fy - 18) / 16.0
            hw = max(1, int(7 * frac))
            rect(img, bx - hw, fy, hw * 2, 1, hex_rgb("#E83B3B"))
        for fy in range(21, 34):
            frac = (fy - 21) / 13.0
            hw = max(1, int(5 * frac))
            rect(img, bx - hw, fy, hw * 2, 1, hex_rgb("#FF9234"))
        for fy in range(25, 34):
            frac = (fy - 25) / 9.0
            hw = max(1, int(3 * frac))
            rect(img, bx - hw, fy, hw * 2, 1, hex_rgb("#FFE57F"))

    # 4. Cracked obsidian throne floor + crimson-gold ritual seal
    dither_band(img, 56, 90, [
        hex_rgb("#241924"),
        hex_rgb("#1B121C"),
        hex_rgb("#120C14"),
    ])
    rect(img, 0, 56, w, 1, hex_rgb("#D93848"))
    rect(img, 0, 57, w, 1, hex_rgb("#6E1A26"))
    for y in range(62, 90, 9):
        rect(img, 0, y, w, 1, hex_rgb("#120B14"))
    for deg in range(0, 360, 2):
        rad = math.radians(deg)
        x1, y1 = int(w * 0.5 + math.cos(rad) * 42.0), int(74 + math.sin(rad) * 10.0)
        x2, y2 = int(w * 0.5 + math.cos(rad) * 30.0), int(74 + math.sin(rad) * 7.0)
        if 0 <= x1 < w and 58 <= y1 < h:
            px[x1, y1] = hex_rgb("#E84A5F")
        if 0 <= x2 < w and 58 <= y2 < h:
            px[x2, y2] = hex_rgb("#F5B942")

    save_2x(img, OUT_DIR / "boss_throne_bg.png", (348, 180))


def gen_sanctuary_rest() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(505)

    # 1. Starry indigo night sky + crescent moon
    dither_band(img, 0, 56, [
        hex_rgb("#0B1124"),
        hex_rgb("#151F3B"),
        hex_rgb("#202D4F"),
    ])
    for _ in range(36):
        sx = rng.randint(2, w - 3)
        sy = rng.randint(2, 46)
        px[sx, sy] = rng.choice([hex_rgb("#FFF6D6"), hex_rgb("#B8D4FF"), hex_rgb("#7C98CC")])
    # Pixel crescent moon top-right
    mx, my = 142, 14
    for dy in range(-6, 7):
        for dx in range(-6, 7):
            if dx * dx + dy * dy <= 32 and (dx - 3) ** 2 + (dy + 1) ** 2 > 22:
                px[mx + dx, my + dy] = hex_rgb("#FFF3C4")

    # 2. Ruined sanctuary stone walls on left & right
    for rx, ry, rw in [(0, 28, 36), (138, 24, 36)]:
        rect(img, rx, ry, rw, 56 - ry, hex_rgb("#262B3D"))
        rect(img, rx, ry, rw, 2, hex_rgb("#3D4561"))
        for by in range(ry + 6, 56, 6):
            rect(img, rx, by, rw, 1, hex_rgb("#181C29"))
        for bx in range(rx + 6, rx + rw, 10):
            rect(img, bx, ry, 1, 56 - ry, hex_rgb("#181C29"))

    # 3. Cozy blazing stone campfire brazier with warm dithered glow
    cx = w // 2
    dither_radial_glow(img, cx, 46, 38, hex_rgb("#E8833A"), 0.72, 57)
    dither_radial_glow(img, cx, 46, 20, hex_rgb("#FFD166"), 0.55, 57)
    # Stone courtyard floor
    dither_band(img, 56, 90, [
        hex_rgb("#3A3138"),
        hex_rgb("#2C242B"),
        hex_rgb("#1F1920"),
    ])
    rect(img, 0, 56, w, 1, hex_rgb("#6E5955"))
    dither_radial_glow(img, cx, 58, 36, hex_rgb("#D97A36"), 0.45, 90)
    # Brazier bowl & layered pixel campfire flame (outer -> mid -> hot core)
    rect(img, cx - 8, 52, 16, 8, hex_rgb("#2E262B"))
    rect(img, cx - 9, 51, 18, 2, hex_rgb("#54464E"))
    for fy in range(34, 51):
        frac = (fy - 34) / 17.0
        hw = max(1, int(7 * frac))
        rect(img, cx - hw, fy, hw * 2, 1, hex_rgb("#F26419"))
    for fy in range(38, 51):
        frac = (fy - 38) / 13.0
        hw = max(1, int(5 * frac))
        rect(img, cx - hw, fy, hw * 2, 1, hex_rgb("#F6AE2D"))
    for fy in range(42, 51):
        frac = (fy - 42) / 9.0
        hw = max(1, int(3 * frac))
        rect(img, cx - hw, fy, hw * 2, 1, hex_rgb("#FFF3B0"))

    save_2x(img, OUT_DIR / "sanctuary_rest_bg.png", (348, 180))


def gen_treasure_shop() -> None:
    # Base 174x90 -> 348x180
    w, h = 174, 90
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(606)

    # 1. Grained dark-oak tavern wall planks
    dither_band(img, 0, 58, [
        hex_rgb("#1E1512"),
        hex_rgb("#2B1E18"),
        hex_rgb("#241813"),
    ])
    for y in range(0, 58, 7):
        rect(img, 0, y, w, 1, hex_rgb("#140D0B"))
        rect(img, 0, y + 1, w, 1, hex_rgb("#38271F"))
        for _ in range(6):
            gx = rng.randint(4, w - 12)
            rect(img, gx, y + 3, rng.randint(4, 10), 1, hex_rgb("#1B120F"))

    # 2. Wooden display shelves with pixel potion bottles & gold chalices in center
    for sy in [24, 40]:
        rect(img, 58, sy, 58, 3, hex_rgb("#4A3224"))
        rect(img, 58, sy, 58, 1, hex_rgb("#6E4B35"))
        rect(img, 58, sy + 3, 58, 1, hex_rgb("#140D0B"))
    # Colorful pixel potion flasks on top shelf
    for px_x, pcol, phi in [(64, "#D93848", "#FF8A95"), (74, "#3AA6E8", "#9EE4FF"), (84, "#4CC96E", "#A8FFBC"), (96, "#9B5DE5", "#DFB8FF"), (106, "#F5B942", "#FFF0A6")]:
        rect(img, px_x, 18, 5, 6, hex_rgb(pcol))
        rect(img, px_x + 1, 16, 3, 2, hex_rgb("#A89888"))
        px[px_x + 1, 19] = hex_rgb(phi)
        px[px_x + 1, 20] = hex_rgb(phi)
    # Gold goblets & coin stacks on lower shelf
    for gx in [66, 82, 98]:
        rect(img, gx, 35, 6, 5, hex_rgb("#C98E2E"))
        rect(img, gx + 1, 34, 4, 2, hex_rgb("#F5C44C"))
        px[gx + 2, 35] = hex_rgb("#FFF8C4")

    # 3. Gold-trimmed emerald merchant banners on left & right
    for bx in [14, 138]:
        rect(img, bx - 2, 5, 26, 2, hex_rgb("#C98E2E"))
        rect(img, bx - 2, 5, 26, 1, hex_rgb("#FFE07D"))
        rect(img, bx, 7, 22, 34, hex_rgb("#1E5942"))
        rect(img, bx + 2, 7, 18, 34, hex_rgb("#267354"))
        rect(img, bx, 7, 2, 34, hex_rgb("#E3AD42"))
        rect(img, bx + 20, 7, 2, 34, hex_rgb("#E3AD42"))
        # Pointed banner bottom
        for dy in range(7):
            span = max(2, 22 - dy * 3)
            rect(img, bx + (22 - span) // 2, 41 + dy, span, 1, hex_rgb("#1E5942"))
        # Gold diamond crest on banner
        cx, cy = bx + 11, 22
        rect(img, cx - 1, cy - 4, 2, 8, hex_rgb("#F5C44C"))
        rect(img, cx - 3, cy - 2, 6, 4, hex_rgb("#F5C44C"))
        rect(img, cx - 1, cy - 1, 2, 2, hex_rgb("#FFF3B0"))

    # 4. Twin hanging iron lanterns with warm Bayer-dithered amber light
    for lx in [48, 126]:
        rect(img, lx, 0, 2, 16, hex_rgb("#3A323D"))
        rect(img, lx - 3, 16, 8, 2, hex_rgb("#594C5E"))
        dither_radial_glow(img, lx + 1, 23, 20, hex_rgb("#F5A623"), 0.62, 58)
        rect(img, lx - 3, 18, 8, 9, hex_rgb("#F59E2D"))
        rect(img, lx - 2, 19, 6, 7, hex_rgb("#FFD966"))
        rect(img, lx - 1, 20, 4, 4, hex_rgb("#FFF8D6"))
        rect(img, lx - 3, 27, 8, 2, hex_rgb("#3A323D"))

    # 5. Beveled timber shop counter across foreground
    rect(img, 0, 58, w, 2, hex_rgb("#7A5438"))
    rect(img, 0, 60, w, 2, hex_rgb("#543826"))
    rect(img, 0, 62, w, 1, hex_rgb("#140D0B"))
    dither_band(img, 63, 90, [
        hex_rgb("#3D2A20"),
        hex_rgb("#2E1F18"),
        hex_rgb("#211611"),
    ])
    for x in range(0, w, 14):
        rect(img, x, 63, 1, 27, hex_rgb("#170F0C"))
        rect(img, x + 1, 63, 1, 27, hex_rgb("#4D3528"))

    save_2x(img, OUT_DIR / "treasure_shop_bg.png", (348, 180))


def gen_title_gate() -> None:
    # Base 155x56 -> 310x112
    w, h = 155, 56
    img = Image.new("RGB", (w, h))
    px = img.load()
    rng = random.Random(707)

    # 1. Bayer-dithered midnight gothic sky + pixel stars + crescent moon
    dither_band(img, 0, 42, [
        hex_rgb("#090717"),
        hex_rgb("#140F2B"),
        hex_rgb("#241942"),
    ])
    for _ in range(28):
        sx = rng.randint(18, w - 19)
        sy = rng.randint(3, 30)
        px[sx, sy] = rng.choice([hex_rgb("#FFF4C8"), hex_rgb("#B8C8FF"), hex_rgb("#8C7CC4")])
    # Crisp pixel crescent moon top-right
    mx, my = 122, 11
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            if dx * dx + dy * dy <= 16 and (dx - 2) ** 2 + (dy + 1) ** 2 > 11:
                px[mx + dx, my + dy] = hex_rgb("#FFF2B8")

    # 2. Distant dark-fantasy castle silhouette
    c_col = hex_rgb("#161126")
    c_hi = hex_rgb("#282042")
    for cx, cy, cw in [(56, 26, 8), (64, 20, 10), (74, 15, 7), (81, 22, 11), (92, 27, 8)]:
        rect(img, cx, cy, cw, 42 - cy, c_col)
        rect(img, cx, cy, 1, 42 - cy, c_hi)
        # Spire tip
        rect(img, cx + cw // 2 - 1, cy - 3, 2, 3, c_col)
        px[cx + cw // 2, cy - 4] = c_hi

    # 3. Stone brick gate pillars on left & right + lintel arch
    for sx in [0, w - 16]:
        rect(img, sx, 0, 16, 42, hex_rgb("#261F36"))
        for row_i, y in enumerate(range(0, 42, 6)):
            rect(img, sx, y, 16, 1, hex_rgb("#120E1D"))
            off = 4 if (row_i % 2 == 1) else 0
            rect(img, sx + off + 6, y, 1, 6, hex_rgb("#120E1D"))
            rect(img, sx + 1, y + 1, 5, 1, hex_rgb("#3C3254"))
    rect(img, 0, 0, w, 4, hex_rgb("#2E2640"))
    rect(img, 0, 4, w, 1, hex_rgb("#120E1D"))

    # Twin wall torches with stepped Bayer-dithered amber firelight (zero smooth circles)
    for tx in [8, w - 9]:
        dither_radial_glow(img, tx, 22, 14, hex_rgb("#F58A2C"), 0.65, 42)
        rect(img, tx - 1, 24, 3, 7, hex_rgb("#3B314A"))
        rect(img, tx - 2, 23, 5, 2, hex_rgb("#6E5F82"))
        rect(img, tx - 2, 19, 5, 4, hex_rgb("#F25F29"))
        rect(img, tx - 1, 17, 3, 5, hex_rgb("#FFB833"))
        rect(img, tx, 18, 1, 3, hex_rgb("#FFF5C0"))

    # 4. Stone dais floor + hero/boss pedestals
    dither_band(img, 42, 56, [
        hex_rgb("#2C243D"),
        hex_rgb("#201A2E"),
        hex_rgb("#161221"),
    ])
    rect(img, 0, 42, w, 1, hex_rgb("#5A4D73"))
    for x in range(0, w, 14):
        rect(img, x, 43, 1, 13, hex_rgb("#120E1C"))
    # Three small pixel plinths for Hero, Skull, Boss preview sprites
    for px_x, pw, hi in [(36, 20, "#6E608A"), (68, 18, "#E3AD42"), (98, 20, "#6E608A")]:
        rect(img, px_x, 45, pw, 6, hex_rgb("#3A304F"))
        rect(img, px_x, 45, pw, 1, hex_rgb(hi))
        rect(img, px_x, 51, pw, 1, hex_rgb("#120E1C"))

    save_2x(img, Path("assets/sprites/ui/frames/title_gate_bg.png"), (310, 112))


def pixel_quantize_main_menu_banner() -> None:
    path = OUT_DIR / "main_menu_banner_bg.png"
    if not path.exists():
        return
    src = Image.open(path).convert("RGB")
    target_w, target_h = src.size  # 640x360
    # Downsample to crisp 160x90 16-bit pixel grid, quantize to 48 colors with dithering, upscale 4x nearest
    small = src.resize((target_w // 4, target_h // 4), Image.Resampling.BILINEAR)
    quant = small.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.FLOYDSTEINBERG).convert("RGB")
    pixelated = quant.resize((target_w, target_h), Image.Resampling.NEAREST)
    pixelated.save(path, "PNG")


if __name__ == "__main__":
    gen_canyon()
    gen_crypt()
    gen_vault()
    gen_abyssal()
    gen_boss_throne()
    gen_sanctuary_rest()
    gen_treasure_shop()
    gen_title_gate()
    pixel_quantize_main_menu_banner()
    print("Generated 8 rich 16-bit pixel-art backgrounds + pixel-quantized main_menu_banner_bg.png.")
