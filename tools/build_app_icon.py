"""Generate high-craft 16-bit dark-fantasy RPG App Icons for Devil's Gamble.

Builds all Android & Desktop launcher icons on a crisp 48x48 pixel-art canvas
and nearest-neighbor upscales cleanly (zero blur):
  - assets/sprites/ui/app_icon.png               (192x192, 4x integer scale)
  - assets/sprites/ui/app_icon_adaptive_fg.png   (432x432, safe-zone centered transparent FG)
  - assets/sprites/ui/app_icon_adaptive_bg.png   (432x432, torchlit obsidian-crimson stone BG)
  - assets/sprites/ui/app_icon_adaptive_mono.png (432x432, crisp white monochrome silhouette)
  - docs/media/devils_gamble_icon_preview.png    (192x192, README preview icon)
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
UI_DIR = ROOT / "assets" / "sprites" / "ui"
DOCS_MEDIA = ROOT / "docs" / "media"

INK = (20, 15, 28, 255)
TRANSP = (0, 0, 0, 0)

# Hue-shifted 16-bit dark-fantasy palette
BG_0 = (16, 11, 24, 255)
BG_1 = (28, 18, 38, 255)
BG_2 = (46, 24, 48, 255)
BG_GLOW = (94, 26, 40, 255)

GOLD_0 = (118, 66, 18, 255)
GOLD_1 = (180, 116, 28, 255)
GOLD_2 = (234, 176, 52, 255)
GOLD_3 = (255, 224, 108, 255)
GOLD_4 = (255, 250, 214, 255)

CRIM_0 = (82, 16, 28, 255)
CRIM_1 = (146, 26, 40, 255)
CRIM_2 = (212, 46, 56, 255)
CRIM_3 = (250, 102, 86, 255)

BONE_0 = (114, 104, 112, 255)
BONE_1 = (168, 158, 156, 255)
BONE_2 = (222, 214, 202, 255)
BONE_3 = (250, 246, 236, 255)

HORN_0 = (74, 48, 52, 255)
HORN_1 = (128, 86, 74, 255)
HORN_2 = (186, 140, 112, 255)
HORN_3 = (232, 198, 162, 255)

STEEL_0 = (64, 74, 96, 255)
STEEL_1 = (116, 130, 158, 255)
STEEL_2 = (176, 192, 218, 255)
STEEL_3 = (236, 244, 255, 255)

FIRE_1 = (236, 84, 24, 255)
FIRE_2 = (255, 176, 44, 255)
FIRE_3 = (255, 244, 168, 255)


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


def add_outline(img: Image.Image) -> Image.Image:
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


def build_bg_48() -> Image.Image:
    """48x48 Torchlit Obsidian-Crimson Dungeon Stone Background."""
    img = Image.new("RGBA", (48, 48), BG_0)
    for y in range(48):
        for x in range(48):
            dx = (x - 23.5) / 22.0
            dy = (y - 23.5) / 22.0
            d = math.sqrt(dx * dx + dy * dy)
            # Subtle dungeon brickwork grid
            row = y // 6
            off = 4 if (row % 2 == 1) else 0
            seam = (y % 6 == 0) or ((x + off) % 8 == 0)
            if d < 0.52:
                col = BG_GLOW if not seam else BG_2
            elif d < 0.78:
                col = BG_2 if not seam else BG_1
            elif d < 1.02:
                col = BG_1 if not seam else BG_0
            else:
                col = BG_0
            put(img, x, y, col)
    return img


def build_emblem_48() -> Image.Image:
    """48x48 Horned Devil's Crowned Skull & Crossed Broadswords Emblem (transparent BG)."""
    img = Image.new("RGBA", (48, 48), TRANSP)

    # 1. Crossed Steel Broadswords behind the skull
    line(img, 9, 11, 37, 39, STEEL_1, 3)
    line(img, 9, 11, 36, 38, STEEL_3, 1)
    line(img, 36, 11, 8, 39, STEEL_0, 3)
    line(img, 36, 11, 9, 38, STEEL_2, 1)
    # Ornate gold crossguards & ruby pommels at bottom corners
    rect(img, 6, 36, 8, 2, GOLD_2)
    rect(img, 7, 36, 6, 1, GOLD_4)
    rect(img, 8, 38, 3, 4, CRIM_1)
    rect(img, 8, 41, 3, 2, GOLD_3)
    rect(img, 34, 36, 8, 2, GOLD_2)
    rect(img, 35, 36, 6, 1, GOLD_4)
    rect(img, 37, 38, 3, 4, CRIM_1)
    rect(img, 37, 41, 3, 2, GOLD_3)

    # 2. Sweeping Curved Devil Horns framing the crown
    # Left horn
    horn_l = [(15, 19, 3), (12, 17, 3), (10, 14, 3), (9, 11, 3), (10, 8, 2), (12, 6, 2), (14, 5, 1)]
    for hx, hy, hw in horn_l:
        rect(img, hx, hy, hw, hw, HORN_1)
        put(img, hx, hy, HORN_3)
        put(img, hx + hw - 1, hy + hw - 1, HORN_0)
    # Right horn (mirrored)
    horn_r = [(30, 19, 3), (33, 17, 3), (35, 14, 3), (36, 11, 3), (36, 8, 2), (34, 6, 2), (33, 5, 1)]
    for hx, hy, hw in horn_r:
        rect(img, hx, hy, hw, hw, HORN_1)
        put(img, hx, hy, HORN_2)
        put(img, hx + hw - 1, hy + hw - 1, HORN_0)

    # 3. Hammered Gold & Ruby Devil's Crown
    rect(img, 16, 12, 16, 6, GOLD_1)
    rect(img, 17, 13, 14, 4, GOLD_2)
    rect(img, 17, 12, 14, 2, GOLD_3)
    # 3 crown spires
    rect(img, 16, 8, 3, 5, GOLD_2)
    rect(img, 16, 8, 2, 3, GOLD_4)
    rect(img, 22, 6, 4, 7, GOLD_2)
    rect(img, 23, 6, 2, 4, GOLD_4)
    rect(img, 29, 8, 3, 5, GOLD_2)
    rect(img, 29, 8, 2, 3, GOLD_3)
    # Center glowing crimson ruby in crown
    rect(img, 22, 12, 4, 4, CRIM_1)
    rect(img, 23, 12, 2, 3, CRIM_3)
    put(img, 23, 12, FIRE_3)
    # Side gold rivets
    put(img, 18, 14, GOLD_4)
    put(img, 29, 14, GOLD_4)

    # 4. High-Craft 3D-Shaded Dark-Fantasy Skull (cranium + cheekbones + jaw)
    # Cranium
    rect(img, 14, 18, 20, 12, BONE_2)
    rect(img, 16, 17, 16, 2, BONE_3)
    rect(img, 15, 19, 5, 8, BONE_3)  # top-left sunlit brow
    rect(img, 30, 19, 4, 10, BONE_1)  # right shadow
    rect(img, 32, 21, 2, 8, BONE_0)
    # Cheekbones flare
    rect(img, 13, 24, 22, 6, BONE_2)
    rect(img, 13, 24, 3, 5, BONE_3)
    rect(img, 32, 24, 3, 5, BONE_1)
    rect(img, 14, 29, 20, 2, BONE_1)
    # Jaw & teeth
    rect(img, 16, 31, 16, 8, BONE_1)
    rect(img, 17, 31, 14, 6, BONE_2)
    rect(img, 17, 31, 3, 5, BONE_3)
    rect(img, 17, 37, 14, 2, BONE_0)
    # Individual pixel teeth gaps
    for tx in (19, 22, 25, 28):
        rect(img, tx, 33, 1, 5, INK)
    # Brow ridge shadow
    rect(img, 15, 22, 18, 1, BONE_1)

    # 5. Deep Eye Sockets with Molten Hellfire-Gold Eyes
    # Left socket
    rect(img, 16, 23, 6, 5, INK)
    rect(img, 17, 24, 4, 3, CRIM_2)
    rect(img, 18, 25, 3, 2, FIRE_2)
    rect(img, 18, 25, 2, 1, FIRE_3)
    # Right socket
    rect(img, 26, 23, 6, 5, INK)
    rect(img, 27, 24, 4, 3, CRIM_2)
    rect(img, 27, 25, 3, 2, FIRE_2)
    rect(img, 28, 25, 2, 1, FIRE_3)
    # Nasal cavity
    rect(img, 23, 28, 2, 3, INK)
    put(img, 22, 30, INK)
    put(img, 25, 30, INK)

    # 6. Subtle golden lucky sparkle top-right
    rect(img, 40, 8, 1, 5, GOLD_4)
    rect(img, 38, 10, 5, 1, GOLD_4)

    return add_outline(img)


def add_gold_frame(img: Image.Image) -> None:
    """Adds our signature Devil's Gamble riveted antique-gold border around a 48x48 icon."""
    w, h = img.size
    for i in range(w):
        put(img, i, 0, INK)
        put(img, i, h - 1, INK)
        put(img, 0, i, INK)
        put(img, w - 1, i, INK)
    for i in range(1, w - 1):
        put(img, i, 1, GOLD_2)
        put(img, i, 2, GOLD_1)
        put(img, i, h - 2, GOLD_0)
        put(img, i, h - 3, GOLD_1)
        put(img, 1, i, GOLD_2)
        put(img, 2, i, GOLD_1)
        put(img, w - 2, i, GOLD_0)
        put(img, w - 3, i, GOLD_1)
    # Top-left bright bevel & corner brass rivets
    for i in range(2, w - 2):
        put(img, i, 1, GOLD_3)
        put(img, 1, i, GOLD_3)
    for rx, ry in [(3, 3), (w - 5, 3), (3, h - 5), (w - 5, h - 5)]:
        rect(img, rx, ry, 2, 2, GOLD_4)
        put(img, rx + 1, ry + 1, GOLD_0)


def main() -> None:
    bg48 = build_bg_48()
    fg48 = build_emblem_48()

    # 1. Main 192x192 Launcher Icon & README preview (4x crisp integer scale)
    full48 = bg48.copy()
    full48.alpha_composite(fg48)
    add_gold_frame(full48)
    main_192 = full48.resize((192, 192), Image.Resampling.NEAREST)
    main_192.save(UI_DIR / "app_icon.png")
    if DOCS_MEDIA.exists():
        main_192.save(DOCS_MEDIA / "devils_gamble_icon_preview.png")

    # 2. Android Adaptive Background (432x432, 9x crisp integer scale)
    bg_432 = bg48.resize((432, 432), Image.Resampling.NEAREST)
    bg_432.save(UI_DIR / "app_icon_adaptive_bg.png")

    # 3. Android Adaptive Foreground (432x432, emblem centered at 288x288 = 66.7% safe zone!)
    fg_288 = fg48.resize((288, 288), Image.Resampling.NEAREST)
    fg_432 = Image.new("RGBA", (432, 432), TRANSP)
    fg_432.alpha_composite(fg_288, (72, 72))
    fg_432.save(UI_DIR / "app_icon_adaptive_fg.png")

    # 4. Android Adaptive Monochrome (432x432, pure white silhouette on transparent)
    mono_432 = Image.new("RGBA", (432, 432), TRANSP)
    src = fg_432.load()
    dst = mono_432.load()
    for y in range(432):
        for x in range(432):
            if src[x, y][3] > 0:
                dst[x, y] = (255, 255, 255, 255)
    mono_432.save(UI_DIR / "app_icon_adaptive_mono.png")

    print("Generated Devil's Gamble 16-bit RPG App Icons (192x192 + 432x432 adaptive FG/BG/Mono).")


if __name__ == "__main__":
    main()
