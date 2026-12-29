"""Slice the 3x2 painted Mystery Event NPC sheet (magenta chroma-key) into 6 crisp 44x44
16-bit dark-fantasy PNGs with clean #140F1C pixel outlines.
"""
from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
EVT_DIR = ROOT / "assets" / "sprites" / "events"
SRC = Path(
    r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33\dark_fantasy_event_sprites_3x2_1798539390743.jpg"
)
INK = (20, 15, 28, 255)

NAMES = [
    ["event_gilded_beggar.png", "event_hidden_vault.png", "event_merchant.png"],
    ["event_rest.png", "event_rune_forge.png", "event_treasure.png"],
]


def is_magenta(r: int, g: int, b: int) -> bool:
    return r > 150 and b > 150 and g < 115 and (r - g) > 55 and (b - g) > 55


def clean_cell(crop_im: Image.Image, target: int = 44) -> Image.Image:
    im = crop_im.convert("RGBA")
    W, H = im.size
    px = im.load()
    # Flood-fill magenta background from all edges
    visited = set()
    q = deque()
    for x in range(W):
        for y in (0, H - 1):
            r, g, b, _ = px[x, y]
            if is_magenta(r, g, b):
                q.append((x, y))
                visited.add((x, y))
    for y in range(H):
        for x in (0, W - 1):
            r, g, b, _ = px[x, y]
            if is_magenta(r, g, b) and (x, y) not in visited:
                q.append((x, y))
                visited.add((x, y))
    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in visited:
                r, g, b, _ = px[nx, ny]
                if is_magenta(r, g, b):
                    visited.add((nx, ny))
                    q.append((nx, ny))
    # Despill magenta fringe pixels touching transparency
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a > 0 and (r > 130 and b > 130 and g < 100 and (r - g) > 35 and (b - g) > 35):
                px[x, y] = (0, 0, 0, 0)

    bbox = im.getbbox()
    if bbox is None:
        return Image.new("RGBA", (target, target), (0, 0, 0, 0))
    tight = im.crop(bbox)
    tw, th = tight.size
    inner = target - 4
    scale = min(inner / max(1, tw), inner / max(1, th))
    nw, nh = max(1, int(round(tw * scale))), max(1, int(round(th * scale)))
    resized = tight.resize((nw, nh), Image.Resampling.LANCZOS)
    # Quantize RGB to crisp 32-color 16-bit palette
    alpha = resized.getchannel("A").point(lambda v: 255 if v >= 128 else 0)
    rgb = resized.convert("RGB").quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    rgb.putalpha(alpha)

    canvas = Image.new("RGBA", (target, target), (0, 0, 0, 0))
    ox = (target - nw) // 2
    oy = target - 2 - nh
    canvas.paste(rgb, (ox, oy), rgb)

    # 1px crisp dark #140F1C outline around silhouette
    cpx = canvas.load()
    outline_pts = []
    for y in range(1, target - 1):
        for x in range(1, target - 1):
            if cpx[x, y][3] == 0:
                if any(cpx[nx, ny][3] > 0 for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                    outline_pts.append((x, y))
    for x, y in outline_pts:
        cpx[x, y] = INK
    return canvas


def main() -> None:
    EVT_DIR.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SRC).convert("RGB")
    W, H = sheet.size
    cw, ch = W // 3, H // 2
    for r in range(2):
        for c in range(3):
            cell = sheet.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
            out = clean_cell(cell, 44)
            out.save(EVT_DIR / NAMES[r][c], "PNG")
    print("Sliced and installed 6 painted 44x44 Mystery Event NPC sprites.")


if __name__ == "__main__":
    main()
