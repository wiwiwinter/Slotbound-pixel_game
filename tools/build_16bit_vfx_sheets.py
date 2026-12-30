"""Revamp all combat VFX sprite sheets in assets/sprites/effects/*.png into crisp,
multi-tone 16-bit dark-fantasy pixel art with #140F1C outlines and bright impact cores.

Sheets generated:
- vfx_slash_sheet.png       (384x64: 6 frames of 64x64)  Crescent slash smear + dark inner cutout + spark streaks
- vfx_lightning_sheet.png   (576x48: 6 frames of 96x48)  Directional arcane/lightning beam + charge ring + shockwave
- vfx_fire_chain_sheet.png  (576x48: 6 frames of 96x48)  Glowing forged fire-links + flame arcs
- vfx_shockwave_sheet.png   (384x32: 6 frames of 64x32)  Expanding elliptical radial ground shockwave
- vfx_coin_spin_sheet.png   (64x16:  4 frames of 16x16)  Spinning 16-bit gold coin
- vfx_dust_puff_sheet.png   (128x16: 4 frames of 32x16)  Directional skid lines + billowing dust puffs
- vfx_heal_sheet.png        (240x48: 5 frames of 48x48)  Rising emerald & gold pixel crosses + sparkles
- vfx_shield_sheet.png      (240x48: 5 frames of 48x48)  Expanding steel-and-gold runic aegis barrier
- vfx_crit_burst_sheet.png  (240x48: 5 frames of 48x48)  Explosive crimson-gold 8-point starburst + shards
- vfx_projectile_sheet.png  (96x24:  4 frames of 24x24)  Blazing arcane/fire bolt with comet tail
- vfx_skull_curse_sheet.png (240x48: 5 frames of 48x48)  Rising amethyst & crimson spectral hex smoke
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "effects"
INK = (20, 15, 28, 255)


def hx(s: str, a: int = 255) -> tuple[int, int, int, int]:
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def put(px, w: int, h: int, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 1 <= x < w - 1 and 1 <= y < h - 1:
        px[x, y] = col


def add_outline(im: Image.Image) -> Image.Image:
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 24:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 24:
                    dst[x, y] = INK
                    break
    return out


def build_slash_sheet() -> None:
    """384x64 (6 frames of 64x64): Wide tapered crescent smear pointing right (+X),
    with #140F1C dark inner cutout, #FFFFFF hot core, cyan/violet/gold rim, and trailing pixel spark streaks.
    """
    fw, fh, n = 64, 64, 6
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    cx, cy = 24.0, 32.0

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        t = i / float(n - 1)

        # Crescent sweeps from upper-right (-1.85 rad) through 0 (+X) to lower-right (+1.75 rad)
        if i == 0:
            start_a, end_a = -1.75, -0.35
            peak_thick = 5.0
            base_r = 21.0
        elif i == 1:
            start_a, end_a = -1.65, 0.95
            peak_thick = 11.0
            base_r = 23.0
        elif i == 2:
            start_a, end_a = -1.45, 1.55
            peak_thick = 12.5
            base_r = 24.5
        elif i == 3:
            start_a, end_a = -0.85, 1.72
            peak_thick = 9.0
            base_r = 25.5
        elif i == 4:
            start_a, end_a = -0.10, 1.82
            peak_thick = 5.2
            base_r = 26.0
        else:
            start_a, end_a = 0.75, 1.88
            peak_thick = 2.4
            base_r = 26.5

        span = max(0.05, end_a - start_a)
        for y in range(2, fh - 2):
            for x in range(2, fw - 2):
                dx, dy = x - cx, y - cy
                r = math.hypot(dx, dy)
                a = math.atan2(dy, dx)
                if start_a <= a <= end_a:
                    frac = (a - start_a) / span  # 0 at tail, 1 at leading blade tip
                    taper = math.sin(frac * math.pi) ** 0.72
                    # Slight forward flare near tip
                    r_outer = base_r + 3.0 * math.sin(frac * math.pi * 0.85)
                    thick = max(1.0, peak_thick * taper)
                    r_inner = r_outer - thick

                    if r_inner <= r <= r_outer:
                        rel = (r - r_inner) / max(0.01, thick)  # 0 inner edge .. 1 outer leading edge
                        if i <= 3 and rel < 0.24 and frac < 0.86 and thick >= 4.5:
                            # Crisp #140F1C dark inner cutout for bold 16-bit silhouette contrast
                            px[x, y] = INK
                        elif rel >= 0.72 and frac >= 0.22:
                            px[x, y] = hx("#FFFFFF")
                        elif rel >= 0.50:
                            px[x, y] = hx("#FFE88A") if frac > 0.62 else hx("#8AF4FF")
                        elif rel >= 0.32:
                            px[x, y] = hx("#F5B82E") if frac > 0.55 else hx("#9E6CFF")
                        else:
                            # Checkerboard dithered trailing violet-cyan fade
                            if (x + y + i) % 2 == 0 or rel >= 0.25:
                                px[x, y] = hx("#5842A8")

        # Trailing pixel spark streaks & impact glints
        if 1 <= i <= 5:
            spark_count = 7 if i in (2, 3) else 5
            for sp_i in range(spark_count):
                s_frac = 0.15 + 0.78 * (sp_i / float(max(1, spark_count - 1)))
                sa = start_a + span * s_frac - 0.18 * (i - 1) * 0.35
                sr = base_r + 1.5 + ((sp_i * 7 + i * 3) % 6) - 2.0
                sx = int(round(cx + math.cos(sa) * sr))
                sy = int(round(cy + math.sin(sa) * sr))
                # Tangential streak direction
                tx = -math.sin(sa)
                ty = math.cos(sa)
                streak_len = 4 if (sp_i % 2 == 0 and i <= 4) else 2
                for step in range(streak_len):
                    px_x = int(round(sx - tx * step))
                    px_y = int(round(sy - ty * step))
                    col = hx("#FFFFFF") if step == 0 else (hx("#FFE88A") if sp_i % 2 == 0 else hx("#7CEEFF"))
                    put(px, fw, fh, px_x, px_y, col)
                # Leading tip star glint on frames 1..3
                if i in (1, 2, 3) and sp_i == spark_count - 1:
                    for d in (-2, -1, 1, 2):
                        put(px, fw, fh, sx + d, sy, hx("#FFFFFF") if abs(d) == 1 else hx("#FFE88A"))
                        put(px, fw, fh, sx, sy + d, hx("#FFFFFF") if abs(d) == 1 else hx("#7CEEFF"))

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_slash_sheet.png", "PNG")


def build_lightning_sheet() -> None:
    """576x48 (6 frames of 96x48): Directional arcane/lightning beam left->right.
    - Frame 0: Caster charge ring + targeting filament
    - Frames 1-2: White-cyan hot core directional beam + forked arcs + target impact burst
    - Frames 3-5: Electric dissipation + expanding elliptical shockwave at target end
    """
    fw, fh, n = 96, 48, 6
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    cy = 24.0
    zig = [0, -4, 3, -5, 4, -3, 5, -4, 2, 0]

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()

        # Caster charge ring at left (x=12, y=24) on frames 0..2
        if i <= 2:
            ring_r = 7.5 if i == 0 else (9.5 if i == 1 else 6.0)
            for y in range(2, fh - 2):
                for x in range(2, 26):
                    d = math.hypot((x - 12.0) * 1.15, (y - cy) * 0.85)
                    if abs(d - ring_r) <= 1.6:
                        px[x, y] = hx("#FFFFFF") if abs(d - ring_r) < 0.7 else hx("#7AF4FF")
                    elif d < ring_r - 1.5 and i == 0 and ((x + y) % 3 == 0):
                        px[x, y] = hx("#3E98F0")

        # Frame 0: thin targeting filament
        if i == 0:
            for x in range(16, 86):
                seg = ((x - 16) * (len(zig) - 1)) / 70.0
                s0 = int(seg)
                s1 = min(len(zig) - 1, s0 + 1)
                f = seg - s0
                yy = int(round(cy + (zig[s0] * (1.0 - f) + zig[s1] * f) * 0.45))
                if x % 2 == 0:
                    put(px, fw, fh, x, yy, hx("#8AF4FF"))
                else:
                    put(px, fw, fh, x, yy, hx("#FFFFFF"))

        # Frames 1-2: blazing directional white-cyan core beam + secondary crackle forks
        elif i in (1, 2):
            core_half = 3 if i == 1 else 2
            glow_half = 6 if i == 1 else 5
            sign = 1.0 if i == 1 else -0.85
            for x in range(10, 86):
                seg = ((x - 10) * (len(zig) - 1)) / 76.0
                s0 = int(seg)
                s1 = min(len(zig) - 1, s0 + 1)
                f = seg - s0
                by = cy + (zig[s0] * (1.0 - f) + zig[s1] * f) * sign * 0.85
                for dy in range(-glow_half, glow_half + 1):
                    yy = int(round(by + dy))
                    ad = abs(dy)
                    if ad <= core_half - 1:
                        put(px, fw, fh, x, yy, hx("#FFFFFF"))
                    elif ad <= core_half + 1:
                        put(px, fw, fh, x, yy, hx("#7AF4FF"))
                    elif ad <= glow_half - 1:
                        put(px, fw, fh, x, yy, hx("#2E8CE6"))
                    elif (x + yy) % 2 == 0:
                        put(px, fw, fh, x, yy, hx("#7B52D6"))
                # Forked electric tendrils
                if x in (26, 46, 66):
                    dir_y = -1 if (x + i) % 2 == 0 else 1
                    for step in range(1, 10):
                        fx = x + step
                        fy = int(round(by + dir_y * (step * 1.1 + math.sin(step) * 1.5)))
                        put(px, fw, fh, fx, fy, hx("#FFFFFF") if step < 4 else hx("#7AF4FF"))

        # Frames 3-5: electric dissipation segments
        else:
            step_gap = i - 1
            for x in range(14, 86):
                if ((x // 5) + i) % step_gap != 0:
                    continue
                seg = ((x - 14) * (len(zig) - 1)) / 72.0
                s0 = int(seg)
                s1 = min(len(zig) - 1, s0 + 1)
                f = seg - s0
                by = cy + (zig[s0] * (1.0 - f) + zig[s1] * f) * (1.1 if i == 3 else -1.2)
                w_rad = 2 if i == 3 else 1
                for dy in range(-w_rad, w_rad + 1):
                    col = hx("#FFFFFF") if (dy == 0 and i == 3) else (hx("#7AF4FF") if abs(dy) <= 1 else hx("#3B7CE6"))
                    put(px, fw, fh, x, int(round(by + dy)), col)

        # Target impact starburst + elliptical ground shockwave on frames 1..5
        if i >= 1:
            tx, ty = 78.0, cy
            rx = 5.0 + i * 2.0
            ry = 4.0 + i * 1.8
            for y in range(2, fh - 2):
                for x in range(56, fw - 2):
                    nd = math.hypot((x - tx) / rx, (y - ty) / ry)
                    if abs(nd - 1.0) <= (0.24 if i <= 3 else 0.16):
                        if i >= 4 and (x + y) % 2 != 0:
                            continue
                        col = hx("#FFFFFF") if i <= 2 else (hx("#7AF4FF") if i <= 4 else hx("#3E98F0"))
                        px[x, y] = col
            if i in (1, 2):
                # Hot impact diamond at target
                for ang_i in range(8):
                    ang = ang_i * (math.pi / 4.0) + i * 0.25
                    ray = 11 if ang_i % 2 == 0 else 7
                    for rr in range(1, ray):
                        sx = int(round(tx + math.cos(ang) * rr))
                        sy = int(round(ty + math.sin(ang) * rr))
                        put(px, fw, fh, sx, sy, hx("#FFFFFF") if rr < 5 else hx("#7AF4FF"))

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_lightning_sheet.png", "PNG")


def build_fire_chain_sheet() -> None:
    """576x48 (6 frames of 96x48): Glowing forged fire-links + flame arcs for Ultimates & Boss Slams."""
    fw, fh, n = 96, 48, 6
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    cy = 24.0

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()

        # Chain extends across frame on f0-1, locks taut & flares on f2-3, shatters into embers on f4-5
        max_x = 56 if i == 0 else (84 if i == 1 else 90)
        link_spacing = 10
        num_links = max(1, (max_x - 8) // link_spacing)

        if i <= 4:
            for li in range(num_links):
                lx = 10 + li * link_spacing
                # Slight whip wave on f0-1, taut on f2-3, recoiling on f4
                wave = math.sin(li * 0.75 + i * 1.4) * (4.5 if i <= 1 else (1.5 if i <= 3 else 3.0))
                ly = cy + wave
                if i == 4 and li % 2 == 1:
                    continue  # Breaking links on frame 4

                is_horiz = (li % 2 == 0)
                rx = 5.5 if is_horiz else 3.2
                ry = 3.2 if is_horiz else 5.8
                for dy in range(-7, 8):
                    for dx in range(-7, 8):
                        nd = math.hypot(dx / rx, dy / ry)
                        if 0.48 <= nd <= 1.05:
                            x, y = int(round(lx + dx)), int(round(ly + dy))
                            if i in (2, 3) and abs(nd - 0.76) < 0.18:
                                col = hx("#FFFFFF")
                            elif dy < 0:
                                col = hx("#FFE67A")
                            elif nd > 0.85:
                                col = hx("#C8281E")
                            else:
                                col = hx("#FF7A22")
                            put(px, fw, fh, x, y, col)

        # Licking pixel flame arcs + drifting embers
        flame_count = 10 if i in (2, 3) else 7
        for fi in range(flame_count):
            fx_base = 12 + int((max_x - 18) * (fi / float(max(1, flame_count - 1))))
            dir_y = -1 if (fi + i) % 2 == 0 else 1
            arc_h = (6 + (fi * 3 + i * 2) % 8) if i <= 3 else (9 + (fi * 5) % 9)
            for step in range(arc_h):
                fx = fx_base + int(math.sin(step * 0.6 + i) * 2.0) + (i - 2 if i >= 4 else 0)
                fy = int(round(cy + dir_y * (4 + step)))
                if i == 5 and step < 4:
                    continue
                if step < 2:
                    col = hx("#FFFFFF")
                elif step < arc_h * 0.5:
                    col = hx("#FFE270")
                elif step < arc_h * 0.8:
                    col = hx("#FF6A1A")
                else:
                    col = hx("#B8201E")
                put(px, fw, fh, fx, fy, col)
                if step < arc_h * 0.55 and i <= 3:
                    put(px, fw, fh, fx + 1, fy, hx("#FF9632"))

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_fire_chain_sheet.png", "PNG")


def build_shockwave_sheet() -> None:
    """384x32 (6 frames of 64x32): Expanding elliptical radial ground shockwave."""
    fw, fh, n = 64, 32, 6
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    cx, cy = 32.0, 17.0

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        t = i / float(n - 1)
        rx = 7.0 + t * 22.0
        ry = 3.5 + t * 9.5
        thick = 0.42 - t * 0.24

        for y in range(2, fh - 2):
            for x in range(2, fw - 2):
                nd = math.hypot((x - cx) / rx, (y - cy) / ry)
                if abs(nd - 1.0) <= thick:
                    # Break ring into energetic arc segments on last 2 frames
                    if i >= 4:
                        ang = math.atan2(y - cy, x - cx)
                        if int((ang + math.pi) * 3.2 + i) % 2 == 0:
                            continue
                    if abs(nd - 1.0) <= thick * 0.36 and i <= 3:
                        px[x, y] = hx("#FFFFFF")
                    elif nd >= 1.0:
                        px[x, y] = hx("#FFE88A") if i <= 2 else hx("#FF8C2B")
                    else:
                        px[x, y] = hx("#7CE0FF") if i <= 1 else hx("#E64538")

        # Radial ground impact spikes on frames 1..3
        if 1 <= i <= 3:
            for ang_i in range(8):
                ang = ang_i * (math.pi / 4.0) + 0.2
                for rr in range(1, 5):
                    sx = int(round(cx + math.cos(ang) * (rx + rr)))
                    sy = int(round(cy + math.sin(ang) * (ry + rr * 0.45)))
                    put(px, fw, fh, sx, sy, hx("#FFFFFF") if rr <= 2 else hx("#FFE27A"))

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_shockwave_sheet.png", "PNG")


def build_coin_spin_sheet() -> None:
    """64x16 (4 frames of 16x16): Crisp spinning 16-bit gold coin."""
    fw, fh, n = 16, 16, 4
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    rx_frames = [5.2, 3.6, 1.4, 3.6]

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        rx = rx_frames[i]
        ry = 5.2
        cx, cy = 7.5, 7.5

        for y in range(1, fh - 1):
            for x in range(1, fw - 1):
                nd = math.hypot((x - cx) / rx, (y - cy) / ry)
                if nd <= 1.0:
                    if i == 2:
                        # Edge-on bright gleam
                        px[x, y] = hx("#FFFFFF") if y <= 7 else hx("#FFE87A")
                    else:
                        if nd > 0.78:
                            px[x, y] = hx("#FFE87A") if (x - cx) + (y - cy) < 0 else hx("#C47818")
                        else:
                            # Inner face with specular highlight and embossed ridge
                            if (i == 0 and abs(x - 7) <= 0 and 5 <= y <= 10) or (i == 3 and x == 8 and 5 <= y <= 10):
                                px[x, y] = hx("#FFF8C8")
                            elif (x - cx) < -0.5 and (y - cy) < -0.5:
                                px[x, y] = hx("#FFFFFF")
                            else:
                                px[x, y] = hx("#F5B82E")

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_coin_spin_sheet.png", "PNG")


def build_dust_puff_sheet() -> None:
    """128x16 (4 frames of 32x16): Directional skid lines + billowing ochre-parchment dust puffs."""
    fw, fh, n = 32, 16, 4
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))

    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()

        # Directional ground skid lines (frames 0..2)
        if i <= 2:
            skid_len = 14 - i * 3
            for sx in range(4 + i * 2, 4 + i * 2 + skid_len):
                put(px, fw, fh, sx, 13, hx("#F5E8C8") if sx > 10 else hx("#B89A6E"))
                if sx % 2 == 0 and i <= 1:
                    put(px, fw, fh, sx + 2, 11, hx("#DFC89C"))

        # Billowing dust clouds drifting upward and backward
        puffs = [
            (11 - i * 2, 11 - i, 3.6 - i * 0.35),
            (17 - i, 9 - i, 4.6 - i * 0.55),
            (23, 10 - i, 3.5 - i * 0.45),
            (14 - i, 7 - i, 2.8 - i * 0.40) if i >= 1 else (20, 12, 2.6),
        ]
        for pcx, pcy, rad in puffs:
            if rad < 1.1:
                continue
            for y in range(1, fh - 1):
                for x in range(1, fw - 1):
                    d = math.hypot(x - pcx, y - pcy)
                    if d <= rad:
                        if i == 3 and (x + y) % 2 == 0:
                            continue
                        if y < pcy - 0.5:
                            px[x, y] = hx("#F5E8C8")
                        elif y < pcy + 1.0:
                            px[x, y] = hx("#D8C094")
                        else:
                            px[x, y] = hx("#9E8058")

        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_dust_puff_sheet.png", "PNG")


def build_heal_sheet() -> None:
    """240x48 (5 frames of 48x48): Rising emerald & gold pixel crosses + sparkles."""
    fw, fh, n = 48, 48, 5
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    crosses = [(14, 34, 4), (24, 38, 5), (34, 32, 4), (19, 24, 3), (30, 22, 3)]
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        for ci, (bx, by, sz) in enumerate(crosses):
            cy = by - i * 6 + (ci % 2) * 2
            if 5 <= cy < fh - 5:
                for d in range(-sz, sz + 1):
                    px[bx + d, cy] = hx("#8CF2A8") if abs(d) > 1 else hx("#FFFFFF")
                    px[bx, cy + d] = hx("#4CC970") if abs(d) > 1 else hx("#FFFFFF")
                if i < 4:
                    px[bx + sz - 1, cy - sz + 1] = hx("#FFE68A")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_heal_sheet.png", "PNG")


def build_shield_sheet() -> None:
    """240x48 (5 frames of 48x48): Expanding steel-and-gold runic aegis barrier."""
    fw, fh, n = 48, 48, 5
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        rad = 10.0 + i * 2.8
        for y in range(fh):
            for x in range(fw):
                dx, dy = abs(x - 23.5), abs(y - 23.5)
                hex_d = max(dx * 0.866 + dy * 0.5, dy)
                if abs(hex_d - rad) <= 2.2:
                    px[x, y] = hx("#FFFFFF") if abs(hex_d - rad) < 0.8 else (hx("#FFE28A") if i >= 2 else hx("#7CE0FF"))
                elif hex_d < rad and ((x + y) % 5 == 0) and i in (1, 2, 3):
                    px[x, y] = hx("#58C4DD", 180)
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_shield_sheet.png", "PNG")


def build_crit_burst_sheet() -> None:
    """240x48 (5 frames of 48x48): Explosive crimson-gold 8-point starburst + shards."""
    fw, fh, n = 48, 48, 5
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        r_max = 8.0 + i * 4.0
        for ang_i in range(8):
            ang = ang_i * (math.pi / 4.0)
            ray_len = r_max if (ang_i % 2 == 0) else r_max * 0.68
            for rr in range(1, int(ray_len)):
                x, y = int(24 + math.cos(ang) * rr), int(24 + math.sin(ang) * rr)
                if 2 <= x < fw - 2 and 2 <= y < fh - 2:
                    col = hx("#FFFFFF") if rr < 5 else (hx("#FFE28A") if rr < ray_len * 0.65 else hx("#E64538"))
                    px[x, y] = col
                    if rr < ray_len * 0.5:
                        px[x + 1, y] = col
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_crit_burst_sheet.png", "PNG")


def build_projectile_sheet() -> None:
    """96x24 (4 frames of 24x24): Blazing arcane/fire bolt with comet tail."""
    fw, fh, n = 24, 24, 4
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        for y in range(4, 20):
            for x in range(3, 21):
                d = math.hypot((x - 15.0) * 0.9, (y - 12.0) * 1.2)
                if d <= 5.2:
                    px[x, y] = hx("#FFFFFF") if d < 2.2 else (hx("#FFE28A") if d < 3.8 else hx("#F26828"))
                elif x < 14 and abs(y - 12 + int(math.sin(x * 0.5 + i) * 1.5)) <= max(1, (x - 2) // 3):
                    px[x, y] = hx("#FF9B38") if x > 8 else hx("#D63828")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_projectile_sheet.png", "PNG")


def build_skull_curse_sheet() -> None:
    """240x48 (5 frames of 48x48): Rising amethyst & crimson spectral hex smoke."""
    fw, fh, n = 48, 48, 5
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        cy = 32 - i * 4
        r = 7.0 + i * 1.6
        for y in range(fh):
            for x in range(fw):
                d = math.hypot(x - 24.0, y - cy)
                if d <= r:
                    if (abs(x - 21) <= 1 or abs(x - 27) <= 1) and abs(y - (cy - 1)) <= 1:
                        px[x, y] = hx("#FF4D6A")
                    elif d < r * 0.65:
                        px[x, y] = hx("#C278FF")
                    elif ((x + y + i) % 2 == 0):
                        px[x, y] = hx("#6E289E")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_skull_curse_sheet.png", "PNG")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    build_slash_sheet()
    build_lightning_sheet()
    build_fire_chain_sheet()
    build_shockwave_sheet()
    build_coin_spin_sheet()
    build_dust_puff_sheet()
    build_heal_sheet()
    build_shield_sheet()
    build_crit_burst_sheet()
    build_projectile_sheet()
    build_skull_curse_sheet()
    print("Built all 11 16-bit combat VFX sheets in assets/sprites/effects/.")


if __name__ == "__main__":
    main()
