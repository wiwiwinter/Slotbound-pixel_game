"""Slice and 16-bit quantize the Phase 5 painted Main Menu archway and 4 painted dungeon
arenas (Sunken Crypt, Sanctuary Rest, Treasure Shop, Frost Citadel) to exact engine sizes.
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ENV_DIR = ROOT / "assets" / "sprites" / "environment"
ART_DIR = Path(r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33")

ARCHWAY_SRC = ART_DIR / "scratch_phase5_main_menu_archway_1798534603841.jpg"
ARENAS_SRC = ART_DIR / "phase5_arenas_grid_1798534611588.jpg"


def quantize_16bit(im: Image.Image, colors: int = 48) -> Image.Image:
    rgb = im.convert("RGB")
    return rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")


def main() -> None:
    # 1. Painted Main Menu Gothic Archway -> 180x320
    arch = Image.open(ARCHWAY_SRC).convert("RGB").resize((180, 320), Image.Resampling.LANCZOS)
    quantize_16bit(arch, 48).save(ENV_DIR / "main_menu_banner_bg.png", "PNG")

    # 2. Slice 2x2 Arenas Grid -> 348x180 each (with 4px seam trim)
    grid = Image.open(ARENAS_SRC).convert("RGB")
    gw, gh = grid.size
    hw, hh = gw // 2, gh // 2
    pad = 4
    panels = {
        "crypt_arena_bg.png": grid.crop((pad, pad, hw - pad, hh - pad)),
        "sanctuary_rest_bg.png": grid.crop((hw + pad, pad, gw - pad, hh - pad)),
        "treasure_shop_bg.png": grid.crop((pad, hh + pad, hw - pad, gh - pad)),
        "bg_parallax_f3.png": grid.crop((hw + pad, hh + pad, gw - pad, gh - pad)),
    }
    for fname, crop_im in panels.items():
        out = quantize_16bit(crop_im.resize((348, 180), Image.Resampling.LANCZOS), 48)
        out.save(ENV_DIR / fname, "PNG")
    # Also refresh Floor 2 parallax backdrop to match Sunken Crypt
    quantize_16bit(panels["crypt_arena_bg.png"].resize((348, 180), Image.Resampling.LANCZOS), 48).save(
        ENV_DIR / "bg_parallax_f2.png", "PNG"
    )
    print("Installed Phase 5 painted Main Menu archway and 4 painted dungeon arenas.")


if __name__ == "__main__":
    main()
