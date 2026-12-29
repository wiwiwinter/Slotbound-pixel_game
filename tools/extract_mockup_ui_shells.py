"""Extract true RGBA alpha-cutout painted bronze-and-iron UI shells from the reference mockup
(devils_gamble_battle_ui_mockup_v2) at 360x640 scale so Godot's live HUD, crystal HP bars,
2.5D cylindrical reels, sculpted deck buttons, and 60fps painted lever align 1:1 with zero
double boxes and zero black mask artifacts.
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"
MOCKUP_PATH = Path(
    r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33\.user_uploaded\media_1798518257554_63fe40f9.jpg"
)


def rf(px, W: int, H: int, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
    for y in range(max(0, y0), min(H, y1)):
        for x in range(max(0, x0), min(W, x1)):
            px[x, y] = col


def fill_grad(
    px, W: int, H: int, x0: int, y0: int, x1: int, y1: int, top: tuple[int, int, int], bot: tuple[int, int, int]
) -> None:
    hh = max(1, y1 - y0 - 1)
    for y in range(max(0, y0), min(H, y1)):
        t = (y - y0) / hh
        c = (
            int(top[0] + (bot[0] - top[0]) * t),
            int(top[1] + (bot[1] - top[1]) * t),
            int(top[2] + (bot[2] - top[2]) * t),
            255,
        )
        for x in range(max(0, x0), min(W, x1)):
            px[x, y] = c


def quantize_16bit(im: Image.Image, colors: int = 48) -> Image.Image:
    rgba = im.convert("RGBA")
    alpha = rgba.getchannel("A")
    rgb = rgba.convert("RGB")
    q = rgb.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
    q.putalpha(alpha)
    return q


def clean_button_plate(im: Image.Image, pad_x: int, pad_y: int, top_c: tuple[int, int, int], bot_c: tuple[int, int, int]) -> Image.Image:
    out = im.copy()
    w, h = out.size
    px = out.load()
    fill_grad(px, w, h, pad_x, pad_y, w - pad_x, h - pad_y, top_c, bot_c)
    return quantize_16bit(out, 24)


def extract_all_shells() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    base = Image.open(MOCKUP_PATH).convert("RGBA").resize((360, 640), Image.Resampling.LANCZOS)

    # 1. Flowing Painted Top HUD Bar (348x52)
    hud = base.crop((0, 0, 360, 56)).copy()
    hpx = hud.load()
    # Hollow shield area cleanly so live 1F heater shield sits flush
    fill_grad(hpx, 360, 56, 14, 6, 72, 54, (40, 32, 42), (24, 19, 28))
    # Hollow HP bar trough & HP caption lip cleanly
    fill_grad(hpx, 360, 56, 76, 15, 188, 37, (22, 17, 26), (30, 23, 34))
    fill_grad(hpx, 360, 56, 90, 38, 172, 52, (36, 28, 32), (26, 20, 24))
    # Hollow Gold & Block recessed iron wells cleanly
    fill_grad(hpx, 360, 56, 200, 15, 255, 39, (26, 20, 28), (20, 16, 22))
    fill_grad(hpx, 360, 56, 263, 15, 312, 39, (26, 20, 28), (20, 16, 22))
    # Hollow right bronze gear socket interior cleanly (keep its sculpted bronze frame!)
    fill_grad(hpx, 360, 56, 320, 16, 343, 39, (28, 22, 28), (20, 16, 22))
    quantize_16bit(hud.resize((348, 52), Image.Resampling.LANCZOS), 40).save(KIT_DIR / "top_hud_bar.png", "PNG")

    # 2. Painted Curled Dark-Oak Wood Ribbon Bar (348x30)
    rib = base.crop((6, 66, 354, 102)).copy()
    clean_wood = rib.crop((28, 6, 76, 30))
    for paste_x in range(76, 322, 46):
        w_slice = min(48, 322 - paste_x)
        rib.paste(clean_wood.crop((0, 0, w_slice, 24)), (paste_x, 6))
    quantize_16bit(rib.resize((348, 30), Image.Resampling.LANCZOS), 32).save(KIT_DIR / "wood_ribbon_bar.png", "PNG")

    # 3. Painted Weathered Bronze Battle Arena Frame (348x164, 100% transparent center window!)
    arena_crop = base.crop((6, 108, 354, 288)).resize((348, 164), Image.Resampling.LANCZOS)
    apx = arena_crop.load()
    # Punch transparent center window leaving the 10px sculpted bronze border & corner rivets intact!
    rf(apx, 348, 164, 10, 10, 338, 154, (0, 0, 0, 0))
    quantize_16bit(arena_crop, 32).save(KIT_DIR / "arena_bronze_frame.png", "PNG")

    # 4. Exact Weathered 3D Painted Slot Machine Chassis (348x258) with TRUE RGBA TRANSPARENCY outside silhouette!
    cab = base.crop((6, 300, 354, 558)).copy()
    cpx = cab.load()
    W, H = cab.size  # 348 x 258

    # Extract 4 sculpted control-deck button plates BEFORE flattening the steel deck
    # Coordinates inside 348x258 chassis:
    bet_plate = clean_button_plate(cab.crop((46, 212, 114, 242)), 7, 6, (108, 104, 112), (76, 72, 82))
    spin_plate = clean_button_plate(cab.crop((120, 209, 228, 245)), 8, 7, (238, 184, 62), (176, 118, 26))
    reroll_plate = clean_button_plate(cab.crop((232, 212, 278, 242)), 6, 6, (108, 104, 112), (76, 72, 82))
    nudge_plate = clean_button_plate(cab.crop((280, 212, 326, 242)), 6, 6, (108, 104, 112), (76, 72, 82))
    bet_plate.save(KIT_DIR / "btn_deck_bet.png", "PNG")
    spin_plate.save(KIT_DIR / "btn_deck_spin.png", "PNG")
    reroll_plate.save(KIT_DIR / "btn_deck_reroll.png", "PNG")
    nudge_plate.save(KIT_DIR / "btn_deck_nudge.png", "PNG")

    # Clean left crown pill (HOLD / REROLL) -> recessed dark iron
    fill_grad(cpx, W, H, 24, 18, 144, 41, (26, 22, 30), (20, 16, 24))
    # Clean center medallion cavity
    fill_grad(cpx, W, H, 152, 8, 196, 48, (32, 24, 34), (22, 17, 26))
    # Clean right 5-gem bronze tray -> dark recessed trough
    fill_grad(cpx, W, H, 206, 18, 320, 41, (22, 18, 26), (16, 13, 20))

    # TRUE TRANSPARENT CUTOUT outside the right bronze cabinet wall (x=312..348, y=44..204) -> ZERO black box!
    rf(cpx, W, H, 312, 44, W, 204, (0, 0, 0, 0))
    # Also clean outer left/top void corners to transparent alpha
    rf(cpx, W, H, 0, 0, 14, 204, (0, 0, 0, 0))
    rf(cpx, W, H, 334, 0, W, 44, (0, 0, 0, 0))
    rf(cpx, W, H, 0, 0, 148, 8, (0, 0, 0, 0))
    rf(cpx, W, H, 200, 0, W, 8, (0, 0, 0, 0))

    # Flatten baked-in deck buttons into subtle dark-iron recessed slope (matches weathered chassis base cleanly)
    fill_grad(cpx, W, H, 36, 208, 328, 246, (44, 39, 48), (30, 26, 35))

    # Save FULL chassis backdrop with deep recessed dark interior behind the 3 reel bays
    cab_bg = cab.copy()
    bpx = cab_bg.load()
    rf(bpx, W, H, 54, 62, 296, 194, (20, 15, 16, 255))
    quantize_16bit(cab_bg, 48).save(KIT_DIR / "slot_cabinet_chassis.png", "PNG")

    # Save TRUE RGBA transparent-window brass reel bezel overlay (drawn OVER the live spinning reels!)
    # Includes the outer brass reel rim + 2 curved vertical brass dividers so reels visibly spin BEHIND the dividers!
    bezel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bezel.paste(cab.crop((46, 54, 304, 198)), (46, 54))
    bzpx = bezel.load()
    # Punch 3 exact transparent arched windows (preserving left rim x=46..57, divider1 x=131..140, divider2 x=210..219, right rim x=293..304)
    for rx0, rx1 in [(57, 131), (140, 210), (219, 293)]:
        rf(bzpx, W, H, rx0, 64, rx1, 189, (0, 0, 0, 0))
    quantize_16bit(bezel, 32).save(KIT_DIR / "slot_cabinet_bezel_overlay.png", "PNG")

    # 5. Painted Weathered Equipment Dock Bar (348x58) with 6 clean dark-iron sockets
    dock = base.crop((6, 566, 354, 636)).copy()
    dpx = dock.load()
    socket_xs = [(20, 64), (74, 118), (128, 172), (182, 226), (236, 280), (290, 334)]
    for sx0, sx1 in socket_xs:
        fill_grad(dpx, 348, 70, sx0, 14, sx1, 56, (28, 24, 34), (18, 15, 24))
    quantize_16bit(dock.resize((348, 58), Image.Resampling.LANCZOS), 40).save(KIT_DIR / "equip_dock_bar.png", "PNG")

    # 6. Split painted Nano Banana lever_frame_0.png (38x84) into stationary mount + rotating painted handle
    lv0 = Image.open(KIT_DIR / "lever_frame_0.png").convert("RGBA")
    lw, lh = lv0.size
    mount = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    handle = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    lpx, mpx, hpx2 = lv0.load(), mount.load(), handle.load()
    for y in range(lh):
        for x in range(lw):
            col = lpx[x, y]
            if col[3] <= 24:
                continue
            if y < 50 and x >= 15:
                hpx2[x, y] = col
            else:
                mpx[x, y] = col
    mount.save(KIT_DIR / "lever_mount_painted.png", "PNG")
    handle.save(KIT_DIR / "lever_handle_painted.png", "PNG")

    # 7. Flood-fill dark square corners outside all 5 octagonal Hero Class Medallions to true RGBA alpha=0
    from collections import deque
    for med_path in KIT_DIR.glob("medallion_*.png"):
        mim = Image.open(med_path).convert("RGBA")
        mw, mh = mim.size
        mpx2 = mim.load()
        visited = set()
        q = deque()
        for sx, sy in [(0, 0), (mw - 1, 0), (0, mh - 1), (mw - 1, mh - 1)]:
            r, g, b, a = mpx2[sx, sy]
            if a > 0 and max(r, g, b) < 58:
                q.append((sx, sy))
                visited.add((sx, sy))
        while q:
            cx, cy = q.popleft()
            mpx2[cx, cy] = (0, 0, 0, 0)
            for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                if 0 <= nx < mw and 0 <= ny < mh and (nx, ny) not in visited:
                    r, g, b, a = mpx2[nx, ny]
                    if a > 0 and max(r, g, b) < 52:
                        visited.add((nx, ny))
                        q.append((nx, ny))
        mim.save(med_path, "PNG")

    print("Extracted true RGBA alpha-cutout UI shells, arena bronze frame, 4 sculpted deck button plates, and clean medallions.")


if __name__ == "__main__":
    extract_all_shells()
