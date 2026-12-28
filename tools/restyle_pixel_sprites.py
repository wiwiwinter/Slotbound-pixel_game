"""Unified 16-bit dark-fantasy pixel-art sprite restyle & symbol redraw pipeline for Devil's Gamble.

1. Hand-crafts all 9 24x24 slot symbols + boss skull icon with hue-shifted dark-plum outlines,
   top-left specular highlights, and rich 4-tone ramps.
2. Applies a geometry-preserving 16-bit restyle pass across all items, relics, UI/HUD/gear icons,
   events, hero sheets, and enemy/boss static+idle+action sheets:
   - Strips harsh pure-white outer halos on items/gear/relics
   - Replaces pure-black/white borders with dark plum-ink (#140F1C) outlines
   - Snaps interior pixels to a unified 36-color dark-fantasy master palette (9 hue-shifted ramps)
   - Adds directional top-left highlight (+1 step) and bottom-right shadow (-1 step)
   - Enforces <= 12 opaque colors on character sprites to satisfy tools/art_lint.py with 0 warnings.
"""
from __future__ import annotations

from collections import Counter
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"

INK = (20, 15, 28, 255)  # #140F1C rich dark-plum outline (never harsh #000000)

# Master 16-bit dark-fantasy palette: 9 hue-shifted 4-step ramps (dark -> shadow -> mid -> highlight)
RAMPS: dict[str, list[tuple[int, int, int]]] = {
    "gold":    [(74, 43, 18),  (158, 99, 30),  (230, 168, 50), (255, 240, 156)],
    "steel":   [(38, 43, 61),  (82, 94, 122),  (153, 168, 196),(235, 242, 255)],
    "crimson": [(61, 16, 27),  (140, 30, 48),  (219, 59, 75),  (255, 156, 166)],
    "arcane":  [(36, 17, 61),  (86, 39, 138),  (156, 87, 224), (227, 191, 255)],
    "emerald": [(18, 51, 38),  (36, 110, 74),  (76, 201, 110), (184, 255, 190)],
    "frost":   [(19, 49, 74),  (41, 110, 163), (92, 225, 230), (217, 255, 255)],
    "bone":    [(56, 45, 59),  (122, 107, 120),(201, 191, 194),(250, 242, 235)],
    "wood":    [(41, 23, 18),  (89, 51, 34),   (143, 86, 56),  (201, 140, 94)],
    "ember":   [(69, 24, 18),  (166, 58, 28),  (242, 122, 42), (255, 214, 112)],
}

ALL_PALETTE_ENTRIES: list[tuple[str, int, tuple[int, int, int]]] = []
for _rname, _cols in RAMPS.items():
    for _idx, _rgb in enumerate(_cols):
        ALL_PALETTE_ENTRIES.append((_rname, _idx, _rgb))


def color_dist2(a: tuple[int, int, int], b: tuple[int, int, int]) -> float:
    # Perceptual weighted RGB distance (redmean approximation)
    rm = (a[0] + b[0]) * 0.5
    dr = a[0] - b[0]
    dg = a[1] - b[1]
    db = a[2] - b[2]
    return (2.0 + rm / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - rm) / 256.0) * db * db


def nearest_ramp_entry(rgb: tuple[int, int, int]) -> tuple[str, int]:
    best_r, best_i, best_d = "steel", 1, 1e18
    for rname, idx, prgb in ALL_PALETTE_ENTRIES:
        d = color_dist2(rgb, prgb)
        if d < best_d:
            best_d = d
            best_r = rname
            best_i = idx
    return best_r, best_i


def is_very_dark(rgb: tuple[int, int, int]) -> bool:
    return rgb[0] < 46 and rgb[1] < 42 and rgb[2] < 54


def is_harsh_white(rgb: tuple[int, int, int]) -> bool:
    return rgb[0] > 215 and rgb[1] > 205 and rgb[2] > 190


def draw_from_grid(grid: list[str], legend: dict[str, tuple[int, int, int, int]], path: Path) -> None:
    h = len(grid)
    w = len(grid[0])
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(grid):
        for x, ch in enumerate(row):
            if ch in legend:
                px[x, y] = legend[ch]
    img.save(path, "PNG")


def add_pixel_outline(img: Image.Image, outline_col: tuple[int, int, int, int] = INK) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 24:
                continue
            for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + ox, y + oy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 24:
                    dst[x, y] = outline_col
                    break
    return out


# ---------------------------------------------------------------------------
# 1. Hand-Crafted 16-Bit 24x24 Slot Symbols + 16x16 Boss Skull Icon
# ---------------------------------------------------------------------------

def build_slot_symbols() -> int:
    sym_dir = SPRITES / "symbols"
    L = {
        ".": (0, 0, 0, 0),
        "k": INK,
        # Steel
        "s": (*RAMPS["steel"][0], 255),
        "S": (*RAMPS["steel"][1], 255),
        "m": (*RAMPS["steel"][2], 255),
        "W": (*RAMPS["steel"][3], 255),
        # Gold
        "g": (*RAMPS["gold"][0], 255),
        "G": (*RAMPS["gold"][1], 255),
        "y": (*RAMPS["gold"][2], 255),
        "Y": (*RAMPS["gold"][3], 255),
        # Crimson
        "r": (*RAMPS["crimson"][0], 255),
        "R": (*RAMPS["crimson"][1], 255),
        "c": (*RAMPS["crimson"][2], 255),
        "C": (*RAMPS["crimson"][3], 255),
        # Frost / Diamond
        "f": (*RAMPS["frost"][0], 255),
        "F": (*RAMPS["frost"][1], 255),
        "b": (*RAMPS["frost"][2], 255),
        "B": (*RAMPS["frost"][3], 255),
        # Emerald / Potion
        "e": (*RAMPS["emerald"][0], 255),
        "E": (*RAMPS["emerald"][1], 255),
        "p": (*RAMPS["emerald"][2], 255),
        "P": (*RAMPS["emerald"][3], 255),
        # Arcane / Wild
        "a": (*RAMPS["arcane"][0], 255),
        "A": (*RAMPS["arcane"][1], 255),
        "v": (*RAMPS["arcane"][2], 255),
        "V": (*RAMPS["arcane"][3], 255),
        # Bone / Skull
        "o": (*RAMPS["bone"][0], 255),
        "O": (*RAMPS["bone"][1], 255),
        "n": (*RAMPS["bone"][2], 255),
        "N": (*RAMPS["bone"][3], 255),
        # Wood / Leather
        "w": (*RAMPS["wood"][0], 255),
        "d": (*RAMPS["wood"][1], 255),
        "D": (*RAMPS["wood"][2], 255),
        "l": (*RAMPS["wood"][3], 255),
        # Ember
        "z": (*RAMPS["ember"][1], 255),
        "Z": (*RAMPS["ember"][2], 255),
    }

    symbols: dict[str, list[str]] = {
        "sym_sword.png": [
            "........................",
            "..................kkk...",
            ".................kWWk...",
            "................kWWmk...",
            "...............kWWmSk...",
            "..............kWWmSk....",
            ".............kWWmSk.....",
            "............kWWmSk......",
            "...........kWWmSk.......",
            "..........kWWmSk........",
            ".........kWWmSk.........",
            "....kkk.kWWmSk..........",
            "...kYYykWWmSk...........",
            "....kGyymSk.............",
            ".....kGyyk..............",
            ".....kGkyyk.............",
            "....kDdkGGyk............",
            "...kDdk..kGk............",
            "..kDdk....k.............",
            ".kcck...................",
            ".kRck...................",
            "..kk....................",
            "........................",
            "........................",
        ],
        "sym_shield.png": [
            "........................",
            "....kkkkkkkkkkkkkkkk....",
            "...kYYYYYYYYYYYYYYyk....",
            "...kYGGkkkkkkkkkGGyk....",
            "...kYGkBBbbbbbFFkGyk....",
            "...kYGkBbbbbbFFFkGyk....",
            "...kYGkbbWWWWWFFkGyk....",
            "...kYGkbbWmmmSFFkGyk....",
            "...kYGkbbWmYGSFFkGyk....",
            "...kYGkbbWmGGSFFkGyk....",
            "...kYGkbbWmmmSFFkGyk....",
            "...kYGkbbSSSSSFFkGyk....",
            "....kGkbbbFFFFFFkGk.....",
            "....kGkbbbFFFFFFkGk.....",
            ".....kGkbbFFFFFkGk......",
            "......kGkbFFFFkGk.......",
            ".......kGkFFFkGk........",
            "........kGkFkGk.........",
            ".........kGkkGk.........",
            "..........kGGk..........",
            "...........kk...........",
            "........................",
            "........................",
            "........................",
        ],
        "sym_heart.png": [
            "........................",
            "........................",
            "........................",
            "....kkkkk......kkkkk....",
            "...kCCCCck....kccccck...",
            "..kCCccccck..kccccccRk..",
            ".kCCccccccckkcccccccRRk.",
            ".kCcccccccccccccccccRRk.",
            ".kCccccccccccccccccRRRk.",
            ".kcccccccccccccccccRRRk.",
            ".kccccccccccccccccRRRRk.",
            "..kccccccccccccccRRRRk..",
            "...kccccccccccccRRRRk...",
            "....kccccccccccRRRRk....",
            ".....kccccccccRRRRk.....",
            "......kccccccRRRRk......",
            ".......kccccRRRRk.......",
            "........kccRRRRk........",
            ".........kRRRRk.........",
            "..........kRRk..........",
            "...........kk...........",
            "........................",
            "........................",
            "........................",
        ],
        "sym_lightning.png": [
            "........................",
            "..............kkkkkk....",
            ".............kYYYYyk....",
            "............kYYYYyk.....",
            "...........kYYYyyk......",
            "..........kYYYyyk.......",
            ".........kYYYyyk........",
            "........kYYYyyk.........",
            ".......kYYYYyykkkkkkk...",
            "......kYYYYYYYYYYYYyk...",
            "......kGyyyyYYYYYyyk....",
            ".......kkkkkkYYYyyk.....",
            "............kYYyyk......",
            "...........kYYyyk.......",
            "..........kYYyyk........",
            ".........kYYyyk.........",
            "........kYyyGk..........",
            ".......kYyyGk...........",
            "......kYyyGk............",
            ".....kYyGk..............",
            "....kYGk................",
            "...kGk..................",
            "....k...................",
            "........................",
        ],
        "sym_potion.png": [
            "........................",
            ".........kkkkkk.........",
            "........kllDDdk.........",
            "........kDDdddk.........",
            "........kkkkkkk.........",
            ".........kWmmk..........",
            ".........kWmmk..........",
            "........kWmmmmk.........",
            "......kkWmmmmmSkk.......",
            ".....kWmmPPpppppSk......",
            "....kWmPPppppppEESk.....",
            "...kWmPPppppppppEESk....",
            "...kWmPpppppppppEESk....",
            "...kWmppppppppppEESk....",
            "...kWmppppppppppEESk....",
            "...kWmpppppppppEEESk....",
            "....kWppppppppEEESk.....",
            "....kSmppppppEEEESk.....",
            ".....kSSpEEEEEEEESk.....",
            "......kkEEEEEEEEkk......",
            "........kkkkkkkk........",
            "........................",
            "........................",
            "........................",
        ],
        "sym_gold.png": [
            "........................",
            "........................",
            ".......kkkkkkkkkk.......",
            ".....kkYYYYYYYYyykk.....",
            "....kYYYyyyyyyyyyyGk....",
            "...kYYyyGGGGGGGGyyGGk...",
            "..kYYyGGyyyyYYYYGGyGGk..",
            "..kYyGyyYkkYYkkYyyGyGk..",
            ".kYYyGyyYYYYYYYYyyGyGGk.",
            ".kYyGyyyYYYYYYYYyyyGyGk.",
            ".kYyGyyyYYYYYYYYyyyGyGk.",
            ".kYyGyyyYYyyyyYYyyyGyGk.",
            ".kYyGyyyYYYYYYYYyyyGyGk.",
            ".kYyGyyyyyyyyyyyyyyGyGk.",
            ".kYyGyyyyGGGGGGyyyyGyGk.",
            "..kYyGyyyyyyyyyyyyGyGk..",
            "..kGyGGyyyyyyyyyyGGyGk..",
            "...kGGyyGGGGGGGGyyGGk...",
            "....kGGyyyyyyyyyyGGk....",
            ".....kkGGGGGGGGGGkk.....",
            ".......kkkkkkkkkk.......",
            "........................",
            "........................",
            "........................",
        ],
        "sym_diamond.png": [
            "........................",
            "........................",
            "......kkkkkkkkkkkk......",
            ".....kBBBBbbbbbbFFk.....",
            "....kBBBbbBBBBbbFFFk....",
            "...kBBbbbbBBBBbbbFFFk...",
            "..kBBbbbbbbbbbbbbbFFFk..",
            ".kBBBBbbbbbbbbbbbbFFFFk.",
            ".kbbbbBBBBBBBBbbbbFFFFk.",
            ".kFFbbbbBBBBbbbbFFFFFFk.",
            "..kFFFbbbbbbbbFFFFFFFk..",
            "...kFFFbbbbbbFFFFFFFk...",
            "....kFFFbbbbFFFFFFFk....",
            ".....kFFFbbFFFFFFFk.....",
            "......kFFFFFFFFFFk......",
            ".......kFFFFFFFFk.......",
            "........kFFFFFFk........",
            ".........kFFFFk.........",
            "..........kFFk..........",
            "...........kk...........",
            "........................",
            "........................",
            "........................",
            "........................",
        ],
        "sym_skull.png": [
            "........................",
            "........................",
            "......kkkkkkkkkkkk......",
            "....kkNNNNNNNNnnnnkk....",
            "...kNNNNNNNNnnnnnnnOk...",
            "..kNNNNnnnnnnnnnnnnnOk..",
            "..kNNNnnnnnnnnnnnnnnOk..",
            "..kNNnnnnnnnnnnnnnnnOk..",
            "..kNNnnkkkknnnnkkkknOk..",
            "..kNNnkkkkkknkkkkkknOk..",
            "..kNNnkkckkknkkckkknOk..",
            "..kNNnkkkkkknkkkkkknOk..",
            "..kNNnnkkkknnnnkkkknOk..",
            "...kNnnnnnnkknnnnnnOk...",
            "...kOOnnnnkkkknnnnOOk...",
            "....kkOOnnnnnnnnOOkk....",
            ".....kOnnknknknnnOk.....",
            ".....kOnnknknknnnOk.....",
            ".....kOOnknknknOOOk.....",
            "......kkOOOOOOOOkk......",
            "........kkkkkkkk........",
            "........................",
            "........................",
            "........................",
        ],
        "sym_wild.png": [
            "...........kk...........",
            "..........kYYk..........",
            "..........kYYk..........",
            ".........kYVVyk.........",
            "....kk...kYVVyk...kk....",
            "...kYYk..kYvvYk..kYYk...",
            "....kYyk.kYvvYk.kYyk....",
            ".....kYykYvvvYykYyk.....",
            "......kYvvBBBBvvYk......",
            ".kkkkkYvvBWWWWBvvYkkkkk.",
            "kYYYYYvvBWWWWWWBvvYYYYYk",
            "kYYYYvvvBWWWWWWBvvvYYYYk",
            ".kkkkkYvvBWWWWBvvYkkkkk.",
            "......kYvvBBBBvvYk......",
            ".....kGykYvvvYykGyk.....",
            "....kGyk.kGvvGk.kGyk....",
            "...kGGk..kGvvGk..kGGk...",
            "....kk...kGAAyk...kk....",
            ".........kGAAyk.........",
            "..........kGGk..........",
            "..........kGGk..........",
            "...........kk...........",
            "........................",
            "........................",
        ],
    }

    for fname, grid in symbols.items():
        draw_from_grid(grid, L, sym_dir / fname)

    # Also redraw 16x16 Boss Skull icon (replaces plain rectangle icon_boss_combat.png)
    boss_icon = [
        "....k..kk..k....",
        "...kYkYkkYkYk...",
        "...kYYYYYYYYk...",
        "...kGyyyyyyGk...",
        "..kNNNNnnnnnOk..",
        "..kNNnnnnnnnOk..",
        "..kNnnkknkknOk..",
        "..kNnkckkcknOk..",
        "..kNnnkknkknOk..",
        "...kNnnkknnOk...",
        "...kOOnnnnOOk...",
        "....kOnknknk....",
        "....kOnknknk....",
        ".....kOOOOk.....",
        "......kkkk......",
        "................",
    ]
    draw_from_grid(boss_icon, L, SPRITES / "ui" / "icons" / "icon_boss_combat.png")
    return len(symbols) + 1


# ---------------------------------------------------------------------------
# 2. Unified 16-Bit Pixel-Art Restyle Pass (Items, Relics, UI, Events, Mobs, Heroes)
# ---------------------------------------------------------------------------

def restyle_single_frame(frame: Image.Image, strip_white_halo: bool = False, max_colors: int = 12) -> Image.Image:
    w, h = frame.size
    rgba = frame.convert("RGBA")
    src = rgba.load()

    # Step A: Optionally strip harsh 1px white outer halo touching transparency (used on old gear/item icons)
    if strip_white_halo:
        to_ink: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = src[x, y]
                if a <= 24:
                    continue
                if is_harsh_white((r, g, b)):
                    touches_trans = False
                    for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                        nx, ny = x + ox, y + oy
                        if nx < 0 or nx >= w or ny < 0 or ny >= h or src[nx, ny][3] <= 24:
                            touches_trans = True
                            break
                    if touches_trans:
                        to_ink.append((x, y))
        for x, y in to_ink:
            src[x, y] = INK

    # Step B: Classify outline vs interior and map interior pixels to master palette ramps
    mapped: dict[tuple[int, int], tuple[str, int]] = {}
    is_outline: set[tuple[int, int]] = set()

    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a <= 24:
                continue
            touches_trans = False
            for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                nx, ny = x + ox, y + oy
                if nx < 0 or nx >= w or ny < 0 or ny >= h or src[nx, ny][3] <= 24:
                    touches_trans = True
                    break
            if is_very_dark((r, g, b)) and touches_trans:
                is_outline.add((x, y))
            else:
                mapped[(x, y)] = nearest_ramp_entry((r, g, b))

    # Step C: Apply 16-bit directional top-left highlight (+1) & bottom-right core shadow (-1)
    # Only shade interior pixels that sit inside a region of the same ramp (preserves tiny 1px eyes/details!)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dst = out.load()

    for (x, y) in is_outline:
        dst[x, y] = INK

    for (x, y), (rname, idx) in mapped.items():
        same_neighbors = 0
        for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            nb = mapped.get((x + ox, y + oy))
            if nb is not None and nb[0] == rname:
                same_neighbors += 1

        new_idx = idx
        if same_neighbors >= 2:
            top_edge = (x, y - 1) not in mapped
            left_edge = (x - 1, y) not in mapped
            bot_edge = (x, y + 1) not in mapped
            right_edge = (x + 1, y) not in mapped
            if (top_edge or left_edge) and not (bot_edge or right_edge):
                new_idx = min(3, idx + 1)
            elif (bot_edge or right_edge) and not (top_edge or left_edge):
                new_idx = max(0, idx - 1)

        rgb = RAMPS[rname][new_idx]
        dst[x, y] = (rgb[0], rgb[1], rgb[2], 255)

    # Step D: Enforce max_colors budget (keeps character sprites strictly <= 12 opaque colors for art_lint)
    if max_colors > 0:
        counts: Counter[tuple[int, int, int]] = Counter()
        for y in range(h):
            for x in range(w):
                r, g, b, a = dst[x, y]
                if a > 16:
                    counts[(r, g, b)] += 1
        if len(counts) > max_colors:
            kept = [c for c, _ in counts.most_common(max_colors)]
            kept_set = set(kept)
            for y in range(h):
                for x in range(w):
                    r, g, b, a = dst[x, y]
                    if a > 16 and (r, g, b) not in kept_set:
                        best = min(kept, key=lambda kc: color_dist2((r, g, b), kc))
                        dst[x, y] = (best[0], best[1], best[2], a)

    return out


def restyle_file(path: Path, strip_white_halo: bool = False, frames: int = 1, max_colors: int = 12) -> None:
    img = Image.open(path).convert("RGBA")
    if frames <= 1:
        res = restyle_single_frame(img, strip_white_halo=strip_white_halo, max_colors=max_colors)
        res.save(path, "PNG")
        return

    fw = img.width // frames
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for i in range(frames):
        sub = img.crop((i * fw, 0, (i + 1) * fw, img.height))
        # Use max_colors=0 per frame, then enforce globally across all 4 frames
        re_sub = restyle_single_frame(sub, strip_white_halo=strip_white_halo, max_colors=0)
        out.paste(re_sub, (i * fw, 0))

    if max_colors > 0:
        dst = out.load()
        counts: Counter[tuple[int, int, int]] = Counter()
        for y in range(out.height):
            for x in range(out.width):
                r, g, b, a = dst[x, y]
                if a > 16:
                    counts[(r, g, b)] += 1
        if len(counts) > max_colors:
            kept = [c for c, _ in counts.most_common(max_colors)]
            kept_set = set(kept)
            for y in range(out.height):
                for x in range(out.width):
                    r, g, b, a = dst[x, y]
                    if a > 16 and (r, g, b) not in kept_set:
                        best = min(kept, key=lambda kc: color_dist2((r, g, b), kc))
                        dst[x, y] = (best[0], best[1], best[2], a)
    out.save(path, "PNG")


def main() -> None:
    stats: dict[str, int] = {}

    # 1. Hand-crafted 9 slot symbols + boss icon
    stats["symbols_and_boss_icon"] = build_slot_symbols()

    # 2. Items (35) & Relics (15) - strip white halos + unified 16-bit palette & shading
    items_n = 0
    for p in sorted((SPRITES / "items").glob("*.png")):
        restyle_file(p, strip_white_halo=True, frames=1, max_colors=12)
        items_n += 1
    stats["items"] = items_n

    relics_n = 0
    for p in sorted((SPRITES / "relics").glob("*.png")):
        restyle_file(p, strip_white_halo=True, frames=1, max_colors=12)
        relics_n += 1
    stats["relics"] = relics_n

    # 3. UI & HUD icons (gear_*, icon_*, lever_handle, skull_crest) + map icons (skip app_icon* and icon_boss_combat)
    ui_n = 0
    for p in sorted((SPRITES / "ui").glob("*.png")):
        if p.name.startswith("app_icon"):
            continue
        restyle_file(p, strip_white_halo=True, frames=1, max_colors=12)
        ui_n += 1
    for p in sorted((SPRITES / "ui" / "icons").glob("*.png")):
        if p.name == "icon_boss_combat.png":
            continue
        restyle_file(p, strip_white_halo=True, frames=1, max_colors=12)
        ui_n += 1
    stats["ui_and_map_icons"] = ui_n

    # 4. Mystery & Event sprites (12)
    ev_n = 0
    for p in sorted((SPRITES / "events").glob("*.png")):
        restyle_file(p, strip_white_halo=False, frames=1, max_colors=12)
        ev_n += 1
    stats["events"] = ev_n

    # 5. Heroes (5 idle sheets) & Enemies/Bosses (static + idle + action sheets)
    char_static_n = 0
    for p in sorted((SPRITES / "characters").glob("*.png")):
        restyle_file(p, strip_white_halo=False, frames=1, max_colors=12)
        char_static_n += 1
    stats["characters_static"] = char_static_n

    char_sheets_n = 0
    for sub in ["classes", "idle", "action"]:
        for p in sorted((SPRITES / "characters" / sub).glob("*.png")):
            restyle_file(p, strip_white_halo=False, frames=4, max_colors=12)
            char_sheets_n += 1
    stats["character_4frame_sheets"] = char_sheets_n

    total = sum(stats.values())
    print(f"Restyled {total} sprite assets into unified 16-bit dark-fantasy pixel art:")
    for k, v in stats.items():
        print(f"  - {k}: {v}")


if __name__ == "__main__":
    main()
