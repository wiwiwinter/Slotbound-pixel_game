"""Extract the exact painted weathered bronze-and-iron UI shells from the reference mockup
(devils_gamble_battle_ui_mockup_v2) at 360x640 scale, cleanly hollowing dynamic areas so
live Godot HUD, HP bars, reels, buttons, and animated painted lever sit seamlessly inside.
"""
from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
KIT_DIR = ROOT / "assets" / "sprites" / "ui" / "kit"
MOCKUP_PATH = Path(
    r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33\.user_uploaded\media_1798518257554_63fe40f9.jpg"
)
INK = (20, 15, 28, 255)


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


def extract_all_shells() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    # Downsample reference cleanly to exact 360x640 game resolution
    base = Image.open(MOCKUP_PATH).convert("RGBA").resize((360, 640), Image.Resampling.LANCZOS)

    # 1. Flowing Painted Top HUD Bar (cropped y=0..56, x=0..360 -> resized 348x52)
    hud = base.crop((0, 0, 360, 56)).copy()
    hpx = hud.load()
    # Clean out baked-in 1F shield region (left) with subtle dark-iron bar background so live shield overlays cleanly
    fill_grad(hpx, 360, 56, 14, 6, 72, 54, (42, 34, 44), (26, 20, 30))
    # Clean out baked-in green HP segments & "HP 85/100" text inside the painted bronze HP cradle
    fill_grad(hpx, 360, 56, 76, 16, 185, 38, (24, 18, 28), (32, 24, 36))
    fill_grad(hpx, 360, 56, 92, 38, 168, 52, (38, 30, 34), (28, 22, 26))
    # Clean out baked-in coin + x420 and shield + x15 wells
    fill_grad(hpx, 360, 56, 200, 16, 254, 38, (28, 22, 28), (22, 18, 24))
    fill_grad(hpx, 360, 56, 263, 16, 311, 38, (28, 22, 28), (22, 18, 24))
    # Clean out baked-in gear icon inside the right brass frame
    fill_grad(hpx, 360, 56, 321, 17, 342, 38, (30, 24, 30), (22, 18, 24))
    hud_out = quantize_16bit(hud.resize((348, 52), Image.Resampling.LANCZOS), 40)
    hud_out.save(KIT_DIR / "top_hud_bar.png", "PNG")

    # 2. Painted Curled Dark-Oak Wood Ribbon Bar (x=6..354, y=66..102 -> 348x30)
    rib = base.crop((6, 66, 354, 102)).copy()
    # Stamp clean weathered wood grain from left empty plank (x=28..76) across the baked-in text region (x=76..322)
    clean_wood = rib.crop((28, 6, 76, 30))
    for paste_x in range(76, 322, 46):
        w_slice = min(48, 322 - paste_x)
        rib.paste(clean_wood.crop((0, 0, w_slice, 24)), (paste_x, 6))
    rib_out = quantize_16bit(rib.resize((348, 30), Image.Resampling.LANCZOS), 32)
    rib_out.save(KIT_DIR / "wood_ribbon_bar.png", "PNG")

    # 3. Exact Weathered 3D Painted Slot Machine Chassis (x=6..354, y=300..558 -> 348x258)
    cab = base.crop((6, 300, 354, 558)).copy()
    cpx = cab.load()
    W, H = cab.size  # 348 x 258

    # Clean left crown pill (HOLD: 2 / REROLL: 1) -> clean recessed dark iron
    fill_grad(cpx, W, H, 24, 18, 144, 41, (28, 24, 32), (22, 18, 26))
    # Clean center medallion cavity (live Hero Class Medallion renders on top!)
    fill_grad(cpx, W, H, 152, 8, 196, 48, (34, 26, 36), (24, 18, 28))
    # Clean right 5-gem bronze tray -> clean dark recessed trough
    fill_grad(cpx, W, H, 206, 18, 320, 41, (24, 19, 28), (18, 15, 22))

    # Clean baked-in lever on right side (x=304..348, y=48..198) to clean dark void so our smooth 60fps painted lever sits cleanly!
    # Keep the bronze wall column at x=300..312 intact; clear the protruding baked-in lever arm at x=312..348
    rf(cpx, W, H, 314, 48, 348, 196, (28, 22, 33, 255))

    # Clean the 4 baked-in bottom deck buttons (y=210..248) with matching weathered steel slope so live Godot buttons sit flush!
    fill_grad(cpx, W, H, 34, 208, 330, 248, (82, 77, 84), (58, 54, 62))

    # Save FULL chassis backdrop (with dark recessed reel interior behind the live parchment drums)
    cab_bg = cab.copy()
    bpx = cab_bg.load()
    # Clean the 3 reel bays behind live reels to deep dark recessed interior
    for rx0, rx1 in [(56, 132), (138, 212), (218, 294)]:
        fill_grad(bpx, W, H, rx0, 62, rx1, 197, (22, 17, 16), (18, 14, 14))
    quantize_16bit(cab_bg, 48).save(KIT_DIR / "slot_cabinet_chassis.png", "PNG")

    # Save transparent-cutout curved brass reel bezel overlay (so live reels visibly roll BEHIND the painted curved brass dividers!)
    bezel = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Copy ONLY the brass reel frame & 2 curved vertical brass dividers (x=48..304, y=54..198)
    bezel.paste(cab.crop((48, 54, 304, 198)), (48, 54))
    bzpx = bezel.load()
    # Punch clean transparent cutouts inside the 3 reel bays (preserving the painted vertical brass dividers at x=131..140 and x=210..219!)
    for rx0, rx1 in [(58, 130), (141, 209), (220, 292)]:
        rf(bzpx, W, H, rx0, 64, rx1, 188, (0, 0, 0, 0))
    quantize_16bit(bezel, 32).save(KIT_DIR / "slot_cabinet_bezel_overlay.png", "PNG")

    # 4. Painted Weathered Equipment Dock Bar (x=6..354, y=566..636 -> 348x64)
    dock = base.crop((6, 566, 354, 636)).copy()
    dpx = dock.load()
    # Clean out the 6 baked-in icons inside the 6 painted iron sockets so live gear icons sit right inside!
    socket_xs = [(20, 64), (74, 118), (128, 172), (182, 226), (236, 280), (290, 334)]
    for sx0, sx1 in socket_xs:
        fill_grad(dpx, 348, 70, sx0, 14, sx1, 56, (30, 26, 36), (20, 17, 26))
    quantize_16bit(dock.resize((348, 64), Image.Resampling.LANCZOS), 40).save(KIT_DIR / "equip_dock_bar.png", "PNG")

    # 5. Split painted Nano Banana lever_frame_0.png (38x84) into stationary mount + rotating painted handle!
    lv0 = Image.open(KIT_DIR / "lever_frame_0.png").convert("RGBA")
    lw, lh = lv0.size  # 38x84
    mount = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    handle = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    lpx, mpx, hpx2 = lv0.load(), mount.load(), handle.load()
    for y in range(lh):
        for x in range(lw):
            col = lpx[x, y]
            if col[3] <= 24:
                continue
            # Upper brass shaft + glossy red ball (y < 52 and x >= 15) -> rotating handle layer
            if y < 50 and x >= 15:
                hpx2[x, y] = col
            else:
                mpx[x, y] = col
    mount.save(KIT_DIR / "lever_mount_painted.png", "PNG")
    # Crop handle tightly around pivot (pivot sits at bottom-left of brass rod)
    handle.save(KIT_DIR / "lever_handle_painted.png", "PNG")

    print("Extracted exact painted Top HUD, Wood Ribbon, Slot Chassis + Bezel Cutout, Equip Dock & Painted Lever layers.")


if __name__ == "__main__":
    extract_all_shells()
