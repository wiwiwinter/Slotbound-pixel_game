"""Generate sculpted 16-bit UI hardware matching devils_gamble_battle_ui_mockup_v2 & pointed Menu plaques:
1. slot_cabinet_chassis.png (348x254): unified 3D bronze-and-iron slot machine chassis with crown,
   riveted side walls, 3-reel brass bezel + curved vertical dividers, and angled beveled steel control deck.
2. top_hud_bar.png (348x50): unified riveted bronze-and-iron top HUD bar.
3. wood_ribbon_bar.png (348x28): carved dark-oak curled scroll ribbon for ROOMS / BOSS / MAP.
4. equip_dock_bar.png (348x66): unified riveted bronze-and-iron equipment dock rail.
5. menu_filigree_top.png / menu_filigree_bot.png: sculpted gold filigree scroll ornaments.
6. Chamfered hexagonal bronze-and-iron plaque buttons with pointed diamond end-caps (64x44, 16px slice).
7. Upgraded crisp beveled 16-bit HUD icons (coin, shield, heart, settings_gear).
"""
from __future__ import annotations

import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"
KIT_DIR = SPRITES / "ui" / "kit"
FRAMES_DIR = SPRITES / "ui" / "frames"
UI_DIR = SPRITES / "ui"

INK = (20, 15, 28, 255)


def hx(s: str, a: int = 255) -> tuple[int, int, int, int]:
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def rf(px, W: int, H: int, x0: int, y0: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(H, y0 + h)):
        for x in range(max(0, x0), min(W, x0 + w)):
            px[x, y] = col


def draw_rivet(px, W: int, H: int, cx: int, cy: int) -> None:
    rf(px, W, H, cx - 2, cy - 2, 5, 5, INK)
    rf(px, W, H, cx - 1, cy - 1, 3, 3, hx("#C99642"))
    if 0 <= cx - 1 < W and 0 <= cy - 1 < H:
        px[cx - 1, cy - 1] = hx("#FFF4B8")
    if 0 <= cx + 1 < W and 0 <= cy + 1 < H:
        px[cx + 1, cy + 1] = hx("#5E3E18")


def draw_beveled_plate(
    px,
    W: int,
    H: int,
    x0: int,
    y0: int,
    w: int,
    h: int,
    top_hex: str,
    bot_hex: str,
    rim_hi: str,
    rim_mid: str,
    rim_sh: str,
    rim_px: int = 3,
    rivets: bool = True,
) -> None:
    rf(px, W, H, x0, y0, w, h, INK)
    rf(px, W, H, x0 + 1, y0 + 1, w - 2, h - 2, hx(rim_mid))
    rf(px, W, H, x0 + 1, y0 + 1, w - 2, 1, hx(rim_hi))
    rf(px, W, H, x0 + 1, y0 + 1, 1, h - 2, hx(rim_hi))
    rf(px, W, H, x0 + 1, y0 + h - 2, w - 2, 1, hx(rim_sh))
    rf(px, W, H, x0 + w - 2, y0 + 1, 1, h - 2, hx(rim_sh))

    ix, iy = x0 + rim_px + 1, y0 + rim_px + 1
    iw, ih = w - (rim_px + 1) * 2, h - (rim_px + 1) * 2
    if iw > 2 and ih > 2:
        rf(px, W, H, ix - 1, iy - 1, iw + 2, ih + 2, INK)
        ct, cb = hx(top_hex), hx(bot_hex)
        for dy in range(ih):
            t = dy / max(1, ih - 1)
            c = (
                int(ct[0] + (cb[0] - ct[0]) * t),
                int(ct[1] + (cb[1] - ct[1]) * t),
                int(ct[2] + (cb[2] - ct[2]) * t),
                255,
            )
            rf(px, W, H, ix, iy + dy, iw, 1, c)
    if rivets and w >= 24 and h >= 20:
        for rx, ry in [
            (x0 + 5, y0 + 5),
            (x0 + w - 6, y0 + 5),
            (x0 + 5, y0 + h - 6),
            (x0 + w - 6, y0 + h - 6),
        ]:
            draw_rivet(px, W, H, rx, ry)


def build_slot_cabinet_chassis() -> None:
    """Unified 348x254 3D sculpted mechanical bronze-and-iron slot machine chassis."""
    W, H = 348, 254
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    # 1. Upper Crown Header Bar (y=4..44, x=6..342)
    draw_beveled_plate(px, W, H, 6, 4, 336, 40, "#463D4A", "#2A2430", "#FFE28A", "#B88438", "#5E3E18", rim_px=3, rivets=True)
    # Recessed dark-iron crown inner tray left (HOLD/REROLL) and right (5 GEMS)
    draw_beveled_plate(px, W, H, 16, 12, 122, 24, "#1C1722", "#26202E", "#7A5B32", "#4E3A24", "#9E7842", rim_px=1, rivets=False)
    draw_beveled_plate(px, W, H, 204, 10, 128, 28, "#1A1520", "#261F2E", "#FFE082", "#AD7C34", "#543816", rim_px=2, rivets=False)

    # 2. Main Vertical Cabinet Body (y=42..182, x=14..334)
    # Left & right riveted forged-iron side columns
    draw_beveled_plate(px, W, H, 14, 42, 320, 142, "#3E3C48", "#27252E", "#8A8696", "#595666", "#23212A", rim_px=3, rivets=False)
    for ry in range(56, 174, 22):
        draw_rivet(px, W, H, 22, ry)
        draw_rivet(px, W, H, 326, ry)
    # Ornate bronze corner caps where crown meets reel body
    draw_beveled_plate(px, W, H, 12, 40, 18, 16, "#C48E3A", "#7A521E", "#FFE28A", "#C48E3A", "#543612", rim_px=1, rivets=False)
    draw_beveled_plate(px, W, H, 318, 40, 18, 16, "#C48E3A", "#7A521E", "#FFE28A", "#C48E3A", "#543612", rim_px=1, rivets=False)

    # 3. Sculpted Antique-Brass Reel Window Frame (x=30..296, y=48..176)
    draw_beveled_plate(px, W, H, 30, 48, 266, 128, "#1A1412", "#140F10", "#FFE48F", "#C48E3A", "#5E3D16", rim_px=4, rivets=False)
    # Two curved vertical antique-brass reel dividers separating the 3 parchment drums!
    for div_x in (116, 204):
        rf(px, W, H, div_x, 52, 8, 120, INK)
        rf(px, W, H, div_x + 1, 52, 6, 120, hx("#B88438"))
        rf(px, W, H, div_x + 2, 52, 2, 120, hx("#FFE28A"))
        rf(px, W, H, div_x + 5, 52, 2, 120, hx("#5E3D16"))

    # 4. Angled 3D Beveled Forged-Iron Control Console Deck (y=178..252, x=4..344)
    # Sloped metallic trapezoid shelf widening from x=14..334 at y=178 to x=4..344 at y=228
    for dy in range(54):
        y = 178 + dy
        inset = max(4, int(14 - dy * 0.22))
        t = dy / 53.0
        # Top lip highlight then weathered steel slope
        if dy == 0:
            rf(px, W, H, inset, y, W - inset * 2, 1, INK)
        elif dy <= 2:
            rf(px, W, H, inset, y, W - inset * 2, 1, hx("#9C96A6"))
        else:
            c = (
                int(92 - 34 * t),
                int(86 - 34 * t),
                int(96 - 34 * t),
                255,
            )
            rf(px, W, H, inset, y, W - inset * 2, 1, c)
        # Side dark outline & bronze side rail
        px[inset, y] = INK
        px[inset + 1, y] = hx("#C48E3A")
        px[W - inset - 1, y] = INK
        px[W - inset - 2, y] = hx("#7A521E")

    # Bottom heavy iron bumper / base skirt (y=228..253, x=4..344)
    draw_beveled_plate(px, W, H, 4, 228, 340, 25, "#2C252E", "#1A151D", "#9E7842", "#634A28", "#2B1E12", rim_px=2, rivets=False)
    for rx in (16, 332):
        draw_rivet(px, W, H, rx, 218)

    im.save(KIT_DIR / "slot_cabinet_chassis.png", "PNG")


def build_top_hud_bar() -> None:
    """Unified 348x50 riveted bronze-and-iron Top HUD bar."""
    W, H = 348, 50
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    draw_beveled_plate(px, W, H, 0, 2, W, H - 4, "#3A313D", "#231D28", "#FFE28A", "#B88438", "#5E3D16", rim_px=3, rivets=True)
    im.save(KIT_DIR / "top_hud_bar.png", "PNG")


def build_wood_ribbon_bar() -> None:
    """Carved dark-oak scroll ribbon bar (348x28) with curled wooden ribbon ends."""
    W, H = 348, 28
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    # Curled scroll end tabs on far left & right
    draw_beveled_plate(px, W, H, 0, 4, 16, 22, "#4F3728", "#2E1E15", "#C4924A", "#8A6032", "#3D2614", rim_px=1, rivets=False)
    draw_beveled_plate(px, W, H, W - 16, 4, 16, 22, "#4F3728", "#2E1E15", "#C4924A", "#8A6032", "#3D2614", rim_px=1, rivets=False)
    # Main carved wood plank center
    draw_beveled_plate(px, W, H, 10, 1, W - 20, 24, "#543B2B", "#362419", "#E6B85C", "#9E6E36", "#452B16", rim_px=2, rivets=False)
    # Subtle horizontal wood grain streaks
    for gx in range(20, W - 20, 34):
        rf(px, W, H, gx, 7, 22, 1, hx("#6B4C38"))
        rf(px, W, H, gx + 8, 17, 18, 1, hx("#2B1B12"))
    im.save(KIT_DIR / "wood_ribbon_bar.png", "PNG")


def build_equip_dock_bar() -> None:
    """Unified 348x66 riveted bronze-and-iron Equipment Dock rail."""
    W, H = 348, 66
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    draw_beveled_plate(px, W, H, 0, 0, W, H, "#382E36", "#211A22", "#FFE28A", "#B88438", "#5E3D16", rim_px=3, rivets=True)
    im.save(KIT_DIR / "equip_dock_bar.png", "PNG")


def build_pointed_hex_plaque(
    bg_top: str,
    bg_bot: str,
    rim_hi: str,
    rim_mid: str,
    rim_sh: str,
    cap_hi: str,
    pressed: bool = False,
) -> Image.Image:
    """64x44 chamfered bronze-and-iron plaque with pointed diamond brass end-caps (16px L/R slice)."""
    W, H = 64, 44
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    c_top, c_bot = hx(bg_top), hx(bg_bot)
    c_rhi, c_rmid, c_rsh, c_chi = hx(rim_hi), hx(rim_mid), hx(rim_sh), hx(cap_hi)

    # Outer silhouette: pointed diamond bevels at left & right edges, chamfered corners
    def half_inset(y: int) -> int:
        # Center y=21.5 has inset 0 (diamond tip); top/bottom taper in cleanly
        cy = (H - 1) / 2.0
        dy = abs(y - cy)
        if dy <= 5.5:
            return int(dy)
        if y <= 4 or y >= H - 5:
            return 8
        return 5

    for y in range(1, H - 1):
        ins = half_inset(y)
        x0, x1 = ins, W - 1 - ins
        for x in range(x0, x1 + 1):
            is_outer = (y in (1, H - 2)) or (x in (x0, x1)) or (abs(x - x0) <= 1 and (y < 6 or y > H - 7))
            if is_outer:
                px[x, y] = INK
            elif y <= 4 or y >= H - 5 or x <= x0 + 4 or x >= x1 - 4:
                # Carved antique-brass frame & pointed end-caps
                if pressed:
                    px[x, y] = c_rsh if (y <= 4 or x <= x0 + 4) else c_rmid
                else:
                    if y <= 2 or x <= x0 + 2:
                        px[x, y] = c_rhi
                    elif y >= H - 3 or x >= x1 - 2:
                        px[x, y] = c_rsh
                    else:
                        px[x, y] = c_rmid
            elif y == 5 or y == H - 6 or x == x0 + 5 or x == x1 - 5:
                px[x, y] = INK
            else:
                t = (y - 6) / max(1, H - 13)
                col = (
                    int(c_top[0] + (c_bot[0] - c_top[0]) * t),
                    int(c_top[1] + (c_bot[1] - c_top[1]) * t),
                    int(c_top[2] + (c_bot[2] - c_top[2]) * t),
                    255,
                )
                px[x, y] = col

    # Close outer top/bottom outline
    for x in range(half_inset(1), W - half_inset(1)):
        px[x, 0] = INK
        px[x, H - 1] = INK

    # Glowing brass diamond studs on the left & right pointed tips
    for cx in (4, W - 5):
        cy = H // 2
        rf(px, W, H, cx - 1, cy - 1, 3, 3, c_chi)
        px[cx, cy] = hx("#FFFFFF") if not pressed else c_rhi

    return im


def build_filigree_ornaments() -> None:
    """Symmetrical 160x16 gold filigree crest for above/below the Main Menu button column."""
    W, H = 160, 16
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    cx = W // 2
    # Center diamond jewel
    for dy in range(-5, 6):
        hw = 5 - abs(dy)
        rf(px, W, H, cx - hw - 1, 8 + dy, (hw + 1) * 2 + 1, 1, INK)
    for dy in range(-4, 5):
        hw = 4 - abs(dy)
        c = hx("#FFE68A") if dy < 0 else hx("#C48E3A")
        rf(px, W, H, cx - hw, 8 + dy, hw * 2 + 1, 1, c)
    rf(px, W, H, cx - 1, 7, 3, 3, hx("#E65C38"))
    px[cx - 1, 7] = hx("#FFF4C2")
    # Symmetrical scroll wings (outline pass first, then gold highlight pass!)
    for sign in (-1, 1):
        for i in range(8, 66):
            x = cx + sign * i
            y = 10 - int(2.5 * math.sin((i - 8) * 0.14))
            rf(px, W, H, x - 1, y - 1, 3, 4, INK)
    for sign in (-1, 1):
        for i in range(8, 66):
            x = cx + sign * i
            y = 10 - int(2.5 * math.sin((i - 8) * 0.14))
            rf(px, W, H, x, y, 1, 2, hx("#FFE28A") if i < 36 else hx("#C48E3A"))
    im.save(KIT_DIR / "menu_filigree_top.png", "PNG")
    im.transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(KIT_DIR / "menu_filigree_bot.png", "PNG")


def upgrade_hud_icons() -> None:
    """Upgrade tiny 16x16 HUD icons (coin, shield, heart, settings_gear) to crisp beveled 16-bit style."""
    # 1. Beveled Gold Coin (16x16)
    c_im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    px = c_im.load()
    for y in range(16):
        for x in range(16):
            d = math.hypot(x - 7.5, y - 7.5)
            if d <= 6.8:
                if d > 5.7:
                    px[x, y] = INK
                elif d > 4.4:
                    px[x, y] = hx("#FFF0A0") if (x + y) < 15 else hx("#9E6216")
                else:
                    px[x, y] = hx("#F5B82E") if x < 9 else hx("#D48C1C")
    rf(px, 16, 16, 7, 5, 2, 6, hx("#FFF6C4"))
    c_im.save(UI_DIR / "icon_coin.png", "PNG")

    # 2. Beveled Steel Shield (16x16)
    s_im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    spx = s_im.load()
    for y in range(2, 15):
        hw = 5 if y < 9 else max(1, 5 - (y - 8))
        for x in range(8 - hw - 1, 8 + hw + 1):
            if y == 2 or x in (8 - hw - 1, 8 + hw) or y == 14:
                spx[x, y] = INK
            elif y == 3 or x == 8 - hw or x == 8 + hw - 1:
                spx[x, y] = hx("#D6DCE6") if x < 8 else hx("#737B8C")
            else:
                spx[x, y] = hx("#A8B4C4") if x < 8 else hx("#646E80")
    s_im.save(UI_DIR / "icon_shield.png", "PNG")

    # 3. Beveled Antique-Brass Settings Gear (16x16)
    g_im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    gpx = g_im.load()
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            tooth = 1.4 if math.cos(ang * 8.0) > 0.25 else 0.0
            if 2.3 <= d <= 5.6 + tooth:
                if d > 4.7 + tooth or d < 3.1:
                    gpx[x, y] = INK
                else:
                    gpx[x, y] = hx("#FFE28A") if (x + y) < 15 else hx("#9E6B28")
    g_im.save(UI_DIR / "icon_settings_gear.png", "PNG")


def main() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)

    build_slot_cabinet_chassis()
    build_top_hud_bar()
    build_wood_ribbon_bar()
    build_equip_dock_bar()
    build_filigree_ornaments()
    upgrade_hud_icons()

    # Pointed hexagonal diamond-capped plaques (64x44, 16px L/R slice)
    build_pointed_hex_plaque("#F0B43A", "#C47E1A", "#FFF6B8", "#E6B042", "#7A4A12", "#FFFFFF").save(
        FRAMES_DIR / "btn_gold_normal.png", "PNG"
    )
    build_pointed_hex_plaque("#FFCC54", "#D99224", "#FFFFFF", "#FFD86B", "#945C16", "#FFFFFF").save(
        FRAMES_DIR / "btn_gold_hover.png", "PNG"
    )
    build_pointed_hex_plaque("#B87818", "#945C12", "#D99E38", "#8C5414", "#4A2B0C", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_gold_pressed.png", "PNG"
    )
    build_pointed_hex_plaque("#4E4B59", "#35323E", "#F0C468", "#AD7E38", "#573D1A", "#FFF2B8").save(
        FRAMES_DIR / "btn_stone_normal.png", "PNG"
    )
    build_pointed_hex_plaque("#615E70", "#444152", "#FFE694", "#C99642", "#6B4B1E", "#FFFFFF").save(
        FRAMES_DIR / "btn_stone_hover.png", "PNG"
    )
    build_pointed_hex_plaque("#32303C", "#24222C", "#9E7434", "#664A22", "#362510", "#D9A84E", pressed=True).save(
        FRAMES_DIR / "btn_stone_pressed.png", "PNG"
    )
    build_pointed_hex_plaque("#9E2632", "#721822", "#FFE28A", "#C48E3A", "#5E3B18", "#FFF5BD").save(
        FRAMES_DIR / "btn_crimson_normal.png", "PNG"
    )
    build_pointed_hex_plaque("#721822", "#541018", "#C48E3A", "#7D5622", "#3D250E", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_crimson_pressed.png", "PNG"
    )
    build_pointed_hex_plaque("#8A6236", "#5E4020", "#FFE48F", "#C99642", "#593B18", "#FFF5BD").save(
        FRAMES_DIR / "btn_arcane_normal.png", "PNG"
    )
    build_pointed_hex_plaque("#5E4020", "#422B14", "#C48E3A", "#7D5622", "#38220D", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_arcane_pressed.png", "PNG"
    )

    print("Built sculpted Slot Chassis, Top HUD bar, Wood Ribbon, Equip Dock, Pointed Hex Plaques, Filigree & HUD Icons.")


if __name__ == "__main__":
    main()
