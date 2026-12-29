"""Revamp all 8 combat VFX sprite sheets in assets/sprites/effects/*.png into crisp,
multi-tone 16-bit dark-fantasy pixel art with #140F1C outlines and bright impact cores.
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
    """288x48 (6 frames of 48x48): Sweeping silver-white & antique-gold crescent steel slash."""
    fw, fh, n = 48, 48, 6
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        t = i / (n - 1)
        start_a = -2.2 + t * 1.4
        end_a = start_a + (1.6 - abs(t - 0.45) * 1.4)
        for y in range(fh):
            for x in range(fw):
                dx, dy = x - 22.0, y - 24.0
                r = math.hypot(dx, dy)
                a = math.atan2(dy, dx)
                if start_a <= a <= end_a:
                    frac = (a - start_a) / max(0.01, end_a - start_a)
                    thick = (1.5 + 5.5 * math.sin(frac * math.pi)) * (1.0 - t * 0.45)
                    if abs(r - (15.0 + t * 3.0)) <= thick:
                        if abs(r - (16.5 + t * 3.0)) <= thick * 0.35 and frac > 0.35:
                            px[x, y] = hx("#FFFFFF")
                        elif frac > 0.55:
                            px[x, y] = hx("#FFE68A")
                        else:
                            px[x, y] = hx("#A8C4E0")
        # Impact pixel sparks
        if 1 <= i <= 4:
            for sp_i in range(4):
                sa = end_a - 0.15 * sp_i
                sr = 17.0 + i * 2.0 + (sp_i % 2) * 3.0
                sx, sy = int(22 + math.cos(sa) * sr), int(24 + math.sin(sa) * sr)
                if 2 <= sx < fw - 2 and 2 <= sy < fh - 2:
                    px[sx, sy] = hx("#FFF6BD")
                    px[sx + 1, sy] = hx("#F5B82E")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_slash_sheet.png", "PNG")


def build_lightning_sheet() -> None:
    """240x96 (5 frames of 48x96): Forked cyan-white electric lightning bolt + ground burst."""
    fw, fh, n = 48, 96, 5
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    zig = [0, -5, 4, -6, 5, -3, 3, 0]
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        width = 4 if i in (1, 2) else (2 if i in (0, 3) else 1)
        max_y = int(fh * (0.55 if i == 0 else 0.92))
        for y in range(4, max_y):
            seg = (y * (len(zig) - 1)) / float(fh)
            s0 = int(seg)
            s1 = min(len(zig) - 1, s0 + 1)
            frac = seg - s0
            cx = 24.0 + (zig[s0] * (1.0 - frac) + zig[s1] * frac) * (1.0 if i % 2 == 0 else -0.8)
            for dx in range(-width - 1, width + 2):
                x = int(cx + dx)
                if 2 <= x < fw - 2:
                    if abs(dx) <= max(0, width - 2):
                        px[x, y] = hx("#FFFFFF")
                    elif abs(dx) <= width - 1:
                        px[x, y] = hx("#8AF2FF")
                    else:
                        px[x, y] = hx("#2E8CE6")
        # Ground crackle flash on frames 1..3
        if 1 <= i <= 3:
            for ang_i in range(6):
                ang = ang_i * (math.pi / 3.0) + i * 0.4
                for rr in range(3, 14):
                    gx, gy = int(24 + math.cos(ang) * rr), int(84 + math.sin(ang) * rr * 0.45)
                    if 2 <= gx < fw - 2 and 4 <= gy < fh - 2:
                        px[gx, gy] = hx("#FFFFFF") if rr < 7 else hx("#58D8FF")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_lightning_sheet.png", "PNG")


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


def build_dust_puff_sheet() -> None:
    """96x16 (4 frames of 24x16): Billowing ochre-parchment pixel dust clouds."""
    fw, fh, n = 24, 16, 4
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        px = fr.load()
        puffs = [(8 - i, 10 - i, 3.5), (13, 9 - i, 4.2 - i * 0.4), (17 + i, 11 - i, 3.0)]
        for cx, cy, rad in puffs:
            if rad < 1.2:
                continue
            for y in range(fh):
                for x in range(fw):
                    d = math.hypot(x - cx, y - cy)
                    if d <= rad:
                        px[x, y] = hx("#EFE0BE") if y < cy else hx("#B89A6E")
        sheet.paste(add_outline(fr), (i * fw, 0))
    sheet.save(OUT / "vfx_dust_puff_sheet.png", "PNG")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    build_slash_sheet()
    build_lightning_sheet()
    build_heal_sheet()
    build_shield_sheet()
    build_crit_burst_sheet()
    build_projectile_sheet()
    build_skull_curse_sheet()
    build_dust_puff_sheet()
    print("Revamped all 8 16-bit combat VFX sheets in assets/sprites/effects/.")


if __name__ == "__main__":
    main()
