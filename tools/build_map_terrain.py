#!/usr/bin/env python3
"""Generates 5 seamless 96x96 tileable 16-bit RPG overworld biome terrain textures
for Devil's Gamble's Dungeon Map (replacing the flat tan checkerboard grid):
  - f1_badlands.png : Ochre Badlands (wind-rippled sandstone dunes, cracked earth, pebbles, scrub)
  - f2_crypt.png    : Crypt Catacombs (mossy irregular flagstones, cracked mortar, lichen)
  - f3_frost.png    : Frostpeak Wilds (crusted snowdrifts, glacial slate ridges, frozen earth)
  - f4_vault.png    : Gilded Vault (aged marble treasury stone, tarnished gold inlays, dust)
  - f5_abyss.png    : Infernal Abyss (fractured obsidian basalt, glowing magma fissures, ash)
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "sprites" / "map" / "terrain"


def hash2d(x: int, y: int, seed: int = 0) -> float:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def tile_value_noise(x: float, y: float, px_p: int, py_p: int, seed: int = 0) -> float:
    xi, yi = math.floor(x), math.floor(y)
    xf, yf = x - xi, y - yi
    u = xf * xf * (3.0 - 2.0 * xf)
    v = yf * yf * (3.0 - 2.0 * yf)
    a = hash2d(xi % px_p, yi % py_p, seed)
    b = hash2d((xi + 1) % px_p, yi % py_p, seed)
    c = hash2d(xi % px_p, (yi + 1) % py_p, seed)
    d = hash2d((xi + 1) % px_p, (yi + 1) % py_p, seed)
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v


def tile_fbm(x: float, y: float, p: int, seed: int = 0) -> float:
    return (
        0.62 * tile_value_noise(x, y, p, p, seed)
        + 0.28 * tile_value_noise(x * 2.0, y * 2.0, p * 2, p * 2, seed + 19)
        + 0.10 * tile_value_noise(x * 4.0, y * 4.0, p * 4, p * 4, seed + 47)
    )


def build_badlands(S: int = 96) -> Image.Image:
    """Floor 1: Ochre Badlands sandstone dunes, wind ripples, pebbles & dry scrub."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    px = im.load()
    pal = [
        (146, 110, 68, 255),
        (172, 134, 84, 255),
        (194, 158, 104, 255),
        (212, 180, 124, 255),
    ]
    for y in range(S):
        for x in range(S):
            n = tile_fbm(x / 16.0, y / 16.0, S // 16, seed=7)
            # Seamless sinusoidal wind-blown sand ripples
            rip = math.sin((y / float(S)) * math.tau * 6.0 + n * 4.5) * 0.14
            v = n + rip
            col = pal[0] if v < 0.36 else (pal[1] if v < 0.52 else (pal[2] if v < 0.70 else pal[3]))
            peb = hash2d(x // 2, y // 2, seed=91)
            if peb > 0.986:
                col = (112, 82, 50, 255)
            elif peb < 0.007:
                col = (94, 118, 62, 255)
            px[x, y] = col
    return im


def build_crypt(S: int = 96) -> Image.Image:
    """Floor 2: Mossy cracked dungeon crypt flagstones."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    px = im.load()
    mortar = (30, 32, 42, 255)
    stone = [
        (46, 50, 64, 255),
        (60, 66, 82, 255),
        (76, 84, 102, 255),
        (94, 102, 118, 255),
    ]
    moss = (58, 96, 66, 255)
    moss_hi = (82, 126, 82, 255)
    row_h = 16
    for y in range(S):
        r_idx = y // row_h
        ly = y % row_h
        shift = (r_idx % 2) * 12
        for x in range(S):
            tx = (x + shift) % S
            b_idx = tx // 24
            lx = tx % 24
            n = tile_fbm(x / 16.0, y / 16.0, S // 16, seed=23)
            if ly == 0 or lx == 0 or (ly == 1 and (lx == 1 or lx == 23)):
                px[x, y] = moss if n > 0.66 else mortar
                continue
            sb = (hash2d(b_idx, r_idx, seed=31) - 0.5) * 0.28
            v = 0.48 + sb + (n - 0.5) * 0.34
            if ly == 1:
                v += 0.24
            elif ly == row_h - 1:
                v -= 0.24
            if n > 0.72 and (ly <= 3 or lx <= 3):
                px[x, y] = moss_hi if ly <= 2 else moss
            else:
                px[x, y] = stone[0] if v < 0.34 else (stone[1] if v < 0.52 else (stone[2] if v < 0.72 else stone[3]))
    return im


def build_frost(S: int = 96) -> Image.Image:
    """Floor 3: Frostpeak Wilds drifted snowbanks & glacial slate."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    px = im.load()
    pal = [
        (82, 108, 134, 255),
        (114, 146, 174, 255),
        (152, 184, 208, 255),
        (188, 214, 232, 255),
    ]
    for y in range(S):
        for x in range(S):
            n = tile_fbm(x / 16.0, y / 16.0, S // 16, seed=41)
            drift = math.sin((x / float(S) + y / float(S)) * math.tau * 3.0 + n * 3.6) * 0.14
            v = n + drift
            col = pal[0] if v < 0.34 else (pal[1] if v < 0.52 else (pal[2] if v < 0.72 else pal[3]))
            if hash2d(x // 2, y // 2, seed=43) > 0.988:
                col = (224, 240, 252, 255)
            px[x, y] = col
    return im


def build_vault(S: int = 96) -> Image.Image:
    """Floor 4: Gilded Vault aged royal marble with tarnished gold trim."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    px = im.load()
    seam = (44, 34, 48, 255)
    gold = (156, 122, 54, 255)
    marble = [
        (68, 56, 76, 255),
        (86, 72, 94, 255),
        (106, 90, 114, 255),
        (126, 110, 132, 255),
    ]
    for y in range(S):
        ly = y % 24
        for x in range(S):
            lx = x % 24
            n = tile_fbm(x / 16.0, y / 16.0, S // 16, seed=61)
            if ly == 0 or lx == 0:
                px[x, y] = seam
            elif (ly == 2 or ly == 22 or lx == 2 or lx == 22) and not (ly < 2 or lx < 2 or ly > 22 or lx > 22):
                px[x, y] = gold if n > 0.32 else seam
            else:
                v = n + (0.14 if ly < 6 else -0.06)
                px[x, y] = marble[0] if v < 0.36 else (marble[1] if v < 0.54 else (marble[2] if v < 0.72 else marble[3]))
    return im


def build_abyss(S: int = 96) -> Image.Image:
    """Floor 5: Infernal Abyss fractured obsidian basalt with glowing magma cracks."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    px = im.load()
    basalt = [
        (26, 18, 28, 255),
        (40, 28, 40, 255),
        (56, 40, 52, 255),
        (74, 52, 62, 255),
    ]
    lava_dk = (164, 42, 24, 255)
    lava_hi = (242, 118, 34, 255)
    for y in range(S):
        for x in range(S):
            n = tile_fbm(x / 16.0, y / 16.0, S // 16, seed=83)
            ridge = abs(tile_fbm(x / 12.0, y / 12.0, S // 12, seed=89) - 0.5)
            if ridge < 0.028:
                px[x, y] = lava_hi if ridge < 0.012 else lava_dk
            else:
                px[x, y] = basalt[0] if n < 0.35 else (basalt[1] if n < 0.54 else (basalt[2] if n < 0.74 else basalt[3]))
    return im


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "f1_badlands.png": build_badlands(),
        "f2_crypt.png": build_crypt(),
        "f3_frost.png": build_frost(),
        "f4_vault.png": build_vault(),
        "f5_abyss.png": build_abyss(),
    }
    for fname, im in builders.items():
        im.save(OUT_DIR / fname)
    print(f"Generated {len(builders)} seamless 96x96 RPG overworld terrain tiles in {OUT_DIR}")


if __name__ == "__main__":
    main()
