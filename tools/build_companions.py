#!/usr/bin/env python3
"""Generate 3 high-craft 24x24 16-bit dark-fantasy Camp Companion sprites.

Outputs (nearest-neighbor pixel art, 100% transparent background, canonical
#140F1C 1px dark outlines, allies facing RIGHT per AGENTS.md):
  - assets/sprites/characters/companions/comp_ember_imp.png
  - assets/sprites/characters/companions/comp_shield_squire.png
  - assets/sprites/characters/companions/comp_treasure_hound.png
"""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "assets" / "sprites" / "characters" / "companions"
OUT_DIR.mkdir(parents=True, exist_ok=True)

INK = (20, 15, 28, 255)
TRANSP = (0, 0, 0, 0)


def render_grid(grid: list[str], palette: dict[str, tuple[int, int, int, int]]) -> Image.Image:
    """Render a 24x24 ASCII pixel grid and apply a closed 1px #140F1C outline."""
    assert len(grid) == 24, f"Expected 24 rows, got {len(grid)}"
    img = Image.new("RGBA", (24, 24), TRANSP)
    px = img.load()
    for y, row in enumerate(grid):
        assert len(row) == 24, f"Row {y} expected length 24, got {len(row)}"
        for x, ch in enumerate(row):
            if ch == ".":
                continue
            if ch not in palette:
                raise KeyError(f"Unknown palette symbol {ch!r} at ({x}, {y})")
            px[x, y] = palette[ch]
    return add_canonical_outline(img)


def add_canonical_outline(img: Image.Image) -> Image.Image:
    """Add a closed 1px canonical #140F1C outer outline around all opaque pixels."""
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


def build_ember_imp() -> None:
    """Cute menacing dark-fantasy fire imp with curved horns, molten wings & ember tail (RIGHT)."""
    palette = {
        "k": INK,
        "d": (52, 36, 56, 255),      # dark charcoal wing rib / brow
        "r": (110, 24, 42, 255),     # deep crimson shadow
        "R": (184, 41, 58, 255),     # rich demon crimson
        "p": (232, 84, 78, 255),     # warm crimson highlight
        "h": (82, 68, 94, 255),      # obsidian-bone horn shadow
        "H": (158, 144, 164, 255),   # horn midtone
        "b": (232, 222, 200, 255),   # bone horn tip / fang / claws
        "f": (196, 60, 24, 255),     # deep ember orange
        "F": (244, 140, 36, 255),    # molten orange glow
        "y": (255, 224, 92, 255),    # bright flame yellow
        "Y": (255, 250, 214, 255),   # white-hot flame core / eye glint
    }
    grid = [
        "........................",
        "........................",
        ".........b......b.......",
        "........hH.....hH.......",
        "....d...hH....hH........",
        "...dFd...RppRppR........",
        "..dFyFd.rRpRRppRR.......",
        "..fFyyFdRpRRRRppR.......",
        "...fFyFdRRRddRddR.......",
        "...ffFfdRRRRYRRYR.......",
        "....dfFdRRRRRRRRR.......",
        ".....dFd.rRRRRbR........",
        "..y......rRRRRr....y....",
        ".yYf....rRppRRpR..fYf...",
        ".fFf....rRppRRpRR.fF....",
        "..f.....rRrrRRrRRbb.....",
        "..r......rrRRRRr........",
        "..r......rRRRRRr........",
        "...r....rrRRrRR.........",
        "....rrrrr.rR.rR.........",
        "..........rR.rR.........",
        ".........hbh.hbh........",
        "........................",
        "........................",
    ]
    img = render_grid(grid, palette)
    img.save(OUT_DIR / "comp_ember_imp.png")


def build_shield_squire() -> None:
    """Compact armored knight squire with antique-gold kite shield & plumed iron helm (RIGHT)."""
    palette = {
        "k": INK,
        "v": (30, 24, 40, 255),      # visor slit shadow
        "s": (62, 70, 94, 255),      # deep iron shadow
        "S": (108, 120, 146, 255),   # mid iron plate
        "l": (164, 178, 202, 255),   # light steel bevel
        "L": (228, 236, 250, 255),   # bright steel specular
        "g": (116, 64, 18, 255),     # antique bronze-gold shadow
        "G": (184, 116, 30, 255),    # antique gold midtone
        "a": (232, 174, 52, 255),    # gleaming gold
        "A": (255, 222, 108, 255),   # bright gold highlight
        "w": (255, 250, 210, 255),   # white-gold specular glint
        "c": (110, 22, 38, 255),     # dark crimson cape / crest
        "C": (184, 40, 56, 255),     # rich crimson plume / emblem
        "r": (232, 84, 78, 255),     # bright crimson highlight
    }
    grid = [
        "........................",
        "........................",
        ".......rCr..............",
        ".....crCCCr.............",
        "....cCC..aG.............",
        "....c...lLLlS...........",
        ".......lLlllSS..........",
        "......sSllSSSSs.........",
        "......sSGaaGGGs.........",
        "......sSsvvvvvs.........",
        "......sSSsvvSSs.wAAaaG..",
        ".......sSSSSSs.AAaaaaGG.",
        ".....c.sGaaGs..AaaCCaaG.",
        "....cCslLllSSs.AaCCCCaG.",
        "....cCsSllSSSs.AaCaACaG.",
        "...cCCsSSSSSSs.AaCCCCaG.",
        "...cCs.sGaaGs..GaaCCaaG.",
        "...cc..sSSSSs..GaaaaaaG.",
        ".......sSssSs...GaaaaG..",
        ".......sS..sS....GaaG...",
        "......sSl..sSl....Gg....",
        "......ssS..ssS..........",
        "........................",
        "........................",
    ]
    img = render_grid(grid, palette)
    img.save(OUT_DIR / "comp_shield_squire.png")


def build_treasure_hound() -> None:
    """Loyal dark-fantasy hound with red-and-gold bandana collar & gold coin pouch (RIGHT)."""
    palette = {
        "k": INK,
        "n": (28, 20, 36, 255),      # nose / eye outline
        "f": (60, 43, 50, 255),      # deep shadow fur
        "F": (104, 74, 70, 255),     # warm dark-fantasy hound coat
        "t": (166, 123, 91, 255),    # warm tan muzzle / chest / paws
        "T": (216, 176, 132, 255),   # cream-tan highlight
        "c": (124, 26, 40, 255),     # dark crimson bandana
        "C": (200, 46, 58, 255),     # bright red bandana
        "r": (236, 92, 84, 255),     # bandana highlight
        "g": (120, 68, 24, 255),     # leather pouch / dark gold
        "G": (194, 126, 36, 255),    # antique gold pouch / trim
        "a": (240, 188, 62, 255),    # gleaming gold coins
        "A": (255, 240, 152, 255),   # coin specular / eye glint
        "e": (255, 212, 82, 255),    # loyal amber eye
    }
    grid = [
        "........................",
        "........................",
        "........................",
        "........................",
        ".............f..f.......",
        ".............Ff.Ff......",
        ".............FFfFF......",
        ".............FFFFFt.....",
        "........aA...FFnFFtt....",
        ".......GaaG..FFeFFttt...",
        ".......gGGg..FFtFFtttn..",
        "..f....gGGg..rCrrttttn..",
        "..Ff..fGGGGffCCrCttTt...",
        "..fFffFFggFFFcCCCat.....",
        "...fFFFFggFFFFcCaa......",
        "....FFFFggFFFFtcCc......",
        "....fFFFttFFFFt.c.......",
        "....fFFttttFFFt.........",
        "....fFF....fFF..........",
        "....fF.....fF...........",
        "....fF.....fF...........",
        "....tT.....tT...........",
        "........................",
        "........................",
    ]
    img = render_grid(grid, palette)
    img.save(OUT_DIR / "comp_treasure_hound.png")


def main() -> None:
    build_ember_imp()
    build_shield_squire()
    build_treasure_hound()
    print(f"Generated 3 companion sprites in {OUT_DIR}")


if __name__ == "__main__":
    main()
