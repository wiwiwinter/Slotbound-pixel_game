"""Regenerate all Devil's Gamble GitHub README showcase GIFs & banners using live v2.11.0 16-bit assets.

Outputs:
  - docs/media/heroes_showcase.gif   (5 animated 16-bit Hero Classes on Dark-Oak & Gold showcase stage)
  - docs/media/bosses_showcase.gif   (All 5 multi-phase Floor Bosses with breathing anim & aura sparks)
  - docs/media/legendary_items.png   (5 Legendary items inside Hammered Gold Sockets)
  - docs/media/slot_spin_demo.gif    (Live 16-bit Slot Cabinet + 12-frame Lever Pull + 3x WILD Jackpot!)
"""
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
MEDIA = ROOT / "docs" / "media"
SPRITES = ROOT / "assets" / "sprites"
MEDIA.mkdir(parents=True, exist_ok=True)

INK = (20, 15, 28, 255)
BG_DARK = (22, 16, 32, 255)
GOLD_LO = (158, 102, 28, 255)
GOLD_HI = (252, 212, 92, 255)
CRIM_LO = (142, 32, 46, 255)
CRIM_HI = (232, 82, 78, 255)


def draw_9slice(dst: Image.Image, tex: Image.Image, x: int, y: int, w: int, h: int, m: int = 12) -> None:
    """Clean nearest-neighbor 9-slice blit."""
    tw, th = tex.size
    # Corners
    dst.alpha_composite(tex.crop((0, 0, m, m)), (x, y))
    dst.alpha_composite(tex.crop((tw - m, 0, tw, m)), (x + w - m, y))
    dst.alpha_composite(tex.crop((0, th - m, m, th)), (x, y + h - m))
    dst.alpha_composite(tex.crop((tw - m, th - m, tw, th)), (x + w - m, y + h - m))
    # Edges
    top = tex.crop((m, 0, tw - m, m)).resize((max(1, w - 2 * m), m), Image.Resampling.NEAREST)
    bot = tex.crop((m, th - m, tw - m, th)).resize((max(1, w - 2 * m), m), Image.Resampling.NEAREST)
    lft = tex.crop((0, m, m, th - m)).resize((m, max(1, h - 2 * m)), Image.Resampling.NEAREST)
    rgt = tex.crop((tw - m, m, tw, th - m)).resize((m, max(1, h - 2 * m)), Image.Resampling.NEAREST)
    dst.alpha_composite(top, (x + m, y))
    dst.alpha_composite(bot, (x + m, y + h - m))
    dst.alpha_composite(lft, (x, y + m))
    dst.alpha_composite(rgt, (x + w - m, y + m))
    # Center tiled
    tile = tex.crop((m, m, tw - m, th - m))
    cw, ch = tile.size
    for yy in range(y + m, y + h - m, ch):
        for xx in range(x + m, x + w - m, cw):
            bw = min(cw, (x + w - m) - xx)
            bh = min(ch, (y + h - m) - yy)
            dst.alpha_composite(tile.crop((0, 0, bw, bh)), (xx, yy))


def load_tex(rel: str) -> Image.Image:
    return Image.open(SPRITES / rel).convert("RGBA")


def build_heroes_gif() -> None:
    """5 animated 4-frame 16-bit Hero Classes in a Hewn Stone & Gold Showcase Frame."""
    chassis = load_tex("ui/kit/slot_cabinet_chassis.png")
    well = load_tex("ui/frames/panel_recessed_well.png")
    heroes = [
        ("characters/classes/class_ironclad_idle.png", (158, 197, 255, 255)),
        ("characters/classes/class_gilded_rogue_idle.png", (255, 217, 102, 255)),
        ("characters/classes/class_stormcaller_idle.png", (111, 227, 255, 255)),
        ("characters/classes/class_paladin_idle.png", (255, 240, 168, 255)),
        ("characters/classes/class_warlock_idle.png", (217, 140, 255, 255)),
    ]
    sheets = []
    for path, col in heroes:
        sh = load_tex(path)
        fw = sh.width // 4
        frames = [sh.crop((i * fw, 0, (i + 1) * fw, sh.height)) for i in range(4)]
        sheets.append((frames, col))

    W, H = 560, 148
    out_frames = []
    for fi in range(8):
        canvas = Image.new("RGBA", (W, H), BG_DARK)
        draw_9slice(canvas, chassis, 0, 0, W, H, 10)
        draw_9slice(canvas, well, 14, 14, W - 28, H - 28, 12)
        draw = ImageDraw.Draw(canvas)

        slot_w = (W - 44) // 5
        for idx, (hframes, accent) in enumerate(sheets):
            cx = 22 + idx * slot_w + slot_w // 2
            # Subtle ground shadow
            draw.ellipse((cx - 26, H - 38, cx + 26, H - 26), fill=(12, 8, 18, 150))
            # Accent nameplate bar under hero
            draw.rectangle((cx - 32, H - 25, cx + 32, H - 20), fill=INK)
            draw.rectangle((cx - 31, H - 24, cx + 31, H - 21), fill=accent)
            # Hero sprite (2x crisp scale, staggered animation phase)
            fr = hframes[(fi + idx) % 4]
            scale = 2
            sw, sh_h = fr.width * scale, fr.height * scale
            spr = fr.resize((sw, sh_h), Image.Resampling.NEAREST)
            canvas.alpha_composite(spr, (cx - sw // 2, H - 32 - sh_h))

        out_frames.append(canvas.convert("P", palette=Image.Palette.ADAPTIVE, colors=255))

    out_frames[0].save(
        MEDIA / "heroes_showcase.gif",
        save_all=True,
        append_images=out_frames[1:],
        duration=170,
        loop=0,
        disposal=2,
    )
    print("Saved docs/media/heroes_showcase.gif")


def build_bosses_gif() -> None:
    """All 5 multi-phase Floor Bosses on a Crimson-Oak & Obsidian Showcase Stage."""
    chassis = load_tex("ui/kit/slot_cabinet_chassis.png")
    well_crim = load_tex("ui/frames/panel_recessed_well_crimson.png")
    bosses = [
        ("characters/enemy_warden_boss.png", (238, 92, 82, 255)),
        ("characters/enemy_automaton_boss.png", (255, 214, 96, 255)),
        ("characters/enemy_croupier_boss.png", (192, 128, 255, 255)),
        ("characters/enemy_arch_croupier_boss.png", (122, 218, 255, 255)),
        ("characters/enemy_slotbound_sovereign_boss.png", (255, 118, 168, 255)),
    ]
    loaded = [(load_tex(p), col) for p, col in bosses]

    W, H = 560, 156
    out_frames = []
    for fi in range(8):
        canvas = Image.new("RGBA", (W, H), BG_DARK)
        draw_9slice(canvas, chassis, 0, 0, W, H, 10)
        draw_9slice(canvas, well_crim, 14, 14, W - 28, H - 28, 12)
        draw = ImageDraw.Draw(canvas)

        slot_w = (W - 44) // 5
        for idx, (bspr, accent) in enumerate(loaded):
            cx = 22 + idx * slot_w + slot_w // 2
            bob = int(round(math.sin((fi / 8.0) * math.tau + idx * 1.1) * 2.0))
            draw.ellipse((cx - 30, H - 38, cx + 30, H - 26), fill=(12, 8, 18, 165))
            # Accent bar
            draw.rectangle((cx - 34, H - 25, cx + 34, H - 20), fill=INK)
            draw.rectangle((cx - 33, H - 24, cx + 33, H - 21), fill=accent)
            # Fit boss cleanly to ~88px height using nearest-neighbor
            scale = 2 if bspr.height <= 48 else 1
            if bspr.height > 88:
                sw = int(round(bspr.width * (84.0 / bspr.height)))
                sh_h = 84
            else:
                sw, sh_h = bspr.width * scale, bspr.height * scale
            spr = bspr.resize((sw, sh_h), Image.Resampling.NEAREST)
            canvas.alpha_composite(spr, (cx - sw // 2, H - 31 - sh_h + bob))
            # Floating boss ember spark
            sy = 26 + ((fi * 3 + idx * 7) % 18)
            sx = cx + (18 if (idx % 2 == 0) else -18)
            draw.rectangle((sx, sy, sx + 2, sy + 2), fill=accent)

        out_frames.append(canvas.convert("P", palette=Image.Palette.ADAPTIVE, colors=255))

    out_frames[0].save(
        MEDIA / "bosses_showcase.gif",
        save_all=True,
        append_images=out_frames[1:],
        duration=160,
        loop=0,
        disposal=2,
    )
    print("Saved docs/media/bosses_showcase.gif")


def build_legendary_items_png() -> None:
    """5 Legendary items framed in Hammered Gold Sockets on Hewn Stone & Brass-Oak."""
    chassis = load_tex("ui/kit/slot_cabinet_chassis.png")
    well_gold = load_tex("ui/frames/panel_recessed_well_gold.png")
    socket = load_tex("ui/frames/socket_gold_active.png")
    items = [
        "items/wpn_excalibur_seven.png",
        "items/wpn_thunderlord_scepter.png",
        "items/arm_sovereign_aegis.png",
        "items/acc_crown_of_fortune.png",
        "items/con_elixir_of_destiny.png",
    ]

    W, H = 520, 122
    canvas = Image.new("RGBA", (W, H), BG_DARK)
    draw_9slice(canvas, chassis, 0, 0, W, H, 10)
    draw_9slice(canvas, well_gold, 14, 14, W - 28, H - 28, 12)

    sock_sz = 72
    gap = 16
    total_w = 5 * sock_sz + 4 * gap
    x0 = (W - total_w) // 2
    y0 = (H - sock_sz) // 2
    for idx, ipath in enumerate(items):
        sx = x0 + idx * (sock_sz + gap)
        draw_9slice(canvas, socket, sx, y0, sock_sz, sock_sz, 8)
        itex = load_tex(ipath)
        scale = max(1, min(2, 48 // max(1, itex.height)))
        sw, sh = itex.width * scale, itex.height * scale
        spr = itex.resize((sw, sh), Image.Resampling.NEAREST)
        canvas.alpha_composite(spr, (sx + (sock_sz - sw) // 2, y0 + (sock_sz - sh) // 2))

    canvas.save(MEDIA / "legendary_items.png")
    print("Saved docs/media/legendary_items.png")


def build_slot_spin_demo_gif() -> None:
    """Animated 16-bit Slot Cabinet Demo with 12-frame Mechanical Lever Pull & 3x WILD Jackpot!"""
    chassis = load_tex("ui/kit/slot_cabinet_chassis.png")
    well = load_tex("ui/frames/panel_recessed_well.png")
    well_gold = load_tex("ui/frames/panel_recessed_well_gold.png")
    lever_sheet = load_tex("ui/kit/lever_anim_sheet.png")  # 12 frames x (48x108)
    lever_frames = [lever_sheet.crop((i * 48, 0, (i + 1) * 48, 108)) for i in range(12)]

    sym_names = ["sword", "shield", "gold", "heart", "lightning", "potion", "diamond", "wild", "skull"]
    syms = {n: load_tex(f"symbols/sym_{n}.png").resize((40, 40), Image.Resampling.NEAREST) for n in sym_names}
    reel_strips = [
        ["shield", "sword", "potion", "gold", "wild", "diamond", "heart", "wild"],
        ["gold", "lightning", "heart", "skull", "wild", "sword", "shield", "wild"],
        ["diamond", "potion", "sword", "lightning", "wild", "gold", "heart", "wild"],
    ]

    W, H = 360, 184
    out_frames = []
    # 22-frame loop:
    # 0..5: lever pulls down -> reels accelerate
    # 6..14: reels spin and lock sequentially (reel 0 at f10, reel 1 at f12, reel 2 at f14 -> 3x WILD!)
    # 15..21: GOLDEN GRAND JACKPOT flash & sparkle hold!
    lever_seq = [0, 2, 5, 8, 10, 11, 9, 6, 3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    stop_frame = [10, 12, 14]

    for fi in range(22):
        is_jp = fi >= 15
        canvas = Image.new("RGBA", (W, H), BG_DARK)
        draw_9slice(canvas, chassis, 0, 0, W, H, 10)
        # Recessed reel window (switches to Brass-Oak on Jackpot!)
        win_x, win_y, win_w, win_h = 18, 22, 268, 140
        draw_9slice(canvas, well_gold if (is_jp and fi % 2 == 1) else well, win_x, win_y, win_w, win_h, 12)
        draw = ImageDraw.Draw(canvas)

        # 3 Reel Columns
        col_w = 78
        for r in range(3):
            rx = win_x + 14 + r * (col_w + 4)
            ry = win_y + 12
            rh = win_h - 24
            # Warm cream-parchment reel drum backing (center bright, top/bottom shaded)
            draw.rectangle((rx, ry, rx + col_w - 1, ry + rh - 1), fill=(38, 26, 22, 255))
            draw.rectangle((rx + 2, ry + 2, rx + col_w - 3, ry + rh - 3), fill=(92, 68, 46, 255))
            draw.rectangle((rx + 2, ry + 32, rx + col_w - 3, ry + rh - 33), fill=(238, 212, 154, 255))
            if is_jp and fi % 2 == 1:
                draw.rectangle((rx + 2, ry + 32, rx + col_w - 3, ry + rh - 33), fill=(255, 240, 178, 255))

            strip = reel_strips[r]
            if fi < 2:
                # Idle pre-spin: Sword | Lightning | Diamond
                center_idx = 1
            elif fi < stop_frame[r]:
                # Spinning fast!
                center_idx = (fi * 2 + r * 3) % len(strip)
            else:
                # Locked on WILD (index 4)!
                center_idx = 4

            top_sym = syms[strip[(center_idx - 1) % len(strip)]]
            mid_sym = syms[strip[center_idx]]
            bot_sym = syms[strip[(center_idx + 1) % len(strip)]]
            # Slight vertical bounce on lock frame
            dy = 4 if fi == stop_frame[r] else 0
            # Top & bottom dimmed slightly by cropping into drum window
            sx = rx + (col_w - 40) // 2
            canvas.alpha_composite(top_sym.crop((0, 10, 40, 40)), (sx, ry + 2 + dy))
            canvas.alpha_composite(mid_sym, (sx, ry + 38 + dy))
            canvas.alpha_composite(bot_sym.crop((0, 0, 40, 30)), (sx, ry + 84 + dy))

        # Golden center payline bar
        py = win_y + win_h // 2
        line_col = (255, 246, 186, 255) if is_jp else (238, 188, 66, 220)
        draw.rectangle((win_x + 8, py - 1, win_x + win_w - 9, py + 1), fill=line_col)

        # 12-Frame Mechanical Lever mounted on right chassis wall!
        lf = lever_frames[lever_seq[fi]]
        canvas.alpha_composite(lf, (296, 38))

        # Golden Jackpot sparkle stars on frames 15..21
        if is_jp:
            stars = [(44, 34), (146, 28), (244, 36), (60, 142), (168, 146), (256, 138)]
            for si, (stx, sty) in enumerate(stars):
                if (fi + si) % 2 == 0:
                    draw.rectangle((stx - 4, sty, stx + 4, sty + 1), fill=(255, 250, 200, 255))
                    draw.rectangle((stx, sty - 4, stx + 1, sty + 4), fill=(255, 250, 200, 255))

        out_frames.append(canvas.convert("P", palette=Image.Palette.ADAPTIVE, colors=255))

    durations = [100] * 15 + [140] * 7
    out_frames[0].save(
        MEDIA / "slot_spin_demo.gif",
        save_all=True,
        append_images=out_frames[1:],
        duration=durations,
        loop=0,
        disposal=2,
    )
    print("Saved docs/media/slot_spin_demo.gif")


def main() -> None:
    build_heroes_gif()
    build_bosses_gif()
    build_legendary_items_png()
    build_slot_spin_demo_gif()


if __name__ == "__main__":
    main()
