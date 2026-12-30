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
FRAMES_DIR = ROOT / "assets" / "sprites" / "ui" / "frames"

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

# Gem & Bone accents for ornate HP crests and sculpted RPG buttons
EMERALD_DARK = (18, 76, 44, 255)
EMERALD_MID  = (42, 168, 88, 255)
EMERALD_HI   = (108, 236, 144, 255)
EMERALD_SPEC = (224, 255, 228, 255)

RUBY_DARK    = (112, 16, 28, 255)
RUBY_MID     = (204, 38, 52, 255)
RUBY_HI      = (248, 102, 108, 255)
RUBY_SPEC    = (255, 214, 214, 255)

CYAN_DARK    = (20, 74, 98, 255)
CYAN_MID     = (44, 158, 196, 255)
CYAN_HI      = (118, 228, 248, 255)
CYAN_SPEC    = (232, 252, 255, 255)

BONE_DARK    = (114, 100, 106, 255)
BONE_MID     = (184, 172, 166, 255)
BONE_HI      = (228, 218, 210, 255)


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


def draw_hp_crest_player() -> Image.Image:
    """24x22 heroic forged iron-and-gold knight shield/crest with glowing emerald gem."""
    W, H = 24, 22
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    def set_sym(x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = col
        mx = W - 1 - x
        if 0 <= mx < W and 0 <= y < H:
            px[mx, y] = col

    # Shield silhouette half-widths (y -> x_min inclusive, mirrored across center x=11/12)
    rows = {
        0:  (9, 11),
        1:  (2, 5),   # Top winged shoulder tips + crown center
        2:  (1, 11),
        3:  (1, 11),
        4:  (2, 11),
        5:  (2, 11),
        6:  (3, 11),
        7:  (3, 11),
        8:  (3, 11),
        9:  (3, 11),
        10: (3, 11),
        11: (4, 11),
        12: (4, 11),
        13: (5, 11),
        14: (5, 11),
        15: (6, 11),
        16: (7, 11),
        17: (8, 11),
        18: (9, 11),
        19: (10, 11),
        20: (11, 11),
    }
    # Fill base ink silhouette
    for y, (x0, x1) in rows.items():
        for x in range(x0, x1 + 1):
            set_sym(x, y, INK)
    # Crown peak at y=1
    for x in range(8, 12):
        set_sym(x, 1, INK)

    # Gold/brass outer crest rim
    rim_rows = {
        1:  (9, 11),
        2:  (2, 5),
        3:  (2, 11),
        4:  (3, 11),
        5:  (3, 11),
        6:  (4, 11),
        7:  (4, 11),
        8:  (4, 11),
        9:  (4, 11),
        10: (4, 11),
        11: (5, 11),
        12: (5, 11),
        13: (6, 11),
        14: (6, 11),
        15: (7, 11),
        16: (8, 11),
        17: (9, 11),
        18: (10, 11),
        19: (11, 11),
    }
    for y, (x0, x1) in rim_rows.items():
        for x in range(x0, x1 + 1):
            c = BRASS_HI if y <= 4 else (BRASS_MID if y <= 14 else BRASS_DARK)
            set_sym(x, y, c)
    # Winged shoulder glints & crown highlight
    set_sym(2, 2, BRASS_GLINT)
    set_sym(3, 2, BRASS_HI)
    set_sym(10, 1, BRASS_GLINT)
    set_sym(11, 1, GOLD_SPEC)
    for x in range(4, 12):
        set_sym(x, 3, BRASS_HI)
    # Right side shading for 3D light from top-left
    for y in range(6, 19):
        x0 = rim_rows[y][0]
        rx = W - 1 - x0
        if 0 <= rx < W:
            px[rx, y] = BRASS_DARK

    # Recessed dark-iron inner shield plate
    inner_rows = {
        5:  (5, 11),
        6:  (6, 11),
        7:  (6, 11),
        8:  (6, 11),
        9:  (6, 11),
        10: (6, 11),
        11: (7, 11),
        12: (7, 11),
        13: (8, 11),
        14: (8, 11),
        15: (9, 11),
        16: (10, 11),
    }
    for y, (x0, x1) in inner_rows.items():
        for x in range(x0, x1 + 1):
            c = IRON_MID if y <= 8 else (IRON_DARK if y <= 14 else IRON_SHAD)
            set_sym(x, y, c)
    # Inner dark ink seam around iron plate
    for x in range(5, 12):
        set_sym(x, 5, INK)
    for y in range(6, 16):
        set_sym(inner_rows[y][0], y, INK)

    # Faceted glowing emerald gem in center (x=9..14, y=7..14)
    gem_rows = {
        7:  (10, 11),
        8:  (9, 11),
        9:  (8, 11),
        10: (8, 11),
        11: (8, 11),
        12: (9, 11),
        13: (10, 11),
        14: (11, 11),
    }
    for y, (x0, x1) in gem_rows.items():
        for x in range(x0, x1 + 1):
            set_sym(x, y, INK)
    for y in range(8, 14):
        x0 = gem_rows[y][0] + 1
        for x in range(x0, 12):
            c = EMERALD_HI if y <= 9 else (EMERALD_MID if y <= 11 else EMERALD_DARK)
            set_sym(x, y, c)
    # Gem top-left specular gleam
    px[10, 8] = EMERALD_SPEC
    px[11, 8] = EMERALD_SPEC
    px[10, 9] = EMERALD_HI
    px[13, 11] = EMERALD_DARK
    px[13, 12] = EMERALD_DARK
    # Crisp outer ink outline pass
    for y in range(H):
        for x in range(W):
            if px[x, y][3] == 0:
                continue
    return im


def draw_hp_skull_enemy() -> Image.Image:
    """20x18 horned demon-skull wrapped in iron tendrils with glowing crimson orb."""
    W, H = 20, 18
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    def set_sym(x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = col
        mx = W - 1 - x
        if 0 <= mx < W and 0 <= y < H:
            px[mx, y] = col

    # Curved demon horns (top-left & top-right)
    horn_ink = [
        (1, 0), (2, 0), (3, 0),
        (0, 1), (1, 1), (2, 1), (3, 1), (4, 1),
        (0, 2), (1, 2), (2, 2), (3, 2), (4, 2), (5, 2),
        (1, 3), (2, 3), (3, 3), (4, 3), (5, 3), (6, 3),
        (2, 4), (3, 4), (4, 4), (5, 4),
    ]
    for x, y in horn_ink:
        set_sym(x, y, INK)
    for x, y, c in [
        (2, 1, BONE_HI), (1, 1, BONE_MID),
        (1, 2, BONE_HI), (2, 2, BONE_MID), (3, 2, IRON_HI),
        (2, 3, IRON_HI), (3, 3, IRON_MID), (4, 3, IRON_DARK),
        (3, 4, IRON_MID), (4, 4, IRON_DARK),
    ]:
        set_sym(x, y, c)

    # Iron tendril collar wrapping skull sides & lower jaw
    tendril_pts = [
        (1, 8), (2, 8), (1, 9), (2, 9), (3, 9),
        (1, 10), (2, 10), (3, 10),
        (2, 11), (3, 11), (4, 11),
        (3, 12), (4, 12), (5, 12),
        (4, 13), (5, 13), (6, 13),
        (5, 14), (6, 14), (7, 14),
        (6, 15), (7, 15), (8, 15), (9, 15),
        (7, 16), (8, 16), (9, 16),
    ]
    for x, y in tendril_pts:
        set_sym(x, y, INK)
    for x, y, c in [
        (2, 9, IRON_HI), (2, 10, IRON_MID), (3, 11, IRON_HI),
        (4, 12, IRON_MID), (5, 13, IRON_HI), (6, 14, IRON_MID),
        (7, 15, IRON_DARK), (8, 15, IRON_MID),
    ]:
        set_sym(x, y, c)

    # Skull cranium & cheekbones
    skull_rows = {
        3:  (6, 9),
        4:  (5, 9),
        5:  (4, 9),
        6:  (4, 9),
        7:  (3, 9),
        8:  (3, 9),
        9:  (4, 9),
        10: (4, 9),
        11: (5, 9),
        12: (5, 9),
        13: (6, 9),
        14: (7, 9),
    }
    for y, (x0, x1) in skull_rows.items():
        for x in range(x0, x1 + 1):
            set_sym(x, y, INK)
    for y in range(4, 14):
        x0 = skull_rows[y][0] + 1
        for x in range(x0, 10):
            c = BONE_HI if y <= 6 else (BONE_MID if y <= 11 else BONE_DARK)
            set_sym(x, y, c)
    # Jaw teeth notches
    for tx in (7, 9):
        set_sym(tx, 13, BONE_HI)
        set_sym(tx, 14, INK)
    set_sym(8, 13, INK)

    # Deep dark eye sockets + glowing crimson eyes
    for ex in (5, 6, 7):
        for ey in (8, 9, 10):
            set_sym(ex, ey, INK)
    set_sym(6, 9, RUBY_MID)
    px[6, 9] = RUBY_HI
    px[13, 9] = RUBY_HI
    # Nasal cavity
    set_sym(9, 11, INK)

    # Glowing crimson forehead orb inlaid in brow (x=8..11, y=4..7)
    for ox in (8, 9):
        for oy in (4, 5, 6, 7):
            set_sym(ox, oy, INK)
    set_sym(9, 5, RUBY_HI)
    set_sym(9, 6, RUBY_MID)
    px[9, 5] = RUBY_SPEC
    px[10, 6] = RUBY_DARK
    return im


def draw_hp_bar_bezel() -> Image.Image:
    """48x16 ornate 9-slice HP bar bezel (L=8, R=10, T=4, B=4) with hollow center + iron right finial."""
    W, H = 48, 16
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    # Main horizontal bar frame (x=0..39)
    px_rect(px, W, H, 1, 0, 40, H, INK)
    px_rect(px, W, H, 0, 1, 41, H - 1, INK)

    # Top & bottom metallic brass-iron rails (fits within T=4, B=4)
    px_rect(px, W, H, 1, 1, 39, 2, BRASS_HI)
    px_rect(px, W, H, 1, 2, 39, 3, BRASS_MID)
    px_rect(px, W, H, 1, 3, 39, 4, INK)

    px_rect(px, W, H, 1, H - 4, 39, H - 3, INK)
    px_rect(px, W, H, 1, H - 3, 39, H - 2, BRASS_DARK)
    px_rect(px, W, H, 1, H - 2, 39, H - 1, BRASS_OUT)

    # Left forged iron-and-brass socket collar (x=0..7, L=8)
    px_rect(px, W, H, 1, 1, 7, H - 1, IRON_MID)
    px_rect(px, W, H, 1, 1, 7, 3, BRASS_HI)
    px_rect(px, W, H, 1, H - 3, 7, H - 1, BRASS_DARK)
    px_rect(px, W, H, 2, 3, 6, H - 3, IRON_DARK)
    px_rect(px, W, H, 3, 4, 5, H - 4, BRASS_MID)
    px[3, 4] = BRASS_GLINT
    px_rect(px, W, H, 6, 3, 7, H - 3, INK)

    # Hollow center cutout (x=7..38, y=4..12) so HP shader shines cleanly through
    px_rect(px, W, H, 7, 4, 39, H - 4, (0, 0, 0, 0))

    # Right forged iron spearhead/finial cap (x=38..47, R=10)
    px_rect(px, W, H, 38, 1, 41, H - 1, INK)
    px_rect(px, W, H, 39, 2, 41, H - 2, BRASS_MID)
    px[39, 2] = BRASS_GLINT
    px[39, H - 3] = BRASS_DARK

    # Tapered iron finial tip (x=41..47)
    finial_rows = {
        2:  (41, 42),
        3:  (41, 43),
        4:  (41, 44),
        5:  (41, 45),
        6:  (41, 46),
        7:  (41, 47),
        8:  (41, 47),
        9:  (41, 46),
        10: (41, 45),
        11: (41, 44),
        12: (41, 43),
        13: (41, 42),
    }
    for y, (x0, x1) in finial_rows.items():
        for x in range(x0, x1 + 1):
            px[x, y] = INK
    for y in range(3, 13):
        x0, x1 = finial_rows[y]
        for x in range(x0, x1):
            if y <= 6:
                px[x, y] = IRON_HI if x >= x1 - 2 else IRON_MID
            elif y <= 9:
                px[x, y] = BRASS_HI if x == x0 else IRON_MID
            else:
                px[x, y] = IRON_DARK
    px[41, 7] = BRASS_GLINT
    px[42, 7] = IRON_HI
    px[45, 7] = BRASS_GLINT

    # Chamfered outer corners
    px[0, 0] = px[0, H - 1] = (0, 0, 0, 0)
    return im


def draw_sculpted_gem_button(
    face_hi, face_mid, face_dark, face_spec,
    trim_hi, trim_mid, trim_dark, trim_out,
    gem_hi, gem_mid, gem_dark, gem_spec,
    state: str = "normal",
) -> Image.Image:
    """64x44 ornate end-cap RPG button (9-slice L=16, R=16, T=10, B=10) with 5px vertical
    transparent hitbox pad so visual art is a sleek 34px bar inside a 44px touch target."""
    W, H = 64, 44
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    def lift(col, delta: int):
        return (
            max(0, min(255, col[0] + delta)),
            max(0, min(255, col[1] + delta)),
            max(0, min(255, col[2] + delta)),
            col[3],
        )

    if state == "hover":
        face_hi = lift(face_hi, 18)
        face_mid = lift(face_mid, 16)
        face_dark = lift(face_dark, 10)
        trim_hi = lift(trim_hi, 16)
        gem_hi = lift(gem_hi, 18)
    elif state == "pressed":
        face_hi = lift(face_hi, -14)
        face_mid = lift(face_mid, -16)
        face_dark = lift(face_dark, -14)
        trim_hi = lift(trim_hi, -12)

    y0 = 6 if state == "pressed" else 5
    y1 = 39 if state == "pressed" else 38  # Sleek 33-34px bevel plate inside 44px touch hitbox

    # Option 1 — Forged Iron & Brass Bevel Plate (chamfered 2px corners, subtle 1x1 micro-rivets, zero side gems)
    # 1. Crisp 1px chamfered ink silhouette
    px_rect(px, W, H, 2, y0, W - 2, y1, INK)
    px_rect(px, W, H, 0, y0 + 2, W, y1 - 2, INK)
    px_rect(px, W, H, 1, y0 + 1, W - 1, y1 - 1, INK)

    # 2. Forged metallic outer rim (2px bevel frame)
    px_rect(px, W, H, 2, y0 + 1, W - 2, y1 - 1, trim_mid)
    px_rect(px, W, H, 1, y0 + 2, W - 1, y1 - 2, trim_mid)
    px_rect(px, W, H, 2, y0 + 1, W - 2, y0 + 2, trim_hi)
    px_rect(px, W, H, 2, y1 - 2, W - 2, y1 - 1, trim_dark)
    px_rect(px, W, H, 2, y1 - 3, W - 2, y1 - 2, trim_out)

    # 3. Inner dark ink seam around central face
    px_rect(px, W, H, 3, y0 + 3, W - 3, y1 - 3, INK)

    # 4. Central 3-tone beveled button face
    px_rect(px, W, H, 4, y0 + 4, W - 4, y1 - 4, face_mid)
    px_rect(px, W, H, 4, y0 + 4, W - 4, y0 + 6, face_hi)
    px_rect(px, W, H, 5, y0 + 4, W - 5, y0 + 5, face_spec)
    px_rect(px, W, H, 4, y1 - 6, W - 4, y1 - 4, face_dark)
    if state != "pressed":
        px_rect(px, W, H, 4, y1 - 5, W - 4, y1 - 4, lift(face_dark, -18))

    # 5. Subtle 1x1 forged corner micro-rivets
    rivet_hi = face_spec if trim_hi == BRASS_HI else trim_hi
    for rx, ry in [(2, y0 + 2), (W - 3, y0 + 2), (2, y1 - 3), (W - 3, y1 - 3)]:
        px[rx, ry] = rivet_hi

    return im


def draw_filigree_socket(active: bool = False, variant: str = "") -> Image.Image:
    """48x48 ornate corner-filigree equipment/icon socket (stone, gold, crimson, emerald)."""
    W, H = 48, 48
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    mode = variant if variant else ("gold" if active else "stone")
    if mode == "gold":
        rim_out = BRASS_OUT
        rim_dark = GOLD_DARK
        rim_mid = GOLD_MID
        rim_hi = GOLD_HI
        rim_spec = GOLD_SPEC
        well_bg = (52, 36, 22, 255)
        well_hi = (88, 62, 32, 255)
        well_sh = (28, 19, 14, 255)
    elif mode == "crimson":
        rim_out = IRON_SHAD
        rim_dark = (88, 22, 30, 255)
        rim_mid = IRON_HI
        rim_hi = (164, 154, 174, 255)
        rim_spec = BRASS_HI
        well_bg = (128, 28, 38, 255)
        well_hi = (176, 48, 58, 255)
        well_sh = (68, 14, 22, 255)
    elif mode == "emerald":
        rim_out = BRASS_OUT
        rim_dark = BRASS_DARK
        rim_mid = BRASS_MID
        rim_hi = BRASS_HI
        rim_spec = GOLD_SPEC
        well_bg = (28, 96, 54, 255)
        well_hi = (52, 148, 84, 255)
        well_sh = (16, 56, 32, 255)
    else:
        rim_out = IRON_SHAD
        rim_dark = BRASS_OUT
        rim_mid = IRON_MID
        rim_hi = BRASS_MID
        rim_spec = BRASS_HI
        well_bg = (26, 21, 32, 255)
        well_hi = (40, 34, 48, 255)
        well_sh = (16, 12, 22, 255)

    # 1. Outer chamfered ink silhouette
    px_rect(px, W, H, 2, 0, W - 2, H, INK)
    px_rect(px, W, H, 0, 2, W, H - 2, INK)
    px_rect(px, W, H, 1, 1, W - 1, H - 1, INK)

    # 2. Forged metallic frame (4px thick)
    px_rect(px, W, H, 2, 1, W - 2, H - 1, rim_mid)
    px_rect(px, W, H, 1, 2, W - 1, H - 2, rim_mid)
    # Bevels
    px_rect(px, W, H, 2, 1, W - 2, 3, rim_hi)
    px_rect(px, W, H, 1, 2, 3, H - 2, rim_hi)
    px_rect(px, W, H, 2, H - 3, W - 2, H - 1, rim_dark)
    px_rect(px, W, H, W - 3, 2, W - 1, H - 2, rim_dark)

    # 3. Inner dark ink seam + recessed stone/gold well
    px_rect(px, W, H, 5, 5, W - 5, H - 5, INK)
    px_rect(px, W, H, 6, 6, W - 6, H - 6, well_bg)
    # Recessed inner shadow (top/left deep, bottom/right subtle rim bounce)
    px_rect(px, W, H, 6, 6, W - 6, 8, well_sh)
    px_rect(px, W, H, 6, 6, 8, H - 6, well_sh)
    px_rect(px, W, H, 7, H - 7, W - 6, H - 6, well_hi)
    px_rect(px, W, H, W - 7, 7, W - 6, H - 6, well_hi)

    # Subtle forged crosshatch dither in well
    for y in range(10, H - 10, 6):
        for x in range(10, W - 10, 6):
            px[x, y] = (max(0, well_bg[0] - 4), max(0, well_bg[1] - 4), max(0, well_bg[2] - 4), 255)

    # 4. Ornate corner filigree clasps (L-brackets + inner corner curls + rivets)
    for sx, sy in ((0, 0), (1, 0), (0, 1), (1, 1)):
        def plot_c(dx: int, dy: int, col) -> None:
            x = dx if sx == 0 else W - 1 - dx
            y = dy if sy == 0 else H - 1 - dy
            px[x, y] = col

        # Reinforced corner L-cap
        for d in range(1, 10):
            plot_c(d, 1, rim_spec if d <= 5 else rim_hi)
            plot_c(d, 2, rim_mid)
            plot_c(d, 3, rim_dark)
            plot_c(1, d, rim_spec if d <= 5 else rim_hi)
            plot_c(2, d, rim_mid)
            plot_c(3, d, rim_dark)
        # Inner corner filigree curl stepping into the well corner
        for dx, dy, col in [
            (4, 4, rim_hi), (5, 4, rim_mid), (4, 5, rim_mid),
            (6, 5, rim_dark), (5, 6, rim_dark), (6, 6, INK),
            (7, 4, rim_hi), (4, 7, rim_hi),
        ]:
            plot_c(dx, dy, col)
        # Corner rivet / gem stud
        plot_c(2, 2, INK)
        plot_c(3, 3, INK)
        plot_c(2, 3, rim_out)
        plot_c(3, 2, rim_spec)
        if active:
            plot_c(3, 3, GOLD_SPEC)
            plot_c(4, 4, GOLD_HI)

    # Mid-edge bronze clasps (top, bottom, left, right centers)
    for mx in (W // 2 - 2, W // 2 - 1, W // 2, W // 2 + 1):
        px[mx, 1] = rim_spec
        px[mx, 2] = rim_hi
        px[mx, H - 2] = rim_dark
    for my in (H // 2 - 2, H // 2 - 1, H // 2, H // 2 + 1):
        px[1, my] = rim_spec
        px[2, my] = rim_hi
        px[W - 2, my] = rim_dark

    # Clean chamfered outer transparency
    for cx, cy in ((0, 0), (1, 0), (0, 1), (W - 1, 0), (W - 2, 0), (W - 1, 1),
                   (0, H - 1), (1, H - 1), (0, H - 2), (W - 1, H - 1), (W - 2, H - 1), (W - 1, H - 2)):
        px[cx, cy] = (0, 0, 0, 0)
    return im


def draw_round_bronze_medallion() -> Image.Image:
    """48x48 circular antique-bronze medallion socket for Bag & Settings buttons."""
    W, H = 48, 48
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    cx = (W - 1) / 2.0
    cy = (H - 1) / 2.0

    for y in range(H):
        for x in range(W):
            dx = x - cx
            dy = y - cy
            r = (dx * dx + dy * dy) ** 0.5
            if r > 23.2:
                continue
            elif r > 21.8:
                px[x, y] = INK
            elif r > 17.6:
                # Beveled antique-bronze circular ring (lit from top-left)
                light = (-dx * 0.7 - dy * 0.7) / max(1.0, r)
                if r > 20.5:
                    px[x, y] = BRASS_GLINT if light > 0.45 else (BRASS_HI if light > -0.1 else BRASS_DARK)
                elif r > 18.8:
                    px[x, y] = BRASS_HI if light > 0.35 else (BRASS_MID if light > -0.35 else BRASS_DARK)
                else:
                    px[x, y] = BRASS_DARK if light > 0.0 else BRASS_OUT
            elif r > 16.4:
                px[x, y] = INK
            else:
                # Recessed circular dark-iron medallion well
                light = (-dx * 0.6 - dy * 0.8) / max(1.0, r)
                if r > 14.5 and light > 0.25:
                    px[x, y] = IRON_SHAD
                elif r > 14.5 and light < -0.25:
                    px[x, y] = IRON_MID
                else:
                    px[x, y] = IRON_DARK

    # 4 cardinal bronze filigree studs (N, S, E, W)
    for rx, ry in [(22, 2), (22, 42), (2, 22), (42, 22)]:
        draw_rivet(px, W, H, rx, ry)
    # Subtle diagonal filigree dots on ring
    for rx, ry in [(8, 8), (39, 8), (8, 39), (39, 39)]:
        px[rx, ry] = BRASS_GLINT if rx < 24 and ry < 24 else BRASS_HI
    return im


def build_all() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)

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

    # 8. Ornate HP Bar crests & 9-slice bezel
    draw_hp_crest_player().save(KIT_DIR / "hp_crest_player.png", "PNG")
    draw_hp_skull_enemy().save(KIT_DIR / "hp_skull_enemy.png", "PNG")
    draw_hp_bar_bezel().save(KIT_DIR / "hp_bar_bezel.png", "PNG")

    # 9. 5-Palette Sculpted Gem RPG Buttons (64x44, 9-slice L=16, R=16, T=10, B=10 — uniform 34px visual height!)
    gem_btn_palettes = {
        "btn_stone": (
            (84, 76, 94, 255), (56, 50, 66, 255), (36, 31, 44, 255), (124, 114, 136, 255),
            BRASS_HI, BRASS_MID, BRASS_DARK, BRASS_OUT,
            (132, 124, 146, 255), (92, 84, 106, 255), (52, 46, 62, 255), (196, 188, 210, 255),
        ),
        "btn_gold_ruby": (
            GOLD_HI, GOLD_MID, GOLD_DARK, GOLD_SPEC,
            BRASS_HI, BRASS_MID, BRASS_DARK, BRASS_OUT,
            RUBY_HI, RUBY_MID, RUBY_DARK, RUBY_SPEC,
        ),
        "btn_crimson_iron": (
            (188, 56, 66, 255), (144, 34, 44, 255), (92, 18, 28, 255), (236, 134, 136, 255),
            (116, 106, 124, 255), IRON_HI, IRON_MID, IRON_SHAD,
            RUBY_HI, RUBY_MID, RUBY_DARK, RUBY_SPEC,
        ),
        "btn_emerald_bronze": (
            (66, 178, 102, 255), (38, 132, 72, 255), (20, 82, 46, 255), (148, 232, 168, 255),
            BRASS_HI, BRASS_MID, BRASS_DARK, BRASS_OUT,
            EMERALD_HI, EMERALD_MID, EMERALD_DARK, EMERALD_SPEC,
        ),
        "btn_cyan_diamond": (
            (62, 164, 202, 255), (36, 118, 156, 255), (20, 72, 104, 255), (168, 236, 252, 255),
            (164, 174, 192, 255), (108, 118, 136, 255), (64, 72, 88, 255), IRON_SHAD,
            CYAN_HI, CYAN_MID, CYAN_DARK, CYAN_SPEC,
        ),
    }
    for prefix, pal in gem_btn_palettes.items():
        for st in ("normal", "hover", "pressed"):
            draw_sculpted_gem_button(*pal, state=st).save(FRAMES_DIR / f"{prefix}_{st}.png", "PNG")

    # 10. Ornate Corner-Filigree Equipment & Compact Icon Sockets (48x48)
    draw_filigree_socket(variant="stone").save(FRAMES_DIR / "socket_stone_empty.png", "PNG")
    draw_filigree_socket(variant="gold").save(FRAMES_DIR / "socket_gold_active.png", "PNG")
    draw_filigree_socket(variant="crimson").save(FRAMES_DIR / "socket_crimson_square.png", "PNG")
    draw_filigree_socket(variant="emerald").save(FRAMES_DIR / "socket_emerald_square.png", "PNG")
    draw_round_bronze_medallion().save(FRAMES_DIR / "socket_round_bronze.png", "PNG")

    # 11. Clean octagonal Hero Class Medallions (transparent corners)
    clean_medallion_corners()

    print("Built 100% clean blank modular 9-slice UI kit (zero black boxes, zero mockup ghosts).")


if __name__ == "__main__":
    build_all()
