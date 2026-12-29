"""Build and slice all Phase 1 & Phase 2 assets for the Devil's Gamble Full UI & Art Revamp.

1. Removes confirmed dead PNGs (+ .import sidecars).
2. Slices 13 new chunky left-facing mobs (42x42 static + 168x42 idle/action 4-frame sheets).
3. Slices ornate golden DEVIL'S GAMBLE title logo (244x118).
4. Slices & quantizes 4 painted 16-bit battle arena backdrops (320x160).
5. Slices 6 painted event NPCs from events_sheet_a (44x44) and upgrades the remaining 6 event sprites to 44x44 16-bit pixel art.
6. Slices ui_hud_cabinet_hardware into assets/sprites/ui/kit/ (1F shield, 5 class medallions, 7 gem sockets, 3 lever frames, payline arrows, crimson ribbon banner).
7. Generates upgraded riveted bronze/iron/oak/parchment 9-slice UI frames + circular bronze-rimmed map node medallions.
"""
from __future__ import annotations

import math
import random
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"
KIT_DIR = SPRITES / "ui" / "kit"
FRAMES_DIR = SPRITES / "ui" / "frames"
BRAIN = Path(r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33")

INK = (20, 15, 28, 255)  # #140F1C


def hex_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def remove_magenta_bg(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if r > 150 and b > 150 and g < 125 and (r - g) > 52 and (b - g) > 52:
                px[x, y] = (0, 0, 0, 0)

    for _ in range(3):
        fringe: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                if r > 115 and b > 115 and (r - g) > 35 and (b - g) > 35:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or nx >= w or ny < 0 or ny >= h or px[nx, ny][3] == 0:
                            fringe.append((x, y))
                            break
        for x, y in fringe:
            px[x, y] = (0, 0, 0, 0)
    return rgba


def split_horizontal_spans(rgba: Image.Image, expected_count: int) -> list[Image.Image]:
    w, h = rgba.size
    px = rgba.load()
    col_counts = [sum(1 for y in range(h) if px[x, y][3] > 24) for x in range(w)]
    raw_spans: list[tuple[int, int]] = []
    in_span = False
    start = 0
    for x in range(w):
        if col_counts[x] >= 3 and not in_span:
            start = x
            in_span = True
        elif col_counts[x] < 3 and in_span:
            raw_spans.append((start, x - 1))
            in_span = False
    if in_span:
        raw_spans.append((start, w - 1))

    spans = list(raw_spans)
    while len(spans) > expected_count:
        best_i = min(range(len(spans) - 1), key=lambda i: spans[i + 1][0] - spans[i][1])
        spans[best_i : best_i + 2] = [(spans[best_i][0], spans[best_i + 1][1])]

    if len(spans) != expected_count:
        step = w / expected_count
        spans = [(int(i * step), int((i + 1) * step) - 1) for i in range(expected_count)]

    crops: list[Image.Image] = []
    for x0, x1 in spans:
        sub = rgba.crop((x0, 0, x1 + 1, h))
        bbox = sub.getbbox()
        if bbox:
            sub = sub.crop(bbox)
        crops.append(sub)
    return crops


def split_rows_then_cols(rgba: Image.Image, row_counts: list[int]) -> list[list[Image.Image]]:
    w, h = rgba.size
    px = rgba.load()
    row_occ = [sum(1 for x in range(w) if px[x, y][3] > 24) for y in range(h)]
    raw_rows: list[tuple[int, int]] = []
    in_r = False
    st = 0
    for y in range(h):
        if row_occ[y] >= 4 and not in_r:
            st = y
            in_r = True
        elif row_occ[y] < 4 and in_r:
            raw_rows.append((st, y - 1))
            in_r = False
    if in_r:
        raw_rows.append((st, h - 1))

    while len(raw_rows) > len(row_counts):
        best_i = min(range(len(raw_rows) - 1), key=lambda i: raw_rows[i + 1][0] - raw_rows[i][1])
        raw_rows[best_i : best_i + 2] = [(raw_rows[best_i][0], raw_rows[best_i + 1][1])]

    if len(raw_rows) != len(row_counts):
        step = h / len(row_counts)
        raw_rows = [(int(i * step), int((i + 1) * step) - 1) for i in range(len(row_counts))]

    result: list[list[Image.Image]] = []
    for (y0, y1), cnt in zip(raw_rows, row_counts):
        band = rgba.crop((0, y0, w, y1 + 1))
        result.append(split_horizontal_spans(band, cnt))
    return result


def pixelize_sprite(
    crop: Image.Image,
    target_w: int,
    target_h: int,
    max_colors: int = 16,
    anchor_bottom: bool = True,
    add_outline: bool = True,
) -> Image.Image:
    pad = 2 if add_outline else 0
    inner_w = max(4, target_w - pad)
    inner_h = max(4, target_h - pad)
    cw, ch = crop.size
    scale = min(inner_w / max(1, cw), inner_h / max(1, ch))
    nw = max(4, int(round(cw * scale)))
    nh = max(4, int(round(ch * scale)))

    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    r_px = resized.load()

    opaque_coords: list[tuple[int, int]] = []
    rgb_canvas = Image.new("RGB", (nw, nh), (20, 15, 28))
    rgb_px = rgb_canvas.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = r_px[x, y]
            if a >= 115:
                if r > 125 and b > 125 and g < 92 and (r - g) > 42 and (b - g) > 42:
                    r, g, b = 20, 15, 28
                rgb_px[x, y] = (r, g, b)
                opaque_coords.append((x, y))

    quant = rgb_canvas.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_px = quant.load()

    ox = (target_w - nw) // 2
    oy = (target_h - 1 - nh) if anchor_bottom else ((target_h - nh) // 2)

    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    o_px = out.load()
    for x, y in opaque_coords:
        r, g, b = q_px[x, y]
        o_px[ox + x, oy + y] = (r, g, b, 255)

    if not add_outline:
        return out

    outlined = out.copy()
    d_px = outlined.load()
    for y in range(target_h):
        for x in range(target_w):
            if o_px[x, y][3] > 24:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < target_w and 0 <= ny < target_h and o_px[nx, ny][3] > 24:
                    d_px[x, y] = INK
                    break
    return outlined


def make_breathe_frame(base: Image.Image, shift_y: int = 0, shift_x: int = 0, flash: bool = False) -> Image.Image:
    w, h = base.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    src = base.load()
    dst = out.load()
    split_y = int(h * 0.72)
    for y in range(h):
        for x in range(w):
            col = src[x, y]
            if col[3] <= 24:
                continue
            nx = x + shift_x
            ny = y + (shift_y if y < split_y else 0)
            if 0 <= nx < w and 0 <= ny < h:
                if flash and col[:3] != INK[:3]:
                    col = (min(255, col[0] + 45), min(255, col[1] + 40), min(255, col[2] + 35), 255)
                dst[nx, ny] = col
    return out


def save_4frame_idle(base: Image.Image, path: Path) -> None:
    frames = [base, make_breathe_frame(base, shift_y=1), make_breathe_frame(base, shift_y=1), base]
    w, h = base.size
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * w, 0))
    sheet.save(path, "PNG")


def save_4frame_action(base: Image.Image, path: Path) -> None:
    frames = [
        make_breathe_frame(base, shift_x=2),
        make_breathe_frame(base, shift_x=-3, shift_y=1, flash=True),
        make_breathe_frame(base, shift_x=-1),
        make_breathe_frame(base, shift_x=3, flash=True),
    ]
    w, h = base.size
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.paste(fr, (i * w, 0))
    sheet.save(path, "PNG")


def clean_dead_assets() -> None:
    dead = [
        SPRITES / "ui" / "frames" / "title_gate_bg.png",
        SPRITES / "ui" / "gear_helm.png",
        SPRITES / "ui" / "icon_mana.png",
        SPRITES / "ui" / "lever_handle.png",
        SPRITES / "ui" / "skull_crest.png",
    ]
    for p in dead:
        if p.exists():
            p.unlink()
            print(f"Deleted dead PNG: {p.relative_to(ROOT)}")
        imp = Path(str(p) + ".import")
        if imp.exists():
            imp.unlink()


def strip_edge_fragments(crop: Image.Image) -> Image.Image:
    """Remove tiny detached neighbor-weapon fragments near the left/right crop borders."""
    rgba = crop.copy()
    w, h = rgba.size
    px = rgba.load()
    visited = [[False] * w for _ in range(h)]
    comps: list[list[tuple[int, int]]] = []
    for y in range(h):
        for x in range(w):
            if not visited[y][x] and px[x, y][3] > 24:
                comp: list[tuple[int, int]] = []
                stack = [(x, y)]
                visited[y][x] = True
                while stack:
                    cx, cy = stack.pop()
                    comp.append((cx, cy))
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx] and px[nx, ny][3] > 24:
                            visited[ny][nx] = True
                            stack.append((nx, ny))
                comps.append(comp)
    if not comps:
        return rgba
    main_size = max(len(c) for c in comps)
    for comp in comps:
        if len(comp) < main_size * 0.08:
            xs = [p[0] for p in comp]
            if min(xs) <= 4 or max(xs) >= w - 5:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    bbox = rgba.getbbox()
    return rgba.crop(bbox) if bbox else rgba


def process_chunky_mobs() -> None:
    early_src = BRAIN / "chunky_mobs_early_row_v2_1798513586178.jpg"
    late_src = BRAIN / "chunky_mobs_late_row_1798513596769.jpg"
    early_names = [
        "enemy_raider",
        "enemy_stalker",
        "enemy_scorpion",
        "enemy_cultist",
        "enemy_boneguard",
        "enemy_gilded_mimic",
    ]
    late_names = [
        "enemy_archon",
        "enemy_chain_jailer",
        "enemy_dread_harvester",
        "enemy_executioner",
        "enemy_reaver",
        "enemy_void_croupier",
        "enemy_abyssal_juggernaut",
    ]
    sheet_preview = Image.new("RGBA", (42 * 13, 42), (30, 24, 38, 255))
    idx_all = 0
    for src, names in [(early_src, early_names), (late_src, late_names)]:
        rgba = remove_magenta_bg(Image.open(src))
        crops = split_horizontal_spans(rgba, len(names))
        for name, crop in zip(names, crops):
            cleaned = strip_edge_fragments(crop)
            pix = pixelize_sprite(cleaned, 42, 42, max_colors=15, anchor_bottom=True, add_outline=True)
            pix.save(SPRITES / "characters" / f"{name}.png", "PNG")
            save_4frame_idle(pix, SPRITES / "characters" / "idle" / f"{name}_idle.png")
            save_4frame_action(pix, SPRITES / "characters" / "action" / f"{name}_action.png")
            sheet_preview.alpha_composite(pix, (idx_all * 42, 0))
            idx_all += 1
    sheet_preview.save(BRAIN / "scratch" / "verify_13_chunky_mobs.png", "PNG")
    print("Processed all 13 chunky left-facing mobs at 42x42 (+ 168x42 idle/action sheets).")


def process_title_logo() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    src = BRAIN / "devils_gamble_title_logo_1798513549257.jpg"
    rgba = remove_magenta_bg(Image.open(src))
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    logo = pixelize_sprite(rgba, 248, 120, max_colors=24, anchor_bottom=False, add_outline=True)
    logo.save(KIT_DIR / "title_logo.png", "PNG")
    print("Saved assets/sprites/ui/kit/title_logo.png (248x120).")


def process_arena_backgrounds() -> None:
    arenas = [
        (BRAIN / "canyon_arena_1798513553946.jpg", SPRITES / "environment" / "canyon_arena_bg.png"),
        (BRAIN / "vault_arena_1798513571841.jpg", SPRITES / "environment" / "vault_arena_bg.png"),
        (BRAIN / "abyssal_arena_1798513584651.jpg", SPRITES / "environment" / "abyssal_arena_bg.png"),
        (BRAIN / "boss_throne_arena_1798513606337.jpg", SPRITES / "environment" / "boss_throne_bg.png"),
    ]
    for src, dst in arenas:
        im = Image.open(src).convert("RGB")
        # Resize cleanly to 320x160 and quantize to 32-color 16-bit SNES palette
        resized = im.resize((320, 160), Image.Resampling.LANCZOS)
        quant = resized.quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.ORDERED).convert("RGBA")
        quant.save(dst, "PNG")
    print("Processed 4 painted 16-bit battle arena backdrops at 320x160.")


def build_crafted_event_sprite(kind: str) -> Image.Image:
    """Craft crisp 44x44 16-bit dark-fantasy pixel art for the 6 events whose sheet hit 429 quota."""
    im = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    px = im.load()

    def rfill(x0: int, y0: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
        for yy in range(max(0, y0), min(44, y0 + h)):
            for xx in range(max(0, x0), min(44, x0 + w)):
                px[xx, yy] = col

    # Stone dungeon pedestal base
    rfill(8, 36, 28, 5, hex_rgba("#383244"))
    rfill(10, 35, 24, 2, hex_rgba("#5C546E"))
    rfill(6, 40, 32, 2, hex_rgba("#241E2E"))

    # Load matching glossy 16-bit Nano Banana icon to socket/scale cleanly if applicable
    icon_map = {
        "event_treasure": SPRITES / "ui" / "icons" / "icon_treasure.png",
        "event_rest": SPRITES / "ui" / "icons" / "icon_rest.png",
        "event_rune_forge": SPRITES / "ui" / "icons" / "icon_forge.png",
        "event_merchant": SPRITES / "ui" / "icons" / "icon_merchant.png",
    }
    if kind in icon_map and icon_map[kind].exists():
        ic = Image.open(icon_map[kind]).convert("RGBA").resize((28, 28), Image.Resampling.NEAREST)
        im.alpha_composite(ic, (8, 9))
    elif kind == "event_hidden_vault":
        # Ancient circular riveted brass & stone rune vault door
        for y in range(7, 37):
            for x in range(7, 37):
                d = math.hypot(x - 21.5, y - 22.0)
                if d <= 14.5:
                    if d > 11.5:
                        px[x, y] = hex_rgba("#E0A844") if (x + y) < 43 else hex_rgba("#8C5C20")
                    elif d > 10.2:
                        px[x, y] = INK
                    else:
                        px[x, y] = hex_rgba("#3C4256") if ((x ^ y) & 3) else hex_rgba("#2D3242")
        # Glowing cyan/gold rune seal in center
        rfill(19, 15, 6, 14, hex_rgba("#58D8FF"))
        rfill(15, 19, 14, 6, hex_rgba("#58D8FF"))
        rfill(20, 17, 4, 10, hex_rgba("#FFF2A6"))
        rfill(17, 20, 10, 4, hex_rgba("#FFF2A6"))
    elif kind == "event_gilded_beggar":
        # Hooded dungeon beggar kneeling in tattered cloak holding out glowing golden chalice
        for y in range(11, 36):
            hw = 5 + (y - 11) // 3
            for x in range(20 - hw, 21 + hw):
                px[x, y] = hex_rgba("#6E5846") if x < 20 else hex_rgba("#4A3A2E")
        rfill(17, 13, 6, 6, hex_rgba("#1C1422"))
        px[18, 15] = hex_rgba("#FFD86B")
        px[21, 15] = hex_rgba("#FFD86B")
        # Glowing golden chalice held forward on left
        rfill(8, 20, 7, 5, hex_rgba("#F5C242"))
        rfill(9, 21, 3, 2, hex_rgba("#FFF6BD"))
        rfill(10, 25, 3, 4, hex_rgba("#B87E22"))
        rfill(8, 29, 7, 2, hex_rgba("#E6A832"))

    # Enforce closed 1px #140F1C dark outline
    src_copy = im.copy()
    spx = src_copy.load()
    for y in range(44):
        for x in range(44):
            if spx[x, y][3] > 24:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < 44 and 0 <= ny < 44 and spx[nx, ny][3] > 24:
                    px[x, y] = INK
                    break
    return im


def process_events() -> None:
    sheet_a = BRAIN / "events_sheet_a_1798513542574.jpg"
    names_a = [
        "event_alchemist_cauldron",
        "event_bone_dealer",
        "event_cartographer",
        "event_clockwork_smith",
        "event_cursed_shrine",
        "event_devils_roulette",
    ]
    rgba = remove_magenta_bg(Image.open(sheet_a))
    crops = split_horizontal_spans(rgba, 6)
    for name, crop in zip(names_a, crops):
        pix = pixelize_sprite(crop, 44, 44, max_colors=18, anchor_bottom=True, add_outline=True)
        pix.save(SPRITES / "events" / f"{name}.png", "PNG")

    for name_b in [
        "event_gilded_beggar",
        "event_hidden_vault",
        "event_merchant",
        "event_rest",
        "event_rune_forge",
        "event_treasure",
    ]:
        build_crafted_event_sprite(name_b).save(SPRITES / "events" / f"{name_b}.png", "PNG")
    print("Processed all 12 event sprites at 44x44.")


def process_ui_hardware_kit() -> None:
    KIT_DIR.mkdir(parents=True, exist_ok=True)
    src = BRAIN / "ui_hud_cabinet_hardware_1798513551900.jpg"
    rgba = remove_magenta_bg(Image.open(src))
    rows = split_rows_then_cols(rgba, [6, 7, 5])

    # Row 0: 1F shield + 5 class medallions
    r0_specs = [
        ("hud_floor_shield.png", (38, 46)),
        ("medallion_ironclad.png", (38, 38)),
        ("medallion_gilded_rogue.png", (38, 38)),
        ("medallion_stormcaller.png", (38, 38)),
        ("medallion_paladin.png", (38, 38)),
        ("medallion_warlock.png", (38, 38)),
    ]
    for crop, (fname, (tw, th)) in zip(rows[0], r0_specs):
        pixelize_sprite(crop, tw, th, max_colors=20, anchor_bottom=False, add_outline=True).save(KIT_DIR / fname, "PNG")

    # Row 1: empty gem socket + 6 glowing cut gems
    r1_names = [
        "gem_socket_empty.png",
        "gem_ruby.png",
        "gem_emerald.png",
        "gem_sapphire.png",
        "gem_topaz.png",
        "gem_amethyst.png",
        "gem_prismatic.png",
    ]
    for crop, fname in zip(rows[1], r1_names):
        pixelize_sprite(crop, 20, 20, max_colors=18, anchor_bottom=False, add_outline=True).save(KIT_DIR / fname, "PNG")

    # Row 2: 3 lever frames, payline arrow, crimson ribbon banner
    for i in range(3):
        pixelize_sprite(rows[2][i], 38, 84, max_colors=20, anchor_bottom=False, add_outline=True).save(
            KIT_DIR / f"lever_frame_{i}.png", "PNG"
        )
    arrow_r = pixelize_sprite(rows[2][3], 24, 15, max_colors=16, anchor_bottom=False, add_outline=True)
    arrow_r.save(KIT_DIR / "payline_arrow_right.png", "PNG")
    ImageOps.mirror(arrow_r).save(KIT_DIR / "payline_arrow_left.png", "PNG")

    ribbon = pixelize_sprite(rows[2][4], 210, 40, max_colors=20, anchor_bottom=False, add_outline=True)
    ribbon.save(KIT_DIR / "ribbon_crimson_banner.png", "PNG")
    print("Sliced 19 UI HUD & Slot Cabinet hardware sprites into assets/sprites/ui/kit/.")


def build_riveted_frames_and_medallions() -> None:
    """Upgrade 9-slice UI plates & plaques + build circular bronze-rimmed Map Node Medallions."""
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    KIT_DIR.mkdir(parents=True, exist_ok=True)

    def make_plaque(
        bg_top: str,
        bg_bot: str,
        rim_hi: str,
        rim_mid: str,
        rim_sh: str,
        rivet: str,
        pressed: bool = False,
        wood_grain: bool = False,
    ) -> Image.Image:
        W, H = 48, 48
        im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        px = im.load()

        def rf(x0: int, y0: int, w: int, h: int, c: tuple[int, int, int, int]) -> None:
            for yy in range(y0, y0 + h):
                for xx in range(x0, x0 + w):
                    px[xx, yy] = c

        c_top = hex_rgba(bg_top)
        c_bot = hex_rgba(bg_bot)
        c_rhi = hex_rgba(rim_hi)
        c_rmid = hex_rgba(rim_mid)
        c_rsh = hex_rgba(rim_sh)
        c_riv = hex_rgba(rivet)

        # Outer 1px dark-plum ink outline (chamfered 1px corners like 16-bit RPG plaques!)
        rf(1, 0, W - 2, H, INK)
        rf(0, 1, W, H - 2, INK)

        # 4px sculpted metallic rim
        rf(1, 1, W - 2, H - 2, c_rmid)
        if pressed:
            rf(1, 1, W - 2, 2, c_rsh)
            rf(1, 1, 2, H - 2, c_rsh)
            rf(1, H - 3, W - 2, 2, c_rhi)
        else:
            rf(1, 1, W - 2, 2, c_rhi)
            rf(1, 1, 2, H - 2, c_rhi)
            rf(1, H - 3, W - 2, 2, c_rsh)
            rf(W - 3, 1, 2, H - 2, c_rsh)

        # 1px dark inner groove
        rf(5, 5, W - 10, H - 10, INK)

        # Gradient / wood-plank body fill (6..W-7)
        for yy in range(6, H - 6):
            t = (yy - 6) / max(1, H - 13)
            col = (
                int(c_top[0] + (c_bot[0] - c_top[0]) * t),
                int(c_top[1] + (c_bot[1] - c_top[1]) * t),
                int(c_top[2] + (c_bot[2] - c_top[2]) * t),
                255,
            )
            for xx in range(6, W - 6):
                if wood_grain and (xx % 11 == 0):
                    px[xx, yy] = (max(0, col[0] - 14), max(0, col[1] - 11), max(0, col[2] - 8), 255)
                elif wood_grain and (xx % 11 == 1):
                    px[xx, yy] = (min(255, col[0] + 10), min(255, col[1] + 7), min(255, col[2] + 4), 255)
                else:
                    px[xx, yy] = col

        # Inner highlight & shadow lip
        if not pressed:
            rf(6, 6, W - 12, 1, hex_rgba(rim_hi))
            rf(6, H - 7, W - 12, 1, c_rsh)

        # Corner sculpted brass bracket plates + round rivet heads (fits inside 12px 9-slice corners!)
        for cx, cy in [(1, 1), (W - 9, 1), (1, H - 9), (W - 9, H - 9)]:
            rf(cx, cy, 8, 8, INK)
            rf(cx + 1, cy + 1, 6, 6, c_rmid)
            rf(cx + 1, cy + 1, 6, 1, c_rhi)
            rf(cx + 1, cy + 1, 1, 6, c_rhi)
            rf(cx + 1, cy + 6, 6, 1, c_rsh)
            # Round 2x2 glowing rivet stud
            rf(cx + 3, cy + 3, 2, 2, c_riv)
            px[cx + 4, cy + 4] = c_rsh

        return im

    # Save 48x48 (12px slice) frames!
    # 1. Warm Carved Oak & Riveted Brass Modal / Shop / Equipment Frame
    make_plaque("#4B3224", "#322017", "#FFE28A", "#C48E3A", "#634119", "#FFF6C4", wood_grain=True).save(
        FRAMES_DIR / "panel_cabinet_wood.png", "PNG"
    )
    # 2. Forged Dark-Iron & Riveted Bronze Ornate Card (HUD, Modals, Slot Machine Outer Shell)
    make_plaque("#352E3D", "#221C29", "#F5CA6E", "#AD7C34", "#573B18", "#FFF0B5").save(
        FRAMES_DIR / "panel_ornate_card.png", "PNG"
    )
    # 3. Aged Weathered Parchment Plaque
    make_plaque("#E6D2A8", "#CBB282", "#FFE28A", "#B88438", "#5E3F1A", "#FFF6C4").save(
        FRAMES_DIR / "panel_parchment_scroll.png", "PNG"
    )
    # 4. Deep Recessed Dark-Iron Well
    make_plaque("#191421", "#221C2B", "#6E5638", "#4A3928", "#9E7842", "#C99A4E", pressed=True).save(
        FRAMES_DIR / "panel_recessed_well.png", "PNG"
    )
    # 5. Sculpted Iron & Bronze Equipment / Shop Item Socket
    make_plaque("#262230", "#1A1722", "#B88C46", "#7A5B30", "#3D2C18", "#F0CA78", pressed=True).save(
        FRAMES_DIR / "socket_stone_empty.png", "PNG"
    )
    # 6. Beveled Antique-Gold Plaque Buttons (CONTINUE, SPIN REELS, MAP)
    make_plaque("#F0B43A", "#C9851E", "#FFF6B8", "#E8B448", "#7D4C12", "#FFFFFF").save(
        FRAMES_DIR / "btn_gold_normal.png", "PNG"
    )
    make_plaque("#FFCA52", "#DC9626", "#FFFFFF", "#FFD86B", "#945C16", "#FFFFFF").save(
        FRAMES_DIR / "btn_gold_hover.png", "PNG"
    )
    make_plaque("#B87818", "#965E12", "#D99E38", "#8C5414", "#4A2B0C", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_gold_pressed.png", "PNG"
    )
    # 7. Forged Dark-Iron & Brass-Capped Plaque Buttons (NEW RUN, DAILY, SANCTUARY, CODEX, SETTINGS, BET, REROLL, NUDGE)
    make_plaque("#4A4856", "#32303C", "#F0C264", "#AD7E38", "#573D1A", "#FFF0B5").save(
        FRAMES_DIR / "btn_stone_normal.png", "PNG"
    )
    make_plaque("#5C596B", "#3F3D4C", "#FFE48F", "#C99642", "#6B4B1E", "#FFFFFF").save(
        FRAMES_DIR / "btn_stone_hover.png", "PNG"
    )
    make_plaque("#2E2C38", "#22202A", "#9E7434", "#664A22", "#362510", "#D9A84E", pressed=True).save(
        FRAMES_DIR / "btn_stone_pressed.png", "PNG"
    )
    # 8. Royal Crimson & Brass Plaque Buttons (PURCHASE, LEAVE, [X])
    make_plaque("#A62834", "#781822", "#FFE28A", "#C48E3A", "#5E3B18", "#FFF5BD").save(
        FRAMES_DIR / "btn_crimson_normal.png", "PNG"
    )
    make_plaque("#781822", "#591018", "#C48E3A", "#7D5622", "#3D250E", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_crimson_pressed.png", "PNG"
    )
    # 9. Warm Bronze/Wood Active Tab Buttons (BUY tab / Selected)
    make_plaque("#8A6236", "#634322", "#FFE48F", "#C99642", "#593B18", "#FFF5BD").save(
        FRAMES_DIR / "btn_arcane_normal.png", "PNG"
    )
    make_plaque("#634322", "#472F17", "#C48E3A", "#7D5622", "#38220D", "#FFE082", pressed=True).save(
        FRAMES_DIR / "btn_arcane_pressed.png", "PNG"
    )

    # 10. Curved 3D Aged-Parchment Reel Drum Texture (48x112)
    drum = Image.new("RGBA", (48, 112), (0, 0, 0, 0))
    dpx = drum.load()
    for yy in range(112):
        # Cylindrical cosine lighting curve: bright cream center payline, warm sepia curved top/bottom!
        norm_y = (yy - 55.5) / 55.5  # -1..+1
        curve = math.cos(norm_y * 1.28)  # 0.28 at edges, 1.0 at center
        r = int(146 + 98 * curve)
        g = int(122 + 98 * curve)
        b = int(88 + 86 * curve)
        for xx in range(48):
            if xx == 0 or xx == 47:
                dpx[xx, yy] = INK
            elif xx == 1:
                dpx[xx, yy] = (max(0, r - 28), max(0, g - 24), max(0, b - 18), 255)
            elif xx == 46:
                dpx[xx, yy] = (max(0, r - 36), max(0, g - 30), max(0, b - 22), 255)
            else:
                dpx[xx, yy] = (min(255, r), min(255, g), min(255, b), 255)
    drum.save(KIT_DIR / "reel_parchment_drum.png", "PNG")

    # 11. Circular Bronze-Rimmed Map Node Medallions (40x40) matching Exploration Map Modal concept!
    med_types = [
        ("normal", "#3B3846", "#C9943A", SPRITES / "ui" / "icons" / "icon_normal_combat.png"),
        ("elite", "#5E2028", "#E6A832", SPRITES / "ui" / "icons" / "icon_elite_combat.png"),
        ("boss", "#7A1C26", "#FFD86B", SPRITES / "ui" / "icons" / "icon_boss_combat.png"),
        ("treasure", "#4F3822", "#E6B24C", SPRITES / "ui" / "icons" / "icon_treasure.png"),
        ("merchant", "#344634", "#D49E3D", SPRITES / "ui" / "icons" / "icon_merchant.png"),
        ("rest", "#4A2E20", "#E69D38", SPRITES / "ui" / "icons" / "icon_rest.png"),
        ("mystery", "#3B3248", "#C49240", None),  # Bold crisp '?' glyph!
        ("completed", "#3A332C", "#8C7352", None),
    ]
    for mname, face_hex, rim_hex, ic_path in med_types:
        S = 40
        med = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        mpx = med.load()
        c_face = hex_rgba(face_hex)
        c_rim = hex_rgba(rim_hex)
        c_rim_hi = (min(255, c_rim[0] + 45), min(255, c_rim[1] + 42), min(255, c_rim[2] + 35), 255)
        c_rim_sh = (max(0, c_rim[0] - 65), max(0, c_rim[1] - 52), max(0, c_rim[2] - 30), 255)
        cx = cy = (S - 1) / 2.0
        for yy in range(S):
            for xx in range(S):
                d = math.hypot(xx - cx, yy - cy)
                if d <= 18.6:
                    if d > 17.3:
                        mpx[xx, yy] = INK
                    elif d > 14.3:
                        mpx[xx, yy] = c_rim_hi if (xx + yy) < S else c_rim_sh
                    elif d > 13.1:
                        mpx[xx, yy] = INK
                    else:
                        # Subtle top-left inner bevel on face
                        shade = 12 if (xx + yy) < S - 4 else (-10 if (xx + yy) > S + 6 else 0)
                        mpx[xx, yy] = (
                            max(0, min(255, c_face[0] + shade)),
                            max(0, min(255, c_face[1] + shade)),
                            max(0, min(255, c_face[2] + shade)),
                            255,
                        )
        # 4 cardinal brass studs on rim
        for sx, sy in [(19, 2), (19, 36), (2, 19), (36, 19)]:
            mpx[sx, sy] = c_rim_hi
            mpx[sx + 1, sy] = c_rim_hi
        if ic_path is not None and ic_path.exists():
            ic = Image.open(ic_path).convert("RGBA").resize((20, 20), Image.Resampling.NEAREST)
            med.alpha_composite(ic, (10, 10))
        elif mname == "mystery":
            # Crisp 16-bit golden '?' mark centered inside the dark-iron medallion (matches Sheet 1 Center!)
            q_rows = [
                "  #####  ",
                " ##   ## ",
                " ##   ## ",
                "     ##  ",
                "    ##   ",
                "   ##    ",
                "   ##    ",
                "         ",
                "   ##    ",
                "   ##    ",
            ]
            ox, oy = 16, 14
            for ry, row_s in enumerate(q_rows):
                for rx, ch in enumerate(row_s):
                    if ch == "#":
                        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                            if mpx[ox + rx + dx, oy + ry + dy][:3] != hex_rgba("#FFE28A")[:3]:
                                mpx[ox + rx + dx, oy + ry + dy] = INK
            for ry, row_s in enumerate(q_rows):
                for rx, ch in enumerate(row_s):
                    if ch == "#":
                        mpx[ox + rx, oy + ry] = hex_rgba("#FFE28A") if ry < 5 else hex_rgba("#D99E38")
        med.save(KIT_DIR / f"map_medallion_{mname}.png", "PNG")

    print("Generated 15 riveted 48x48 9-slice frames, curved parchment reel drum, and 8 circular map medallions.")


def main() -> None:
    clean_dead_assets()
    process_chunky_mobs()
    process_title_logo()
    process_arena_backgrounds()
    process_events()
    process_ui_hardware_kit()
    build_riveted_frames_and_medallions()


if __name__ == "__main__":
    main()
