"""Phase 2-4 Pixel-Art Revamp for Devil's Gamble:
1. Enforces 100% closed 1px dark-plum (#140F1C) outer outlines on all items, relics, gear/UI icons, events, and remaining mobs.
2. Hand-crafts brand-new 16-bit pixel-art designs (static + 4-frame idle + 4-frame action sheets):
   - All 5 Hero Classes (32x32 per frame -> 128x32 idle sheets + player_knight.png)
   - All 5 Floor Bosses (48x48 per frame -> 192x48 idle & action sheets)
   - 6 Featured Mobs (32x32 per frame -> 128x32 idle & action sheets)
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"

INK = (20, 15, 28, 255)  # #140F1C

PAL = {
    "k": INK,
    # Steel
    "s0": (38, 43, 61, 255),
    "s1": (82, 94, 122, 255),
    "s2": (153, 168, 196, 255),
    "s3": (235, 242, 255, 255),
    # Gold
    "g0": (74, 43, 18, 255),
    "g1": (158, 99, 30, 255),
    "g2": (230, 168, 50, 255),
    "g3": (255, 240, 156, 255),
    # Crimson
    "r0": (61, 16, 27, 255),
    "r1": (140, 30, 48, 255),
    "r2": (219, 59, 75, 255),
    "r3": (255, 156, 166, 255),
    # Arcane Violet
    "a0": (36, 17, 61, 255),
    "a1": (86, 39, 138, 255),
    "a2": (156, 87, 224, 255),
    "a3": (227, 191, 255, 255),
    # Emerald
    "e0": (18, 51, 38, 255),
    "e1": (36, 110, 74, 255),
    "e2": (76, 201, 110, 255),
    "e3": (184, 255, 190, 255),
    # Frost / Cyan
    "f0": (19, 49, 74, 255),
    "f1": (41, 110, 163, 255),
    "f2": (92, 225, 230, 255),
    "f3": (217, 255, 255, 255),
    # Bone / Ivory
    "b0": (56, 45, 59, 255),
    "b1": (122, 107, 120, 255),
    "b2": (201, 191, 194, 255),
    "b3": (250, 242, 235, 255),
    # Wood / Leather
    "w0": (41, 23, 18, 255),
    "w1": (89, 51, 34, 255),
    "w2": (143, 86, 56, 255),
    "w3": (201, 140, 94, 255),
    # Ember
    "m1": (166, 58, 28, 255),
    "m2": (242, 122, 42, 255),
    "m3": (255, 214, 112, 255),
}


# ---------------------------------------------------------------------------
# Canvas pixel drawing helpers
# ---------------------------------------------------------------------------

class Canvas:
    def __init__(self, w: int, h: int):
        self.w = w
        self.h = h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.img.load()

    def p(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = PAL[c]

    def rect(self, x: int, y: int, rw: int, rh: int, c: str) -> None:
        col = PAL[c]
        for yy in range(max(0, y), min(self.h, y + rh)):
            for xx in range(max(0, x), min(self.w, x + rw)):
                self.px[xx, yy] = col

    def oval(self, cx: float, cy: float, rx: float, ry: float, c: str) -> None:
        col = PAL[c]
        for yy in range(max(0, int(cy - ry - 1)), min(self.h, int(cy + ry + 2))):
            for xx in range(max(0, int(cx - rx - 1)), min(self.w, int(cx + rx + 2))):
                if ((xx - cx) / max(0.5, rx)) ** 2 + ((yy - cy) / max(0.5, ry)) ** 2 <= 1.0:
                    self.px[xx, yy] = col

    def line(self, x0: int, y0: int, x1: int, y1: int, c: str, thick: int = 1) -> None:
        steps = max(1, abs(x1 - x0), abs(y1 - y0))
        for i in range(steps + 1):
            t = i / steps
            x = int(round(x0 + (x1 - x0) * t))
            y = int(round(y0 + (y1 - y0) * t))
            self.rect(x, y, thick, thick, c)

    def shaded_rect(self, x: int, y: int, rw: int, rh: int, c_hi: str, c_mid: str, c_sh: str) -> None:
        self.rect(x, y, rw, rh, c_mid)
        self.rect(x, y, rw, 1, c_hi)
        self.rect(x, y, 1, rh, c_hi)
        self.rect(x, y + rh - 1, rw, 1, c_sh)
        self.rect(x + rw - 1, y, 1, rh, c_sh)

    def finalize(self) -> Image.Image:
        # Apply crisp 1px closed dark-plum outline around the entire silhouette
        return add_closed_outline(self.img)


def add_closed_outline(img: Image.Image) -> Image.Image:
    w, h = img.size
    rgba = img.convert("RGBA")
    src = rgba.load()

    # Check if any opaque non-INK pixel touches the very edge of the canvas
    touches_border = False
    for x in range(w):
        if (src[x, 0][3] > 24 and src[x, 0][:3] != INK[:3]) or (src[x, h - 1][3] > 24 and src[x, h - 1][:3] != INK[:3]):
            touches_border = True
            break
    if not touches_border:
        for y in range(h):
            if (src[0, y][3] > 24 and src[0, y][:3] != INK[:3]) or (src[w - 1, y][3] > 24 and src[w - 1, y][:3] != INK[:3]):
                touches_border = True
                break

    if touches_border and w >= 12 and h >= 12:
        # Gently inset by 1px on each side so the 1px dark outline fits cleanly inside canvas
        shrunk = rgba.resize((w - 2, h - 2), Image.Resampling.NEAREST)
        padded = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        padded.paste(shrunk, (1, 1))
        rgba = padded
        src = rgba.load()

    out = rgba.copy()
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


def enforce_outline_on_file(path: Path, frames: int = 1) -> None:
    img = Image.open(path).convert("RGBA")
    if frames <= 1:
        add_closed_outline(img).save(path, "PNG")
        return
    fw = img.width // frames
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for i in range(frames):
        sub = img.crop((i * fw, 0, (i + 1) * fw, img.height))
        out.paste(add_closed_outline(sub), (i * fw, 0))
    out.save(path, "PNG")


def save_sheet(frames: list[Image.Image], path: Path) -> None:
    fw, fh = frames[0].size
    sheet = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * fw, 0))
    sheet.save(path, "PNG")


def make_action_frames(idle_fn) -> list[Image.Image]:
    # 4-frame action sheet: [0]=windup, [1]=strike lunge, [2]=follow-through, [3]=hurt recoil
    f0 = idle_fn(0, pose="windup")
    f1 = idle_fn(1, pose="strike")
    f2 = idle_fn(2, pose="recover")
    f3 = idle_fn(3, pose="hurt")
    return [f0, f1, f2, f3]


# ---------------------------------------------------------------------------
# 5 Hero Classes (32x32 per frame -> 128x32 4-frame idle sheets)
# ---------------------------------------------------------------------------

def draw_hero_ironclad(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    # Legs / armored greaves
    c.shaded_rect(10, 23, 4, 6, "s2", "s1", "s0")
    c.shaded_rect(17, 23, 4, 6, "s2", "s1", "s0")
    c.rect(10, 28, 5, 2, "s0")
    c.rect(17, 28, 5, 2, "s0")
    # Armored torso & gold tabard
    c.shaded_rect(9, 14 + bob, 13, 10, "s3", "s2", "s1")
    c.rect(13, 15 + bob, 5, 8, "f1")
    c.rect(14, 16 + bob, 3, 6, "g2")
    c.rect(14, 16 + bob, 1, 5, "g3")
    c.rect(9, 22 + bob, 13, 2, "w1")
    c.rect(14, 22 + bob, 3, 2, "g2")
    # Crimson plume & steel greathelm
    c.rect(11, 3 + bob, 5, 3, "r2")
    c.rect(10, 4 + bob, 3, 2, "r3")
    c.rect(15, 4 + bob, 3, 2, "r1")
    c.shaded_rect(10, 6 + bob, 11, 8, "s3", "s2", "s1")
    c.rect(13, 9 + bob, 7, 2, "k")
    c.rect(15, 9 + bob, 2, 1, "f2")
    # Left kite shield with gold rim
    c.shaded_rect(5, 14 + bob, 6, 10, "g3", "g2", "g1")
    c.rect(6, 15 + bob, 4, 8, "f1")
    c.rect(7, 16 + bob, 2, 5, "f2")
    # Right broadsword raised
    sy = 6 + bob - (1 if frame == 2 else 0)
    c.shaded_rect(24, sy, 3, 12, "s3", "s2", "s1")
    c.p(25, sy - 1, "s3")
    c.rect(22, sy + 11, 7, 2, "g2")
    c.rect(22, sy + 11, 3, 1, "g3")
    c.rect(24, sy + 13, 3, 3, "w2")
    c.p(25, sy + 16, "r2")
    return c.finalize()


def draw_hero_stormcaller(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    # Flowing indigo/violet tempest robe
    c.shaded_rect(9, 15 + bob, 13, 14, "a2", "a1", "a0")
    c.rect(13, 16 + bob, 5, 12, "f1")
    c.rect(14, 16 + bob, 3, 12, "g2")
    c.rect(10, 27 + bob, 11, 2, "g2")
    # Hooded shadow face with glowing cyan eyes
    c.rect(11, 10 + bob, 9, 6, "a0")
    c.rect(13, 12 + bob, 2, 2, "f3")
    c.rect(17, 12 + bob, 2, 2, "f3")
    # Wide pointed wizard hat + gold band
    c.rect(6, 9 + bob, 19, 2, "a1")
    c.rect(7, 9 + bob, 10, 1, "a2")
    c.rect(9, 7 + bob, 13, 2, "g2")
    c.rect(10, 4 + bob, 10, 3, "a1")
    c.rect(12, 2 + bob, 6, 2, "a2")
    c.rect(15, 1 + bob, 3, 2, "a2")
    # Crackling lightning staff on right
    c.rect(24, 9 + bob, 2, 19, "w2")
    c.rect(24, 9 + bob, 1, 18, "w3")
    # Glowing tempest orb at staff tip
    orb_y = 6 + bob - (1 if frame in (1, 3) else 0)
    c.oval(25, orb_y, 3.2, 3.2, "f2")
    c.rect(24, orb_y - 1, 2, 2, "f3")
    if frame % 2 == 0:
        c.p(21, orb_y - 2, "f3")
        c.p(29, orb_y + 1, "g3")
    else:
        c.p(28, orb_y - 3, "f3")
        c.p(22, orb_y + 2, "a3")
    return c.finalize()


def draw_hero_gilded_rogue(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    # Agile dark boots
    c.rect(9, 24, 4, 5, "s0")
    c.rect(18, 24, 4, 5, "s0")
    c.rect(9, 24, 2, 3, "e1")
    c.rect(18, 24, 2, 3, "e1")
    # Emerald-trimmed shadow tunic & gold belt
    c.shaded_rect(10, 15 + bob, 11, 10, "e2", "e1", "e0")
    c.rect(12, 16 + bob, 7, 6, "s0")
    c.rect(10, 21 + bob, 11, 2, "g2")
    c.rect(14, 21 + bob, 3, 2, "g3")
    # Flowing gold-edged scarf tail
    c.rect(6, 16 + bob, 4, 3, "g2")
    c.rect(4, 18 + bob + (frame % 2), 4, 2, "g1")
    # Shadow hood + masked face + golden eyes
    c.shaded_rect(10, 6 + bob, 11, 9, "e2", "e1", "e0")
    c.rect(12, 9 + bob, 8, 5, "s0")
    c.rect(13, 10 + bob, 2, 2, "g3")
    c.rect(17, 10 + bob, 2, 2, "g3")
    # Twin curved golden daggers
    c.line(5, 19 + bob, 9, 15 + bob, "g3", 2)
    c.line(22, 18 + bob, 27, 13 + bob, "g3", 2)
    c.p(28, 12 + bob, "s3")
    return c.finalize()


def draw_hero_paladin(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    # White/gold greaves
    c.shaded_rect(10, 23, 4, 6, "b3", "b2", "b1")
    c.shaded_rect(17, 23, 4, 6, "b3", "b2", "b1")
    c.rect(10, 27, 4, 2, "g2")
    c.rect(17, 27, 4, 2, "g2")
    # Radiant ivory-and-gold plate & holy cross
    c.shaded_rect(9, 14 + bob, 13, 10, "b3", "b2", "b1")
    c.rect(14, 15 + bob, 3, 8, "g2")
    c.rect(11, 17 + bob, 9, 2, "g2")
    c.rect(14, 15 + bob, 2, 4, "g3")
    # Winged golden greathelm
    c.shaded_rect(10, 6 + bob, 11, 8, "b3", "b2", "b1")
    c.rect(12, 6 + bob, 7, 2, "g3")
    c.rect(13, 9 + bob, 6, 2, "k")
    c.rect(14, 9 + bob, 4, 1, "g3")
    # Golden helm wings
    c.rect(7, 5 + bob, 3, 5, "g3")
    c.rect(6, 4 + bob, 2, 3, "g2")
    c.rect(21, 5 + bob, 3, 5, "g3")
    c.rect(23, 4 + bob, 2, 3, "g2")
    # Radiant tower shield (left) & warhammer (right)
    c.shaded_rect(4, 14 + bob, 6, 11, "g3", "g2", "g1")
    c.rect(6, 16 + bob, 2, 7, "b3")
    c.rect(24, 11 + bob, 2, 15, "w2")
    c.shaded_rect(22, 6 + bob, 7, 5, "g3", "g2", "g1")
    c.rect(23, 7 + bob, 5, 2, "b3")
    return c.finalize()


def draw_hero_warlock(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    # Tattered dark-plum cult robe
    c.shaded_rect(9, 15 + bob, 13, 14, "a1", "a0", "k")
    c.rect(13, 16 + bob, 5, 12, "r1")
    c.rect(14, 17 + bob, 3, 9, "r2")
    # Hooded skull-shadow face + glowing crimson eyes
    c.shaded_rect(10, 8 + bob, 11, 8, "a2", "a1", "a0")
    c.rect(12, 10 + bob, 8, 5, "k")
    c.rect(13, 11 + bob, 2, 2, "r2")
    c.rect(17, 11 + bob, 2, 2, "r2")
    c.p(13, 11 + bob, "r3")
    c.p(17, 11 + bob, "r3")
    # Curved bone/crimson demon horns
    c.rect(8, 5 + bob, 3, 4, "b2")
    c.rect(7, 3 + bob, 2, 3, "b3")
    c.rect(20, 5 + bob, 3, 4, "b2")
    c.rect(22, 3 + bob, 2, 3, "b3")
    # Floating arcane grimoire (left) & hellfire orb (right)
    gy = 16 + bob - (frame % 2)
    c.shaded_rect(3, gy, 6, 7, "r2", "r1", "r0")
    c.rect(5, gy + 1, 2, 5, "g2")
    oy = 11 + bob + (frame % 2)
    c.oval(26, oy, 3.2, 3.2, "r2")
    c.rect(25, oy - 1, 2, 2, "m3")
    return c.finalize()


# ---------------------------------------------------------------------------
# 5 Floor Bosses (48x48 per frame -> 192x48 4-frame idle & action sheets)
# ---------------------------------------------------------------------------

def draw_boss_warden(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(48, 48)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -4 if pose == "strike" else (3 if pose == "hurt" else (2 if pose == "windup" else 0))
    # Heavy iron boots
    c.shaded_rect(14 + dx, 36, 7, 9, "s2", "s1", "s0")
    c.shaded_rect(26 + dx, 36, 7, 9, "s2", "s1", "s0")
    # Massive chained iron torso
    c.shaded_rect(11 + dx, 18 + bob, 25, 19, "s2", "s1", "s0")
    # Glowing furnace ribcage grate
    c.rect(17 + dx, 23 + bob, 13, 9, "r0")
    for gx in range(18, 30, 3):
        c.rect(gx + dx, 24 + bob, 2, 7, "m2" if (frame % 2 == 0) else "m3")
    # Diagonal iron chains across chest
    c.line(12 + dx, 20 + bob, 34 + dx, 34 + bob, "s3", 2)
    c.line(34 + dx, 20 + bob, 12 + dx, 34 + bob, "s2", 2)
    # Spiked iron pauldrons
    c.shaded_rect(6 + dx, 16 + bob, 8, 9, "s3", "s2", "s0")
    c.shaded_rect(33 + dx, 16 + bob, 8, 9, "s3", "s2", "s0")
    c.rect(7 + dx, 12 + bob, 2, 4, "s3")
    c.rect(38 + dx, 12 + bob, 2, 4, "s3")
    # Horned iron cage-helm + blazing eyes
    c.shaded_rect(16 + dx, 6 + bob, 15, 12, "s3", "s2", "s0")
    c.rect(18 + dx, 10 + bob, 11, 5, "k")
    c.rect(19 + dx, 11 + bob, 3, 2, "m3")
    c.rect(25 + dx, 11 + bob, 3, 2, "m3")
    c.line(15 + dx, 7 + bob, 10 + dx, 2 + bob, "b2", 2)
    c.line(31 + dx, 7 + bob, 36 + dx, 2 + bob, "b2", 2)
    # Massive spiked iron flail on left (facing player on left!)
    fx = 4 + dx - (3 if pose == "strike" else 0)
    fy = 26 + bob - (5 if pose == "windup" else 0)
    c.line(9 + dx, 24 + bob, fx + 4, fy + 4, "s2", 2)
    c.oval(fx + 4, fy + 4, 5.2, 5.2, "s1")
    c.oval(fx + 3, fy + 3, 2.5, 2.5, "s2")
    for sx, sy in [(0, -6), (0, 6), (-6, 0), (6, 0)]:
        c.rect(fx + 3 + sx, fy + 3 + sy, 2, 2, "s3")
    return c.finalize()


def draw_boss_croupier(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(48, 48)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -4 if pose == "strike" else (3 if pose == "hurt" else 0)
    # Floating razor playing-card wings behind back
    for wy, wx in [(14, 4), (22, 2), (14, 38), (22, 40)]:
        cy = wy + bob + (frame % 2)
        c.shaded_rect(wx + dx, cy, 6, 8, "b3", "b2", "b1")
        c.rect(wx + 2 + dx, cy + 3, 2, 2, "r2")
    # Crimson tuxedo coat & gold lapels
    c.shaded_rect(14 + dx, 19 + bob, 20, 22, "r2", "r1", "r0")
    c.rect(20 + dx, 20 + bob, 8, 16, "b3")
    c.rect(23 + dx, 22 + bob, 2, 12, "r2")
    c.line(18 + dx, 20 + bob, 22 + dx, 28 + bob, "g2", 2)
    c.line(29 + dx, 20 + bob, 25 + dx, 28 + bob, "g2", 2)
    # Horned devil head + top hat
    c.shaded_rect(17 + dx, 9 + bob, 14, 10, "r2", "r1", "r0")
    c.rect(19 + dx, 12 + bob, 3, 2, "g3")
    c.rect(26 + dx, 12 + bob, 3, 2, "g3")
    c.rect(20 + dx, 16 + bob, 8, 2, "b3")
    # Curved devil horns
    c.line(16 + dx, 10 + bob, 11 + dx, 5 + bob, "b3", 2)
    c.line(31 + dx, 10 + bob, 36 + dx, 5 + bob, "b3", 2)
    # Tall casino top hat with gold band
    c.rect(14 + dx, 8 + bob, 20, 2, "a0")
    c.shaded_rect(17 + dx, 2 + bob, 14, 6, "a1", "a0", "k")
    c.rect(17 + dx, 6 + bob, 14, 2, "g2")
    # Golden croupier rake staff
    c.rect(8 + dx, 12 + bob, 2, 30, "g2")
    c.rect(5 + dx, 10 + bob, 8, 3, "g3")
    return c.finalize()


def draw_boss_automaton(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(48, 48)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (3 if pose == "hurt" else 0)
    # Heavy brass piston legs
    c.shaded_rect(13 + dx, 36, 7, 9, "g2", "g1", "g0")
    c.shaded_rect(28 + dx, 36, 7, 9, "g2", "g1", "g0")
    # Towering riveted brass slot-machine chassis
    c.shaded_rect(10 + dx, 10 + bob, 28, 27, "g3", "g2", "g1")
    c.rect(12 + dx, 12 + bob, 24, 23, "g1")
    # Glowing 3-reel chest display window
    c.rect(13 + dx, 18 + bob, 22, 11, "k")
    for ri, rx in enumerate([14, 21, 28]):
        c.rect(rx + dx, 19 + bob, 6, 9, "b3")
        sym_col = "r2" if ((ri + frame) % 3 == 0) else ("f2" if (ri == 1) else "g2")
        c.rect(rx + 2 + dx, 21 + bob, 2, 5, sym_col)
    # Glowing crimson visor eyes on top crown
    c.rect(16 + dx, 12 + bob, 16, 4, "k")
    c.rect(18 + dx, 13 + bob, 4, 2, "r2")
    c.rect(26 + dx, 13 + bob, 4, 2, "r2")
    # Top jackpot beacon dome
    c.shaded_rect(19 + dx, 5 + bob, 10, 5, "r3", "r2", "r1")
    # Side slot crank lever on right
    c.rect(38 + dx, 22 + bob, 4, 3, "s2")
    c.rect(40 + dx, 14 + bob + (3 if pose == "strike" else 0), 2, 9, "s3")
    c.oval(41 + dx, 13 + bob + (3 if pose == "strike" else 0), 2.5, 2.5, "r2")
    # Giant brass piston fist on left
    c.shaded_rect(3 + dx - (3 if pose == "strike" else 0), 22 + bob, 8, 10, "g3", "g2", "g0")
    return c.finalize()


def draw_boss_arch_croupier(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(48, 48)
    bob = 2 if (frame in (1, 2)) else 0
    dx = -4 if pose == "strike" else (3 if pose == "hurt" else 0)
    # Sweeping astral violet-cyan energy wings
    for wy, wlen in [(14, 11), (20, 13), (26, 9)]:
        c.line(15 + dx, wy + bob, 15 - wlen + dx, wy - 4 + bob, "a2", 3)
        c.line(15 + dx, wy + bob, 15 - wlen + 2 + dx, wy - 3 + bob, "f2", 1)
        c.line(32 + dx, wy + bob, 32 + wlen + dx, wy - 4 + bob, "a2", 3)
        c.line(32 + dx, wy + bob, 32 + wlen - 2 + dx, wy - 3 + bob, "f2", 1)
    # Floating arcane sovereign robes
    c.shaded_rect(15 + dx, 18 + bob, 18, 22, "a2", "a1", "a0")
    c.rect(20 + dx, 20 + bob, 8, 16, "g2")
    c.rect(22 + dx, 22 + bob, 4, 10, "f2")
    # Void mask head + glowing cyan eyes + tall golden crown
    c.shaded_rect(18 + dx, 9 + bob, 12, 9, "a1", "a0", "k")
    c.rect(20 + dx, 12 + bob, 3, 2, "f3")
    c.rect(25 + dx, 12 + bob, 3, 2, "f3")
    c.rect(17 + dx, 5 + bob, 14, 4, "g2")
    for cx in [17, 21, 25, 29]:
        c.rect(cx + dx, 2 + bob, 2, 3, "g3")
    # Orbiting roulette shards
    ox = 7 if (frame % 2 == 0) else 9
    c.rect(ox + dx, 32 + bob, 4, 4, "g3")
    c.rect(40 - ox + dx + 4, 30 + bob, 4, 4, "f3")
    return c.finalize()


def draw_boss_sovereign(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(48, 48)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -4 if pose == "strike" else (3 if pose == "hurt" else 0)
    # Colossal sweeping crimson-obsidian demon wings
    c.line(14 + dx, 18 + bob, 3 + dx, 7 + bob, "r1", 4)
    c.line(3 + dx, 7 + bob, 4 + dx, 26 + bob, "r0", 4)
    c.line(33 + dx, 18 + bob, 44 + dx, 7 + bob, "r1", 4)
    c.line(44 + dx, 7 + bob, 43 + dx, 26 + bob, "r0", 4)
    # Armored obsidian demon torso + burning hellfire core
    c.shaded_rect(13 + dx, 17 + bob, 22, 24, "s1", "s0", "k")
    c.rect(18 + dx, 22 + bob, 12, 10, "r1")
    c.rect(20 + dx, 24 + bob, 8, 6, "m2")
    c.rect(22 + dx, 25 + bob, 4, 4, "m3" if (frame % 2 == 0) else "g3")
    # Crowned horned demon lord head
    c.shaded_rect(17 + dx, 7 + bob, 14, 10, "r1", "r0", "k")
    c.rect(19 + dx, 11 + bob, 3, 2, "g3")
    c.rect(26 + dx, 11 + bob, 3, 2, "g3")
    # Sweeping golden crown & twin horns
    c.rect(16 + dx, 4 + bob, 16, 4, "g2")
    for cx in [16, 20, 24, 28, 30]:
        c.rect(cx + dx, 1 + bob, 2, 3, "g3")
    c.line(15 + dx, 8 + bob, 9 + dx, 2 + bob, "b3", 2)
    c.line(32 + dx, 8 + bob, 38 + dx, 2 + bob, "b3", 2)
    # Greatsword of Fate on left
    sx = 6 + dx - (3 if pose == "strike" else 0)
    c.shaded_rect(sx, 14 + bob, 4, 24, "r3", "r2", "r1")
    c.rect(sx - 2, 34 + bob, 8, 3, "g3")
    return c.finalize()


# ---------------------------------------------------------------------------
# 6 Featured Mobs (32x32 per frame -> 128x32 4-frame idle & action sheets)
# ---------------------------------------------------------------------------

def draw_mob_raider(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    c.shaded_rect(11 + dx, 23, 4, 6, "w2", "w1", "w0")
    c.shaded_rect(17 + dx, 23, 4, 6, "w2", "w1", "w0")
    c.shaded_rect(10 + dx, 14 + bob, 12, 10, "w3", "w2", "w1")
    c.rect(10 + dx, 15 + bob, 12, 3, "r2")  # crimson desert sash
    # Bandana-masked bandit head
    c.shaded_rect(11 + dx, 6 + bob, 10, 8, "w3", "w2", "w1")
    c.rect(10 + dx, 6 + bob, 12, 3, "r2")
    c.rect(11 + dx, 11 + bob, 10, 3, "r1")
    c.rect(12 + dx, 9 + bob, 2, 2, "g3")
    c.rect(16 + dx, 9 + bob, 2, 2, "g3")
    # Curved scimitar facing left
    c.line(4 + dx, 12 + bob, 9 + dx, 19 + bob, "s3", 2)
    c.rect(7 + dx, 19 + bob, 4, 2, "g2")
    return c.finalize()


def draw_mob_stalker(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    # Hunched canyon dire-hound body
    c.shaded_rect(10 + dx, 15 + bob, 15, 8, "w2", "w1", "w0")
    # Spine ridge spikes
    for sx in [12, 16, 20]:
        c.rect(sx + dx, 13 + bob, 2, 2, "b2")
    # 4 legs
    c.rect(10 + dx, 23, 3, 6, "w1")
    c.rect(14 + dx, 23, 3, 5, "w0")
    c.rect(20 + dx, 23, 3, 6, "w1")
    c.rect(24 + dx, 23, 3, 5, "w0")
    # Pointed jackal head + glowing red eye + fangs
    c.shaded_rect(4 + dx, 11 + bob, 9, 8, "w3", "w2", "w1")
    c.rect(9 + dx, 7 + bob, 3, 4, "w2")
    c.rect(6 + dx, 13 + bob, 2, 2, "r2")
    c.rect(4 + dx, 17 + bob, 4, 2, "b3")
    # Raised tail
    c.line(25 + dx, 16 + bob, 29 + dx, 11 + bob, "w2", 2)
    return c.finalize()


def draw_mob_scorpion(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    # Armored gold/emerald carapace body
    c.shaded_rect(9 + dx, 18 + bob, 14, 7, "g3", "g2", "g1")
    for lx in [10, 14, 18, 22]:
        c.rect(lx + dx, 25, 2, 4, "w1")
    # Giant front pincers on left
    c.shaded_rect(3 + dx, 16 + bob, 6, 5, "r2", "r1", "r0")
    c.rect(2 + dx, 14 + bob, 3, 3, "r2")
    c.rect(2 + dx, 20 + bob, 3, 3, "r2")
    c.rect(10 + dx, 19 + bob, 2, 2, "e3")
    # Arched segmented venom tail overhead + dripping stinger
    c.rect(22 + dx, 14 + bob, 4, 5, "g2")
    c.rect(20 + dx, 9 + bob, 5, 5, "g2")
    c.rect(14 + dx, 6 + bob, 7, 4, "g3")
    c.rect(10 + dx, 8 + bob, 4, 4, "e2")
    c.p(9 + dx, 11 + bob + (frame % 2), "e3")
    return c.finalize()


def draw_mob_cultist(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    # Golden roulette halo behind hood
    c.oval(16 + dx, 11 + bob, 8.5, 8.5, "g2")
    c.oval(16 + dx, 11 + bob, 6.2, 6.2, "a0")
    # Crimson-violet cult robe
    c.shaded_rect(10 + dx, 14 + bob, 12, 15, "r2", "r1", "r0")
    c.rect(14 + dx, 15 + bob, 4, 13, "a1")
    # Pointed cult hood + glowing yellow eyes
    c.shaded_rect(11 + dx, 6 + bob, 10, 9, "a2", "a1", "a0")
    c.rect(13 + dx, 9 + bob, 6, 4, "k")
    c.rect(13 + dx, 10 + bob, 2, 2, "g3")
    c.rect(17 + dx, 10 + bob, 2, 2, "g3")
    # Ritual dagger on left
    c.line(5 + dx, 16 + bob, 9 + dx, 20 + bob, "s3", 2)
    return c.finalize()


def draw_mob_boneguard(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    # Skeletal legs & armored greaves
    c.rect(11 + dx, 23, 3, 6, "b2")
    c.rect(18 + dx, 23, 3, 6, "b2")
    # Ribcage + tattered crimson cape
    c.shaded_rect(10 + dx, 14 + bob, 12, 10, "s2", "s1", "s0")
    c.rect(13 + dx, 16 + bob, 6, 6, "b3")
    c.rect(14 + dx, 18 + bob, 4, 1, "k")
    c.rect(14 + dx, 20 + bob, 4, 1, "k")
    # Horned skull helm + glowing cyan eyes
    c.shaded_rect(11 + dx, 6 + bob, 10, 8, "b3", "b2", "b1")
    c.rect(10 + dx, 6 + bob, 12, 3, "s1")
    c.rect(12 + dx, 9 + bob, 2, 2, "f2")
    c.rect(17 + dx, 9 + bob, 2, 2, "f2")
    # Cracked shield (left) & notched sword (right)
    c.shaded_rect(4 + dx, 15 + bob, 6, 10, "s2", "s1", "s0")
    c.rect(24 + dx, 9 + bob, 3, 12, "s3")
    return c.finalize()


def draw_mob_gilded_mimic(frame: int, pose: str = "idle") -> Image.Image:
    c = Canvas(32, 32)
    bob = 1 if (frame in (1, 2)) else 0
    dx = -3 if pose == "strike" else (2 if pose == "hurt" else 0)
    # Lower treasure chest jaw
    c.shaded_rect(6 + dx, 18 + bob, 20, 10, "w2", "w1", "w0")
    c.rect(6 + dx, 18 + bob, 20, 2, "g2")
    c.rect(6 + dx, 26 + bob, 20, 2, "g1")
    # Gaping crimson mouth + ivory teeth + tongue
    gap = 4 if (frame % 2 == 0 or pose == "strike") else 2
    c.rect(8 + dx, 14 - gap + bob, 16, 4 + gap, "r0")
    for tx in range(9, 23, 3):
        c.rect(tx + dx, 14 - gap + bob, 2, 2, "b3")
        c.rect(tx + dx, 16 + bob, 2, 2, "b3")
    c.rect(12 + dx, 15 + bob, 7, 3, "r2")
    # Hinged upper lid with glowing eyes & gold bands
    c.shaded_rect(6 + dx, 6 - gap + bob, 20, 8, "w3", "w2", "w1")
    c.rect(6 + dx, 6 - gap + bob, 20, 2, "g3")
    c.rect(10 + dx, 9 - gap + bob, 3, 2, "g3")
    c.rect(19 + dx, 9 - gap + bob, 3, 2, "g3")
    return c.finalize()


def main() -> None:
    # 1. Enforce 100% closed 1px dark-ink outline across ALL items, relics, UI/gear/map icons, events
    outline_count = 0
    for folder in ["items", "relics", "events", "symbols"]:
        for p in sorted((SPRITES / folder).glob("*.png")):
            enforce_outline_on_file(p, frames=1)
            outline_count += 1
    for p in sorted((SPRITES / "ui").glob("*.png")):
        if p.name.startswith("app_icon"):
            continue
        enforce_outline_on_file(p, frames=1)
        outline_count += 1
    for p in sorted((SPRITES / "ui" / "icons").glob("*.png")):
        enforce_outline_on_file(p, frames=1)
        outline_count += 1

    # 2. Revamp all 5 Hero Classes (32x32 -> 128x32 idle sheets + player_knight.png)
    heroes = {
        "class_ironclad_idle.png": draw_hero_ironclad,
        "class_stormcaller_idle.png": draw_hero_stormcaller,
        "class_gilded_rogue_idle.png": draw_hero_gilded_rogue,
        "class_paladin_idle.png": draw_hero_paladin,
        "class_warlock_idle.png": draw_hero_warlock,
    }
    for fname, fn in heroes.items():
        frames = [fn(i) for i in range(4)]
        save_sheet(frames, SPRITES / "characters" / "classes" / fname)
    draw_hero_ironclad(0).save(SPRITES / "characters" / "player_knight.png", "PNG")

    # 3. Revamp all 5 Bosses (48x48 static + 192x48 idle & action sheets)
    bosses = {
        "enemy_warden_boss": draw_boss_warden,
        "enemy_croupier_boss": draw_boss_croupier,
        "enemy_automaton_boss": draw_boss_automaton,
        "enemy_arch_croupier_boss": draw_boss_arch_croupier,
        "enemy_slotbound_sovereign_boss": draw_boss_sovereign,
    }
    for stem, fn in bosses.items():
        fn(0).save(SPRITES / "characters" / f"{stem}.png", "PNG")
        save_sheet([fn(i) for i in range(4)], SPRITES / "characters" / "idle" / f"{stem}_idle.png")
        save_sheet(make_action_frames(fn), SPRITES / "characters" / "action" / f"{stem}_action.png")

    # 4. Revamp 6 Featured Mobs (32x32 static + 128x32 idle & action sheets)
    mobs = {
        "enemy_raider": draw_mob_raider,
        "enemy_stalker": draw_mob_stalker,
        "enemy_scorpion": draw_mob_scorpion,
        "enemy_cultist": draw_mob_cultist,
        "enemy_boneguard": draw_mob_boneguard,
        "enemy_gilded_mimic": draw_mob_gilded_mimic,
    }
    for stem, fn in mobs.items():
        fn(0).save(SPRITES / "characters" / f"{stem}.png", "PNG")
        save_sheet([fn(i) for i in range(4)], SPRITES / "characters" / "idle" / f"{stem}_idle.png")
        save_sheet(make_action_frames(fn), SPRITES / "characters" / "action" / f"{stem}_action.png")

    # 5. Enforce 100% closed dark-ink outlines on remaining 7 mobs (static + idle + action)
    revamped_stems = set(bosses.keys()) | set(mobs.keys()) | {"player_knight"}
    rem_mobs = 0
    for p in sorted((SPRITES / "characters").glob("*.png")):
        if p.stem in revamped_stems:
            continue
        enforce_outline_on_file(p, frames=1)
        idle_p = SPRITES / "characters" / "idle" / f"{p.stem}_idle.png"
        act_p = SPRITES / "characters" / "action" / f"{p.stem}_action.png"
        if idle_p.exists():
            enforce_outline_on_file(idle_p, frames=4)
        if act_p.exists():
            enforce_outline_on_file(act_p, frames=4)
        rem_mobs += 1

    print(f"Revamp complete: {outline_count} icons/items outlined, 5 heroes (32x32), 5 bosses (48x48), 6 featured mobs (32x32), {rem_mobs} remaining mobs outlined.")


if __name__ == "__main__":
    main()
