"""Generate compact beveled rectangular riveted button plaques (no clipping on narrow buttons!),
dedicated Main Menu pointed hex plaques, square active gold socket, and articulated brass lever parts.
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FRAMES_DIR = ROOT / "assets" / "sprites" / "ui" / "frames"
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"
INK = (20, 15, 28, 255)


def hx(s: str, a: int = 255) -> tuple[int, int, int, int]:
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def rf(px, W: int, H: int, x0: int, y0: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(H, y0 + h)):
        for x in range(max(0, x0), min(W, x0 + w)):
            px[x, y] = col


def make_compact_riveted_btn(
    bg_top: str,
    bg_bot: str,
    rim_hi: str,
    rim_mid: str,
    rim_sh: str,
    stud: str,
    pressed: bool = False,
) -> Image.Image:
    """48x44 clean chamfered rectangular bronze-and-iron button (8px slice, zero text clipping!)."""
    W, H = 48, 44
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    ct, cb = hx(bg_top), hx(bg_bot)
    rhi, rmid, rsh, cst = hx(rim_hi), hx(rim_mid), hx(rim_sh), hx(stud)

    # 1px chamfered outer ink outline
    rf(px, W, H, 2, 0, W - 4, H, INK)
    rf(px, W, H, 1, 1, W - 2, H - 2, INK)
    rf(px, W, H, 0, 2, W, H - 4, INK)

    # 3px beveled antique-brass rim
    rf(px, W, H, 2, 1, W - 4, H - 2, rmid)
    rf(px, W, H, 1, 2, W - 2, H - 4, rmid)
    if pressed:
        rf(px, W, H, 2, 1, W - 4, 2, rsh)
        rf(px, W, H, 1, 2, 2, H - 4, rsh)
        rf(px, W, H, 2, H - 2, W - 4, 1, rhi)
    else:
        rf(px, W, H, 2, 1, W - 4, 2, rhi)
        rf(px, W, H, 1, 2, 2, H - 4, rhi)
        rf(px, W, H, 2, H - 3, W - 4, 2, rsh)
        rf(px, W, H, W - 3, 2, 2, H - 4, rsh)

    # 1px recessed inner ink groove
    rf(px, W, H, 4, 4, W - 8, H - 8, INK)

    # Smooth vertical gradient body (5..W-6, 5..H-6)
    for y in range(5, H - 5):
        t = (y - 5) / max(1, H - 11)
        col = (
            int(ct[0] + (cb[0] - ct[0]) * t),
            int(ct[1] + (cb[1] - ct[1]) * t),
            int(ct[2] + (cb[2] - ct[2]) * t),
            255,
        )
        rf(px, W, H, 5, y, W - 10, 1, col)

    # Subtle top inner glint & bottom shadow lip
    if not pressed:
        rf(px, W, H, 5, 5, W - 10, 1, rhi)
        rf(px, W, H, 5, H - 6, W - 10, 1, rsh)

    # Tiny crisp 2x2 corner brass studs inside the 8px corner margin
    for sx, sy in [(2, 2), (W - 4, 2), (2, H - 4), (W - 4, H - 4)]:
        rf(px, W, H, sx, sy, 2, 2, cst)
        px[sx + 1, sy + 1] = rsh

    return im


def make_square_active_gold_socket() -> Image.Image:
    """48x48 square riveted antique-gold socket for active Equipment Dock & Shop Grid selection."""
    return make_compact_riveted_btn("#F0B43A", "#C47E1A", "#FFF6B8", "#E6B042", "#7A4A12", "#FFFFFF")


def build_articulated_lever_parts() -> None:
    """Create stationary bolted brass wall mount (24x56) and glossy red ball knob (18x18) for 60fps lever physics."""
    # 1. Bolted brass wall mount (24x56)
    W, H = 24, 56
    m = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = m.load()
    # Vertical bronze mounting flange on left edge (x=2..12, y=4..52)
    rf(px, W, H, 2, 4, 10, 48, INK)
    rf(px, W, H, 3, 5, 8, 46, hx("#AD7C34"))
    rf(px, W, H, 3, 5, 3, 46, hx("#FFE28A"))
    rf(px, W, H, 9, 5, 2, 46, hx("#5E3D16"))
    # Top & bottom mounting bolts
    for by in (10, 44):
        rf(px, W, H, 5, by, 4, 4, INK)
        rf(px, W, H, 6, by + 1, 2, 2, hx("#FFF4B8"))
    # Rounded brass pivot drum housing (center at x=13, y=28)
    for y in range(14, 43):
        for x in range(8, 22):
            d = math.hypot((x - 13.0) * 1.1, (y - 28.0) * 0.72)
            if d <= 9.5:
                if d > 8.4:
                    px[x, y] = INK
                elif d > 6.6:
                    px[x, y] = hx("#FFE28A") if y < 28 else hx("#5E3D16")
                else:
                    px[x, y] = hx("#C99642") if x < 15 else hx("#8C5E22")
    m.save(KIT_DIR / "lever_mount.png", "PNG")

    # 2. Glossy crimson sphere knob (18x18)
    S = 18
    k = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    kpx = k.load()
    cx = cy = 8.5
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy)
            if d <= 7.8:
                if d > 6.7:
                    kpx[x, y] = INK
                else:
                    hl = math.hypot(x - 6.0, y - 5.5)
                    if hl < 2.2:
                        kpx[x, y] = hx("#FFF0C8")
                    elif hl < 4.0:
                        kpx[x, y] = hx("#E83B44")
                    elif d > 5.0 and (x + y) > 17:
                        kpx[x, y] = hx("#5C0F1C")
                    else:
                        kpx[x, y] = hx("#B81D2C")
    k.save(KIT_DIR / "lever_knob.png", "PNG")


def main() -> None:
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    KIT_DIR.mkdir(parents=True, exist_ok=True)

    # Preserve current pointed hex plaques as dedicated Main Menu btn_hex_*.png before overwriting defaults!
    for base in [
        "btn_gold_normal", "btn_gold_hover", "btn_gold_pressed",
        "btn_stone_normal", "btn_stone_hover", "btn_stone_pressed",
    ]:
        src = FRAMES_DIR / f"{base}.png"
        dst = FRAMES_DIR / f"{base.replace('btn_', 'btn_hex_')}.png"
        if src.exists():
            im = Image.open(src)
            if im.size == (64, 44):
                im.save(dst, "PNG")

    # Overwrite default compact buttons with clean beveled rectangular riveted plaques (48x44, 8px slice)
    make_compact_riveted_btn("#F0B43A", "#C47E1A", "#FFF6B8", "#E6B042", "#7A4A12", "#FFFFFF").save(FRAMES_DIR / "btn_gold_normal.png", "PNG")
    make_compact_riveted_btn("#FFCC54", "#D99224", "#FFFFFF", "#FFD86B", "#945C16", "#FFFFFF").save(FRAMES_DIR / "btn_gold_hover.png", "PNG")
    make_compact_riveted_btn("#B87818", "#945C12", "#D99E38", "#8C5414", "#4A2B0C", "#FFE082", pressed=True).save(FRAMES_DIR / "btn_gold_pressed.png", "PNG")

    make_compact_riveted_btn("#464354", "#2E2C38", "#F0C468", "#AD7E38", "#573D1A", "#FFF2B8").save(FRAMES_DIR / "btn_stone_normal.png", "PNG")
    make_compact_riveted_btn("#585568", "#3D3A4A", "#FFE694", "#C99642", "#6B4B1E", "#FFFFFF").save(FRAMES_DIR / "btn_stone_hover.png", "PNG")
    make_compact_riveted_btn("#2C2A36", "#201E28", "#9E7434", "#664A22", "#362510", "#D9A84E", pressed=True).save(FRAMES_DIR / "btn_stone_pressed.png", "PNG")

    make_compact_riveted_btn("#9E2632", "#721822", "#FFE28A", "#C48E3A", "#5E3B18", "#FFF5BD").save(FRAMES_DIR / "btn_crimson_normal.png", "PNG")
    make_compact_riveted_btn("#721822", "#541018", "#C48E3A", "#7D5622", "#3D250E", "#FFE082", pressed=True).save(FRAMES_DIR / "btn_crimson_pressed.png", "PNG")

    make_compact_riveted_btn("#8A6236", "#5E4020", "#FFE48F", "#C99642", "#593B18", "#FFF5BD").save(FRAMES_DIR / "btn_arcane_normal.png", "PNG")
    make_compact_riveted_btn("#5E4020", "#422B14", "#C48E3A", "#7D5622", "#38220D", "#FFE082", pressed=True).save(FRAMES_DIR / "btn_arcane_pressed.png", "PNG")

    # New cohesive Emerald-rimmed dark-iron plaque for Reel Upgrades & Rest study!
    make_compact_riveted_btn("#234A3C", "#16332A", "#8CF2B0", "#3FA86E", "#195236", "#D6FFE6").save(FRAMES_DIR / "btn_emerald_normal.png", "PNG")
    make_compact_riveted_btn("#18362C", "#10241E", "#58C988", "#2B7A4F", "#123824", "#8CF2B0", pressed=True).save(FRAMES_DIR / "btn_emerald_pressed.png", "PNG")

    make_square_active_gold_socket().save(FRAMES_DIR / "socket_gold_active.png", "PNG")
    build_articulated_lever_parts()
    print("Built compact riveted plaques, btn_hex Main Menu plaques, emerald plaques, active gold socket & articulated lever parts.")


if __name__ == "__main__":
    main()
