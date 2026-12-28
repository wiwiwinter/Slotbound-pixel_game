"""Generate a crisp 180x320 16-bit Bayer-dithered portrait moonlit gothic archway
for assets/sprites/environment/main_menu_banner_bg.png (matches UI Art Direction Sheet 1).
"""
import math
import random
from PIL import Image

W, H = 180, 320
BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def bayer(x: int, y: int) -> float:
    return (BAYER4[y & 3][x & 3] + 0.5) / 16.0


def lerp_c(c1, c2, t):
    t = max(0.0, min(1.0, t))
    return (
        int(c1[0] + (c2[0] - c1[0]) * t),
        int(c1[1] + (c2[1] - c1[1]) * t),
        int(c1[2] + (c2[2] - c1[2]) * t),
        255,
    )


def dither_grad(x: int, y: int, palette, t: float):
    n = len(palette) - 1
    scaled = max(0.0, min(float(n), t * n))
    idx = int(scaled)
    frac = scaled - idx
    if idx >= n:
        return palette[-1]
    return palette[idx + 1] if frac > bayer(x, y) else palette[idx]


def main() -> None:
    img = Image.new("RGBA", (W, H), (14, 12, 24, 255))
    px = img.load()
    rng = random.Random(1337)

    # 1. Moonlit starry night sky gradient (Bayer-dithered 16-bit palette)
    sky_pal = [
        (14, 14, 28, 255),
        (22, 24, 48, 255),
        (34, 38, 72, 255),
        (52, 54, 92, 255),
        (74, 68, 108, 255),
    ]
    for y in range(H):
        t = y / 230.0
        for x in range(W):
            px[x, y] = dither_grad(x, y, sky_pal, min(1.0, t))

    # Stars in upper archway sky
    for _ in range(42):
        sx = rng.randint(24, W - 25)
        sy = rng.randint(18, 135)
        bright = rng.choice([(235, 232, 255, 255), (180, 190, 235, 255), (255, 236, 178, 255)])
        px[sx, sy] = bright
        if rng.random() < 0.25 and sx + 1 < W and sy + 1 < H:
            px[sx + 1, sy] = (140, 150, 200, 255)

    # Full glowing crescent/gibbous moon upper-right inside arch
    mx, my, mr = 126, 46, 13
    for y in range(my - mr - 6, my + mr + 7):
        for x in range(mx - mr - 6, mx + mr + 7):
            if 0 <= x < W and 0 <= y < H:
                d = math.hypot(x - mx, y - my)
                if d <= mr:
                    # Subtle craters
                    c = (242, 238, 220, 255) if (x - mx) + (y - my) < 5 else (206, 204, 198, 255)
                    if math.hypot(x - (mx - 3), y - (my + 2)) < 3.2:
                        c = (182, 184, 186, 255)
                    px[x, y] = c
                elif d <= mr + 5 and ((x + y) & 1) == 0:
                    px[x, y] = (102, 108, 146, 255)

    # Layered misty purple/blue night clouds & distant dungeon ridge
    for x in range(W):
        cloud_y = int(146 + 7 * math.sin(x * 0.055) + 4 * math.cos(x * 0.13))
        ridge_y = int(186 + 6 * math.sin(x * 0.04 + 1.2) + 3 * math.cos(x * 0.11))
        for y in range(cloud_y, 248):
            if y < ridge_y:
                px[x, y] = (62, 54, 92, 255) if (y - cloud_y) < 12 or ((x + y) & 1) == 0 else (48, 44, 78, 255)
            else:
                px[x, y] = (32, 34, 54, 255)

    # 2. Cobblestone dungeon floor (y >= 244)
    floor_pal = [(42, 38, 52, 255), (56, 50, 66, 255), (72, 64, 80, 255)]
    for y in range(244, H):
        row_h = 8 if y < 276 else 10
        row_i = (y - 244) // row_h
        in_row = (y - 244) % row_h
        for x in range(W):
            col_w = 18 if y < 276 else 22
            x_off = (col_w // 2) if (row_i % 2 == 1) else 0
            in_col = (x + x_off) % col_w
            if in_row == 0 or in_col == 0:
                px[x, y] = (20, 16, 26, 255)
            elif in_row == 1:
                px[x, y] = floor_pal[2]
            else:
                px[x, y] = floor_pal[1] if ((x + y) % 3 != 0) else floor_pal[0]

    # 3. Gothic Stone Archway (framed around left, top, and right edges)
    arch_cx = W / 2.0
    arch_cy = 104.0
    inner_rx = 66.0
    inner_ry = 82.0
    bevel_rx = 74.0
    bevel_ry = 90.0

    for y in range(H):
        for x in range(W):
            in_opening = False
            on_bevel = False
            if y >= arch_cy:
                if abs(x - arch_cx) < inner_rx and y < 268:
                    in_opening = True
                elif abs(x - arch_cx) < bevel_rx and y < 272:
                    on_bevel = True
            else:
                nx = (x - arch_cx) / inner_rx
                ny = (y - arch_cy) / inner_ry
                d_in = nx * nx + ny * ny
                bx = (x - arch_cx) / bevel_rx
                by = (y - arch_cy) / bevel_ry
                d_bv = bx * bx + by * by
                if d_in < 1.0:
                    in_opening = True
                elif d_bv < 1.0:
                    on_bevel = True

            if in_opening:
                continue

            # Brick / stone masonry pattern
            bh = 12
            bw = 20
            row_i = y // bh
            x_off = (bw // 2) if (row_i & 1) else 0
            in_y = y % bh
            in_x = (x + x_off) % bw

            if on_bevel:
                # Carved inner arch trim stones
                if ((x + y) % 10) == 0:
                    px[x, y] = (22, 18, 30, 255)
                else:
                    px[x, y] = (76, 72, 94, 255) if (x < arch_cx) else (58, 56, 76, 255)
            else:
                if in_y == 0 or in_x == 0:
                    px[x, y] = (18, 15, 26, 255)
                elif in_y == 1:
                    px[x, y] = (62, 60, 82, 255)
                elif in_y == bh - 1:
                    px[x, y] = (28, 26, 40, 255)
                else:
                    shade = (44, 42, 62, 255) if ((row_i + (x + x_off) // bw) & 1) else (38, 36, 54, 255)
                    px[x, y] = shade

    # Pillar stone bases at bottom-left and bottom-right
    for side_x in [0, W - 26]:
        for y in range(256, 274):
            for x in range(side_x, side_x + 26):
                if y in (256, 273) or x in (side_x, side_x + 25):
                    px[x, y] = (18, 15, 26, 255)
                elif y == 257:
                    px[x, y] = (92, 86, 108, 255)
                else:
                    px[x, y] = (58, 54, 74, 255)

    # 4. Twin flickering iron wall torches + warm orange Bayer-dithered glow on left & right pillars
    torches = [(16, 148), (W - 17, 148)]
    for tx, ty in torches:
        # Warm light aura blended onto nearby stone
        for y in range(ty - 34, ty + 35):
            for x in range(tx - 34, tx + 35):
                if 0 <= x < W and 0 <= y < H:
                    d = math.hypot(x - tx, y - (ty - 4))
                    if d < 32.0:
                        strength = max(0.0, 1.0 - d / 32.0) ** 1.7
                        if strength > bayer(x, y) * 0.45:
                            orig = px[x, y]
                            glow = (255, 148, 42)
                            a = min(0.75, strength * 0.72)
                            px[x, y] = (
                                min(255, int(orig[0] * (1 - a) + glow[0] * a)),
                                min(255, int(orig[1] * (1 - a) + glow[1] * a)),
                                min(255, int(orig[2] * (1 - a) + glow[2] * a)),
                                255,
                            )
        # Iron torch sconce bracket
        for y in range(ty + 2, ty + 18):
            for x in range(tx - 2, tx + 3):
                px[x, y] = (24, 20, 28, 255) if abs(x - tx) == 2 else (78, 72, 84, 255)
        for x in range(tx - 4, tx + 5):
            px[x, ty + 2] = (110, 96, 82, 255)
            px[x, ty + 3] = (54, 46, 52, 255)
        # Pixel flame teardrop
        flame_rows = [
            (-10, 0, (255, 240, 160, 255)),
            (-9, 1, (255, 210, 80, 255)),
            (-8, 1, (255, 178, 44, 255)),
            (-7, 2, (255, 146, 32, 255)),
            (-6, 3, (242, 110, 24, 255)),
            (-5, 3, (255, 164, 38, 255)),
            (-4, 4, (255, 210, 80, 255)),
            (-3, 4, (255, 242, 150, 255)),
            (-2, 4, (255, 250, 200, 255)),
            (-1, 3, (255, 224, 110, 255)),
            (0, 3, (240, 128, 28, 255)),
            (1, 2, (196, 72, 20, 255)),
        ]
        for dy, hw, col in flame_rows:
            for dx in range(-hw, hw + 1):
                px[tx + dx, ty + dy] = col
                if abs(dx) <= max(0, hw - 2) and -4 <= dy <= -1:
                    px[tx + dx, ty + dy] = (255, 254, 226, 255)

    out_path = "assets/sprites/environment/main_menu_banner_bg.png"
    img.save(out_path)
    print(f"Wrote {out_path} ({W}x{H})")


if __name__ == "__main__":
    main()
