"""Generate a 100% clean, zero-eraser-scar, blank modular 16-bit dark-fantasy pixel-art
UI kit matching the Devil's Gamble antique-bronze & weathered-iron palette.

Every asset is drawn procedurally on an exact pixel grid with true RGBA alpha, symmetric
9-slice corners, antique brass rivets, and ZERO baked-in text, icons, or AI-mockup ghosts.
"""
from __future__ import annotations

from collections import deque
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"

# Devil's Gamble 16-bit dark-fantasy palette (matches painted arenas, heroes & mobs)
INK        = (20, 15, 28, 255)      # Deep plum-black outer ink outline
IRON_DARK  = (34, 28, 38, 255)      # Recessed interior dark iron
IRON_MID   = (54, 46, 58, 255)      # Main iron body plate
IRON_HI    = (78, 69, 82, 255)      # Top bevel steel highlight
IRON_SHAD  = (24, 19, 28, 255)      # Bottom bevel iron shadow

BRASS_OUT  = (62, 42, 20, 255)      # Dark bronze trim edge
BRASS_DARK = (112, 78, 34, 255)     # Antique bronze shadow
BRASS_MID  = (166, 122, 54, 255)    # Primary antique brass
BRASS_HI   = (218, 174, 86, 255)    # Top specular brass bevel
BRASS_GLINT= (255, 232, 152, 255)   # Corner rivet specular dot

GOLD_DARK  = (146, 86, 18, 255)     # Spin button deep amber
GOLD_MID   = (214, 146, 36, 255)    # Spin button main gold
GOLD_HI    = (248, 206, 88, 255)    # Spin button top highlight
GOLD_SPEC  = (255, 244, 186, 255)   # Spin button specular rim

WOOD_DARK  = (38, 26, 22, 255)      # Carved dark-oak shadow
WOOD_MID   = (62, 44, 34, 255)      # Carved dark-oak plank
WOOD_HI    = (88, 64, 48, 255)      # Carved dark-oak top grain


def px_rect(px, W: int, H: int, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)):
            px[x, y] = col


def draw_rivet(px, W: int, H: int, x: int, y: int) -> None:
    """Crisp 4x4 antique brass pixel rivet."""
    px_rect(px, W, H, x, y, x + 4, y + 4, INK)
    px_rect(px, W, H, x + 1, y + 1, x + 3, y + 3, BRASS_MID)
    if 0 <= x + 1 < W and 0 <= y + 1 < H:
        px[x + 1, y + 1] = BRASS_GLINT
    if 0 <= x + 2 < W and 0 <= y + 2 < H:
        px[x + 2, y + 2] = BRASS_DARK


def draw_brass_plate_frame(W: int, H: int, corner: int = 8, inner_bg=IRON_MID, top_hi=IRON_HI, bot_sh=IRON_SHAD,
                           with_rivets: bool = True, hollow_center: bool = False) -> Image.Image:
    """Symmetric 9-slice weathered iron plate with antique-brass bevel border & corner rivets."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    # 1. Outer crisp ink outline (1px chamfered corners for organic RPG silhouette)
    px_rect(px, W, H, 1, 0, W - 1, H, INK)
    px_rect(px, W, H, 0, 1, W, H - 1, INK)

    # 2. Antique brass outer frame (4px thick)
    px_rect(px, W, H, 1, 1, W - 1, H - 1, BRASS_MID)
    # Top/left brass highlight bevel
    px_rect(px, W, H, 1, 1, W - 1, 2, BRASS_HI)
    px_rect(px, W, H, 1, 1, 2, H - 1, BRASS_HI)
    # Bottom/right brass shadow bevel
    px_rect(px, W, H, 1, H - 2, W - 1, H - 1, BRASS_DARK)
    px_rect(px, W, H, W - 2, 1, W - 1, H - 1, BRASS_DARK)

    # 3. Inner dark ink seam separating brass border from recessed iron plate
    px_rect(px, W, H, 4, 4, W - 4, H - 4, INK)

    # 4. Recessed inner plate (or transparent cutout for arena overlay!)
    if hollow_center:
        px_rect(px, W, H, 5, 5, W - 5, H - 5, (0, 0, 0, 0))
    else:
        px_rect(px, W, H, 5, 5, W - 5, H - 5, inner_bg)
        # Subtle inner top/bottom bevel lines
        px_rect(px, W, H, 5, 5, W - 5, 6, top_hi)
        px_rect(px, W, H, 5, H - 6, W - 5, H - 5, bot_sh)
        # Subtle pixel dither seam across middle so iron feels forged, not flat
        for y in range(7, H - 7, 4):
            for x in range(7, W - 7, 8):
                px[x, y] = (inner_bg[0] - 4, inner_bg[1] - 3, inner_bg[2] - 4, 255)

    # 5. Reinforced brass corner brackets (L-caps) + crisp 4x4 rivets
    if with_rivets:
        for cx, cy in [(1, 1), (W - corner - 1, 1), (1, H - corner - 1), (W - corner - 1, H - corner - 1)]:
            px_rect(px, W, H, cx, cy, cx + corner, cy + corner, BRASS_OUT)
            px_rect(px, W, H, cx + 1, cy + 1, cx + corner - 1, cy + corner - 1, BRASS_MID)
        px_rect(px, W, H, 2, 2, corner - 1, 3, BRASS_GLINT)
        px_rect(px, W, H, W - corner + 1, 2, W - 2, 3, BRASS_GLINT)
        draw_rivet(px, W, H, 3, 3)
        draw_rivet(px, W, H, W - 7, 3)
        draw_rivet(px, W, H, 3, H - 7)
        draw_rivet(px, W, H, W - 7, H - 7)

    # Crisp chamfered corner transparency
    px[0, 0] = (0, 0, 0, 0)
    px[W - 1, 0] = (0, 0, 0, 0)
    px[0, H - 1] = (0, 0, 0, 0)
    px[W - 1, H - 1] = (0, 0, 0, 0)
    return im


def draw_button_plate(W: int, H: int, out_c, hi_c, mid_c, dark_c, spec_c, pad_y: int = 0) -> Image.Image:
    """Clean 9-slice sculpted beveled arcade button plate with optional transparent vertical
    hitbox padding (Balatro-style sleek 26-32px visual key inside a 44px mobile touch target!)."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    y0 = pad_y
    y1 = H - pad_y
    px_rect(px, W, H, 1, y0, W - 1, y1, INK)
    px_rect(px, W, H, 0, y0 + 1, W, y1 - 1, INK)
    # Outer metallic rim
    px_rect(px, W, H, 1, y0 + 1, W - 1, y1 - 1, out_c)
    # Lower 3D thickness lip (3px)
    px_rect(px, W, H, 2, y0 + 2, W - 2, y1 - 2, dark_c)
    # Main face
    px_rect(px, W, H, 2, y0 + 2, W - 2, y1 - 4, mid_c)
    # Top bevel highlight + specular center glint
    px_rect(px, W, H, 2, y0 + 2, W - 2, y0 + 4, hi_c)
    px_rect(px, W, H, 4, y0 + 2, W - 4, y0 + 3, spec_c)
    # Side bevel highlights/shadows
    px_rect(px, W, H, 2, y0 + 3, 3, y1 - 4, hi_c)
    px_rect(px, W, H, W - 3, y0 + 3, W - 2, y1 - 4, dark_c)
    # Inner bottom edge crisp shadow
    px_rect(px, W, H, 2, y1 - 5, W - 2, y1 - 4, dark_c)
    # Corner rivets
    for rx, ry in [(3, y0 + 3), (W - 5, y0 + 3)]:
        px_rect(px, W, H, rx, ry, rx + 2, ry + 2, spec_c)
    px[0, y0] = px[W - 1, y0] = px[0, y1 - 1] = px[W - 1, y1 - 1] = (0, 0, 0, 0)
    return im


def draw_hold_padlock() -> Image.Image:
    """Crisp 14x14 antique-brass pixel padlock for held reels (replaces wide orange banner!)."""
    W, H = 14, 14
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    # Shackle (top arch)
    px_rect(px, W, H, 4, 1, 10, 6, INK)
    px_rect(px, W, H, 5, 2, 9, 6, BRASS_HI)
    px_rect(px, W, H, 6, 3, 8, 6, (0, 0, 0, 0))
    # Lock body
    px_rect(px, W, H, 2, 5, 12, 13, INK)
    px_rect(px, W, H, 3, 6, 11, 12, GOLD_MID)
    px_rect(px, W, H, 3, 6, 11, 7, GOLD_HI)
    px_rect(px, W, H, 3, 11, 11, 12, GOLD_DARK)
    # Keyhole
    px_rect(px, W, H, 6, 8, 8, 11, INK)
    px[4, 7] = GOLD_SPEC
    return im


def draw_wood_ribbon(W: int, H: int) -> Image.Image:
    """Clean blank carved dark-oak bar with antique brass end-caps."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    px_rect(px, W, H, 1, 0, W - 1, H, INK)
    px_rect(px, W, H, 0, 1, W, H - 1, INK)
    # Brass top & bottom trim rails
    px_rect(px, W, H, 1, 1, W - 1, H - 1, BRASS_DARK)
    px_rect(px, W, H, 1, 1, W - 1, 2, BRASS_HI)
    px_rect(px, W, H, 1, 2, W - 1, 3, BRASS_MID)
    px_rect(px, W, H, 1, H - 2, W - 1, H - 1, BRASS_OUT)
    # Dark-oak recessed interior
    px_rect(px, W, H, 6, 3, W - 6, H - 3, INK)
    px_rect(px, W, H, 7, 4, W - 7, H - 4, WOOD_MID)
    px_rect(px, W, H, 7, 4, W - 7, 6, WOOD_HI)
    px_rect(px, W, H, 7, H - 6, W - 7, H - 4, WOOD_DARK)
    # Subtle wood grain streaks
    for y in range(7, H - 6, 4):
        for x in range(10, W - 10, 14):
            px_rect(px, W, H, x, y, min(W - 8, x + 7), y + 1, WOOD_DARK)
    # Sculpted brass end-caps
    for ex in (1, W - 8):
        px_rect(px, W, H, ex, 1, ex + 7, H - 1, BRASS_MID)
        px_rect(px, W, H, ex + 1, 1, ex + 6, 2, BRASS_HI)
        draw_rivet(px, W, H, ex + 2, H // 2 - 2)
    px[0, 0] = px[W - 1, 0] = px[0, H - 1] = px[W - 1, H - 1] = (0, 0, 0, 0)
    return im


def clean_medallion_corners() -> None:
    """Ensure all 5 octagonal Hero Class Medallions have 100% transparent corners (zero black box!)."""
    for med_path in KIT_DIR.glob("medallion_*.png"):
        im = Image.open(med_path).convert("RGBA")
        W, H = im.size
        px = im.load()
        visited = set()
        q = deque()
        for sx in range(W):
            for sy in (0, H - 1):
                r, g, b, a = px[sx, sy]
                if a > 0 and max(r, g, b) < 62:
                    q.append((sx, sy))
                    visited.add((sx, sy))
        for sy in range(H):
            for sx in (0, W - 1):
                r, g, b, a = px[sx, sy]
                if a > 0 and max(r, g, b) < 62 and (sx, sy) not in visited:
                    q.append((sx, sy))
                    visited.add((sx, sy))
        while q:
            cx, cy = q.popleft()
            px[cx, cy] = (0, 0, 0, 0)
            for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in visited:
                    r, g, b, a = px[nx, ny]
                    if a > 0 and max(r, g, b) < 58:
                        visited.add((nx, ny))
                        q.append((nx, ny))
        im.save(med_path, "PNG")


def build_all() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Clean blank 9-slice Top HUD bar (64x48 -> stretches crisply to any width)
    draw_brass_plate_frame(64, 48, corner=8, inner_bg=IRON_MID, top_hi=IRON_HI, bot_sh=IRON_SHAD).save(
        KIT_DIR / "top_hud_bar.png", "PNG"
    )

    # 2. Clean blank 9-slice Wood Ribbon bar (64x28)
    draw_wood_ribbon(64, 28).save(KIT_DIR / "wood_ribbon_bar.png", "PNG")

    # 3. Clean blank 9-slice Arena Bronze Frame (64x64 hollow transparent center!)
    draw_brass_plate_frame(64, 64, corner=9, hollow_center=True, with_rivets=True).save(
        KIT_DIR / "arena_bronze_frame.png", "PNG"
    )

    # 4. Clean blank 9-slice Slot Machine Chassis (64x64 weathered iron + sleek 6px brass corner trim so rivets never clip text!)
    draw_brass_plate_frame(64, 64, corner=6, inner_bg=IRON_DARK, top_hi=IRON_MID, bot_sh=INK, with_rivets=False).save(
        KIT_DIR / "slot_cabinet_chassis.png", "PNG"
    )

    # 5. Clean blank 9-slice Equipment Dock Rail (64x48)
    draw_brass_plate_frame(64, 48, corner=8, inner_bg=IRON_DARK, top_hi=IRON_MID, bot_sh=INK).save(
        KIT_DIR / "equip_dock_bar.png", "PNG"
    )

    # 6. Sleek Arcade Control-Deck Keys (32px brass Spin + 26px dark-iron Bet/Reroll/Nudge inside 44px transparent hitboxes!)
    draw_button_plate(44, 44, BRASS_OUT, GOLD_HI, GOLD_MID, GOLD_DARK, GOLD_SPEC, pad_y=6).save(
        KIT_DIR / "btn_deck_spin.png", "PNG"
    )
    iron_btn = draw_button_plate(
        44, 44, BRASS_DARK, (108, 100, 114, 255), (72, 66, 78, 255), (42, 37, 48, 255), (156, 148, 162, 255), pad_y=9
    )
    iron_btn.save(KIT_DIR / "btn_deck_bet.png", "PNG")
    iron_btn.save(KIT_DIR / "btn_deck_reroll.png", "PNG")
    iron_btn.save(KIT_DIR / "btn_deck_nudge.png", "PNG")

    # 7. Crisp 14x14 antique-brass Hold padlock icon
    draw_hold_padlock().save(KIT_DIR / "icon_hold_lock.png", "PNG")

    # 8. Clean octagonal Hero Class Medallions (transparent corners)
    clean_medallion_corners()

    print("Built 100% clean blank modular 9-slice UI kit (zero black boxes, zero mockup ghosts).")


if __name__ == "__main__":
    build_all()
