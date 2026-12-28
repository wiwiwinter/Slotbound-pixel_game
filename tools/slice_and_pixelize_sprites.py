"""Slice Nano Banana chroma-key (#FF00FF) sprite rows into crisp 16-bit pixel-art PNGs + 4-frame idle/action sheets."""
from __future__ import annotations

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"
BRAIN = Path(r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33")

INK = (20, 15, 28, 255)  # #140F1C


def remove_magenta_bg(img: Image.Image) -> Image.Image:
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()

    # Pass 1: Remove magenta background (handles JPEG compression tolerance)
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if r > 155 and b > 155 and g < 125 and (r - g) > 55 and (b - g) > 55:
                px[x, y] = (0, 0, 0, 0)

    # Pass 2: Flood-fill border cleanup + despill 2px magenta fringe around silhouette
    for _ in range(2):
        fringe: list[tuple[int, int]] = []
        for y in range(h):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                if r > 110 and b > 110 and (r - g) > 35 and (b - g) > 35:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if nx < 0 or nx >= w or ny < 0 or ny >= h or px[nx, ny][3] == 0:
                            fringe.append((x, y))
                            break
        for x, y in fringe:
            px[x, y] = (0, 0, 0, 0)

    return rgba


def split_row_sprites(rgba: Image.Image, expected_count: int) -> list[Image.Image]:
    w, h = rgba.size
    px = rgba.load()

    # Column occupancy projection
    col_counts = [0] * w
    for x in range(w):
        cnt = 0
        for y in range(h):
            if px[x, y][3] > 24:
                cnt += 1
        col_counts[x] = cnt

    # Find contiguous horizontal spans, merging tiny gaps (< 18px) for floating cards/orbs/weapons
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

    # Merge spans separated by small gaps until we reach expected_count
    spans = list(raw_spans)
    while len(spans) > expected_count:
        # Find smallest gap
        best_i = 0
        best_gap = 10**9
        for i in range(len(spans) - 1):
            gap = spans[i + 1][0] - spans[i][1]
            if gap < best_gap:
                best_gap = gap
                best_i = i
        spans[best_i : best_i + 2] = [(spans[best_i][0], spans[best_i + 1][1])]

    if len(spans) != expected_count:
        # Fallback: equal horizontal slices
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


def pixelize_sprite(crop: Image.Image, target_w: int, target_h: int, max_colors: int = 16) -> Image.Image:
    # Reserve 1px border around canvas for crisp closed dark-plum outline
    inner_w = target_w - 2
    inner_h = target_h - 2
    cw, ch = crop.size
    scale = min(inner_w / max(1, cw), inner_h / max(1, ch))
    nw = max(4, int(round(cw * scale)))
    nh = max(4, int(round(ch * scale)))

    # High-quality downsample then crisp alpha threshold + 16-bit palette quantization
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
    r_px = resized.load()

    # Crisp alpha mask + remove any lingering magenta tint
    opaque_coords: list[tuple[int, int]] = []
    rgb_canvas = Image.new("RGB", (nw, nh), (20, 15, 28))
    rgb_px = rgb_canvas.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = r_px[x, y]
            if a >= 115:
                # Final despill against residual magenta
                if r > 125 and b > 125 and g < 90 and (r - g) > 45 and (b - g) > 45:
                    r, g, b = 20, 15, 28
                rgb_px[x, y] = (r, g, b)
                opaque_coords.append((x, y))

    # Quantize to crisp 16-bit color count (no muddy gradients, stays <= 17 colors with outline)
    quant = rgb_canvas.quantize(colors=max_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_px = quant.load()

    # Anchor bottom-center on target_w x target_h canvas
    ox = (target_w - nw) // 2
    oy = target_h - 1 - nh

    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    o_px = out.load()
    for x, y in opaque_coords:
        r, g, b = q_px[x, y]
        o_px[ox + x, oy + y] = (r, g, b, 255)

    # Add 1px closed dark-plum (#140F1C) outline around silhouette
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
    split_y = int(h * 0.72)  # Keep feet planted below split_y!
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
    f0 = base
    f1 = make_breathe_frame(base, shift_y=1)
    f2 = make_breathe_frame(base, shift_y=1)
    f3 = base
    w, h = base.size
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for i, fr in enumerate([f0, f1, f2, f3]):
        sheet.paste(fr, (i * w, 0))
    sheet.save(path, "PNG")


def save_4frame_action(base: Image.Image, path: Path) -> None:
    # [0]=windup (+2 right), [1]=strike lunge (-3 left + flash), [2]=follow-through (-1), [3]=hurt recoil (+3 + flash)
    f0 = make_breathe_frame(base, shift_x=2)
    f1 = make_breathe_frame(base, shift_x=-3, shift_y=1, flash=True)
    f2 = make_breathe_frame(base, shift_x=-1)
    f3 = make_breathe_frame(base, shift_x=3, flash=True)
    w, h = base.size
    sheet = Image.new("RGBA", (w * 4, h), (0, 0, 0, 0))
    for i, fr in enumerate([f0, f1, f2, f3]):
        sheet.paste(fr, (i * w, 0))
    sheet.save(path, "PNG")


def process_sheet(src_path: Path, names: list[str], target_size: tuple[int, int], is_hero: bool = False) -> None:
    if not src_path.exists():
        print(f"SKIP (not found): {src_path}")
        return
    rgba = remove_magenta_bg(Image.open(src_path))
    crops = split_row_sprites(rgba, len(names))
    tw, th = target_size
    for name, crop in zip(names, crops):
        pix = pixelize_sprite(crop, tw, th, max_colors=15)
        if is_hero:
            save_4frame_idle(pix, SPRITES / "characters" / "classes" / f"{name}_idle.png")
            if name == "class_ironclad":
                pix.save(SPRITES / "characters" / "player_knight.png", "PNG")
        else:
            pix.save(SPRITES / "characters" / f"{name}.png", "PNG")
            save_4frame_idle(pix, SPRITES / "characters" / "idle" / f"{name}_idle.png")
            save_4frame_action(pix, SPRITES / "characters" / "action" / f"{name}_action.png")
    print(f"Processed {len(names)} sprites from {src_path.name} -> {tw}x{th}")


def main() -> None:
    # 1. 5 Heroes (32x32 -> 128x32 idle sheets)
    hero_files = sorted(BRAIN.glob("gen_heroes_row*.jpg"))
    if hero_files:
        process_sheet(
            hero_files[-1],
            ["class_ironclad", "class_stormcaller", "class_gilded_rogue", "class_paladin", "class_warlock"],
            (32, 32),
            is_hero=True,
        )

    # 2. 5 Bosses (48x48 -> 192x48 idle & action sheets)
    boss_files = sorted(BRAIN.glob("gen_bosses_row*.jpg"))
    if boss_files:
        process_sheet(
            boss_files[-1],
            [
                "enemy_warden_boss",
                "enemy_croupier_boss",
                "enemy_automaton_boss",
                "enemy_arch_croupier_boss",
                "enemy_slotbound_sovereign_boss",
            ],
            (48, 48),
            is_hero=False,
        )

    # 3. 6 Early/Mid Mobs (36x36 -> 144x36 idle & action sheets; <= 48x48 art_lint limit!)
    mob_files = sorted(BRAIN.glob("gen_mobs_row*.jpg"))
    if mob_files:
        process_sheet(
            mob_files[-1],
            [
                "enemy_raider",
                "enemy_stalker",
                "enemy_scorpion",
                "enemy_cultist",
                "enemy_boneguard",
                "enemy_gilded_mimic",
            ],
            (36, 36),
            is_hero=False,
        )

    # 4. 7 Late-Game Mobs (36x36 -> 144x36 idle & action sheets)
    late_files = sorted(BRAIN.glob("dark_fantasy_monsters_sheet*.jpg"))
    if late_files:
        process_sheet(
            late_files[-1],
            [
                "enemy_archon",
                "enemy_chain_jailer",
                "enemy_dread_harvester",
                "enemy_executioner",
                "enemy_reaver",
                "enemy_void_croupier",
                "enemy_abyssal_juggernaut",
            ],
            (36, 36),
            is_hero=False,
        )


if __name__ == "__main__":
    main()
