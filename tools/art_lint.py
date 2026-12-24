#!/usr/bin/env python3
"""SLOTBOUND Art Linter (Phase 2).

Checks PNG sprites under assets/sprites/ for:
1. Missing .import sidecars (would fail to load in Android/PC export).
2. Idle/action sheet frame divisibility (width must be divisible by 4 frames).
3. Category canvas size bounds (reports oversized sprites).
4. Color count warnings (> 12 colors + outline on character sprites).
"""

import os
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES_DIR = ROOT / "assets" / "sprites"

MAX_SIZE_BY_SUBDIR = {
    "items": (32, 32),
    "relics": (32, 32),
    "symbols": (32, 32),
    "events": (48, 48),
    "characters": (48, 48),
}


def count_opaque_colors(img: Image.Image) -> int:
    rgba = img.convert("RGBA")
    colors = set()
    data = rgba.get_flattened_data() if hasattr(rgba, "get_flattened_data") else rgba.getdata()
    for r, g, b, a in data:
        if a > 16:
            colors.add((r, g, b))
    return len(colors)


def main() -> int:
    if not SPRITES_DIR.exists():
        print(f"[ERROR] Sprites dir not found: {SPRITES_DIR}")
        return 1

    errors = []
    warnings = []
    total = 0

    for png in sorted(SPRITES_DIR.rglob("*.png")):
        total += 1
        rel = png.relative_to(ROOT).as_posix()

        # 1. .import sidecar check
        imp = Path(str(png) + ".import")
        if not imp.exists():
            errors.append(f"Missing .import file: {rel}")

        try:
            with Image.open(png) as img:
                w, h = img.size
                parts = png.relative_to(SPRITES_DIR).parts
                subdir = parts[0] if parts else ""

                # 2. Idle / Action sheet divisibility check
                is_sheet = (len(parts) >= 2 and parts[1] in ("idle", "action")) or png.stem.endswith(("_idle", "_action"))
                if is_sheet:
                    if w % 4 != 0:
                        errors.append(f"Sheet width not divisible by 4 frames: {rel} ({w}x{h})")
                elif subdir in MAX_SIZE_BY_SUBDIR:
                    max_w, max_h = MAX_SIZE_BY_SUBDIR[subdir]
                    if w > max_w or h > max_h:
                        warnings.append(f"Oversized {subdir} sprite: {rel} ({w}x{h} > {max_w}x{max_h})")

                # 3. Character color-budget advisory
                if subdir == "characters" and len(parts) == 2:
                    n_cols = count_opaque_colors(img)
                    if n_cols > 18:
                        warnings.append(f"High color count ({n_cols}): {rel}")
        except Exception as exc:
            errors.append(f"Unreadable PNG {rel}: {exc}")

    print(f"=== SLOTBOUND Art Lint: {total} PNGs checked, {len(errors)} errors, {len(warnings)} warnings ===")
    for w in warnings[:15]:
        print(f"  [WARN] {w}")
    if len(warnings) > 15:
        print(f"  ... and {len(warnings) - 15} more warnings")
    for e in errors:
        print(f"  [ERR]  {e}")

    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
