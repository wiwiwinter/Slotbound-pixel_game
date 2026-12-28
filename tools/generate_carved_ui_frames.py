"""Generate 15 rich 16-bit carved dark-iron, wood & riveted antique-brass 9-slice UI frame PNGs (24x24)."""
from pathlib import Path
from PIL import Image

OUT = Path("assets/sprites/ui/frames")

INK = (20, 15, 28, 255)  # #140F1C


def hex_rgba(h: str) -> tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


def rect(px, x: int, y: int, w: int, h: int, col: tuple[int, int, int, int]) -> None:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px[xx, yy] = col


def make_carved_frame(
    bg: str,
    border_hi: str,
    border_mid: str,
    border_sh: str,
    rivet_hi: str,
    rivet_sh: str,
    inner_hi: str,
    inner_sh: str,
    pressed: bool = False,
) -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.load()

    c_bg = hex_rgba(bg)
    c_bhi = hex_rgba(border_hi)
    c_bmid = hex_rgba(border_mid)
    c_bsh = hex_rgba(border_sh)
    c_rhi = hex_rgba(rivet_hi)
    c_rsh = hex_rgba(rivet_sh)
    c_ihi = hex_rgba(inner_hi)
    c_ish = hex_rgba(inner_sh)

    # 1. Outer 1px dark-plum ink border
    rect(px, 0, 0, 32, 32, INK)

    # 2. Bold 4px carved antique-brass / forged-iron outer frame
    rect(px, 1, 1, 30, 30, c_bmid)
    if pressed:
        rect(px, 1, 1, 30, 2, c_bsh)
        rect(px, 1, 1, 2, 30, c_bsh)
        rect(px, 1, 30, 30, 1, c_bhi)
        rect(px, 30, 1, 1, 30, c_bhi)
    else:
        rect(px, 1, 1, 30, 2, c_bhi)
        rect(px, 1, 1, 2, 30, c_bhi)
        rect(px, 1, 29, 30, 2, c_bsh)
        rect(px, 29, 1, 2, 30, c_bsh)

    # 3. 1px dark recessed groove separating rim from body
    rect(px, 5, 5, 22, 22, INK)

    # 4. Inner body fill + carved bevel
    rect(px, 6, 6, 20, 20, c_bg)
    if pressed:
        rect(px, 6, 6, 20, 2, c_ish)
        rect(px, 6, 6, 2, 20, c_ish)
    else:
        rect(px, 6, 6, 20, 2, c_ihi)
        rect(px, 6, 6, 1, 20, c_ihi)
        rect(px, 6, 24, 20, 2, c_ish)
        rect(px, 25, 6, 1, 20, c_ish)

    # 5. Bold 6x6 ornate stepped brass corner rivet plates
    for cx, cy in [(1, 1), (25, 1), (1, 25), (25, 25)]:
        rect(px, cx, cy, 6, 6, c_rsh)
        rect(px, cx, cy, 5, 5, c_bmid)
        rect(px, cx + 1, cy + 1, 3, 3, c_bhi)
        px[cx + 1, cy + 1] = c_rhi
        px[cx + 3, cy + 3] = c_rsh

    return im


def make_recessed_well(bg: str, rim_hi: str, rim_sh: str, well_sh: str) -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    px = im.load()
    rect(px, 0, 0, 32, 32, INK)
    rect(px, 1, 1, 30, 30, hex_rgba(rim_sh))
    rect(px, 1, 29, 30, 2, hex_rgba(rim_hi))
    rect(px, 29, 1, 2, 30, hex_rgba(rim_hi))
    rect(px, 3, 3, 26, 26, INK)
    rect(px, 4, 4, 24, 24, hex_rgba(bg))
    # Deep inner top/left shadow
    rect(px, 4, 4, 24, 2, hex_rgba(well_sh))
    rect(px, 4, 4, 2, 24, hex_rgba(well_sh))
    # Ornate corner brass studs
    for cx, cy in [(1, 1), (28, 1), (1, 28), (28, 28)]:
        rect(px, cx, cy, 3, 3, hex_rgba(rim_hi))
    return im


def main() -> None:
    # 1. Carved Dark-Wood & Riveted Antique Brass Ornate Card (HUD, Modals, Main Menu, Equipment Dock)
    make_carved_frame(
        bg="#231A26",
        border_hi="#FFE082",
        border_mid="#C9943A",
        border_sh="#6E4A1E",
        rivet_hi="#FFF5BD",
        rivet_sh="#4A2E14",
        inner_hi="#382A3E",
        inner_sh="#160F1A",
    ).save(OUT / "panel_ornate_card.png", "PNG")

    # 2. Carved Heavy Iron & Bronze Slot Machine Cabinet
    make_carved_frame(
        bg="#2A2029",
        border_hi="#E6B85C",
        border_mid="#9E7232",
        border_sh="#4E3418",
        rivet_hi="#FFF0A8",
        rivet_sh="#362210",
        inner_hi="#423340",
        inner_sh="#18111A",
    ).save(OUT / "panel_cabinet_wood.png", "PNG")

    # 3. Recessed Carved Bronze & Iron Well (ReelWell, CabinetHeader, Disabled states)
    make_recessed_well(
        bg="#19121F",
        rim_hi="#9E7642",
        rim_sh="#4E3928",
        well_sh="#0E0A14",
    ).save(OUT / "panel_recessed_well.png", "PNG")

    # 4. Aged-Parchment & Brass Plaque (Floor Badge)
    make_carved_frame(
        bg="#E8D8B4",
        border_hi="#F5C96B",
        border_mid="#A67838",
        border_sh="#5E3E1C",
        rivet_hi="#FFF4C4",
        rivet_sh="#452B14",
        inner_hi="#FAF0D7",
        inner_sh="#C4B08B",
    ).save(OUT / "panel_parchment_scroll.png", "PNG")

    # 5. Recessed Carved Stone & Brass RPG Socket (Equipment Bar & Inventory)
    make_recessed_well(
        bg="#211A2B",
        rim_hi="#C99A49",
        rim_sh="#5E462C",
        well_sh="#130E1A",
    ).save(OUT / "socket_stone_empty.png", "PNG")

    # 6. Embossed Royal Gold Buttons (SPIN REELS, NEW RUN, CONTINUE)
    make_carved_frame(
        bg="#E6A428",
        border_hi="#FFF6B8",
        border_mid="#F2C249",
        border_sh="#8C5414",
        rivet_hi="#FFFFFF",
        rivet_sh="#6E3E10",
        inner_hi="#FFD86B",
        inner_sh="#B87618",
    ).save(OUT / "btn_gold_normal.png", "PNG")

    make_carved_frame(
        bg="#F2B838",
        border_hi="#FFFFFF",
        border_mid="#FFE078",
        border_sh="#A6651A",
        rivet_hi="#FFFFFF",
        rivet_sh="#804B14",
        inner_hi="#FFE894",
        inner_sh="#C98620",
    ).save(OUT / "btn_gold_hover.png", "PNG")

    make_carved_frame(
        bg="#BD801A",
        border_hi="#E6B24C",
        border_mid="#8C5414",
        border_sh="#4A2B0C",
        rivet_hi="#FFE082",
        rivet_sh="#3D220A",
        inner_hi="#D49424",
        inner_sh="#7A4C10",
        pressed=True,
    ).save(OUT / "btn_gold_pressed.png", "PNG")

    # 7. Forged Dark-Iron & Brass-Studded Buttons (BET, REROLL, NUDGE, SANCTUARY, CODEX, SETTINGS)
    make_carved_frame(
        bg="#3D4254",
        border_hi="#D9A84E",
        border_mid="#8C6834",
        border_sh="#4A361E",
        rivet_hi="#FFE89C",
        rivet_sh="#332312",
        inner_hi="#586078",
        inner_sh="#252836",
    ).save(OUT / "btn_stone_normal.png", "PNG")

    make_carved_frame(
        bg="#4C5369",
        border_hi="#FFE082",
        border_mid="#C9943A",
        border_sh="#6E4A1E",
        rivet_hi="#FFF5BD",
        rivet_sh="#4A2E14",
        inner_hi="#6E7894",
        inner_sh="#2E3242",
    ).save(OUT / "btn_stone_hover.png", "PNG")

    make_carved_frame(
        bg="#2B2E3D",
        border_hi="#A67A38",
        border_mid="#634822",
        border_sh="#332312",
        rivet_hi="#E6B85C",
        rivet_sh="#21160C",
        inner_hi="#3D4254",
        inner_sh="#181A24",
        pressed=True,
    ).save(OUT / "btn_stone_pressed.png", "PNG")

    # 8. Carved Crimson & Brass Buttons (Danger / Boss / Purchase)
    make_carved_frame(
        bg="#9E2232",
        border_hi="#FFE082",
        border_mid="#C9943A",
        border_sh="#5E3818",
        rivet_hi="#FFF5BD",
        rivet_sh="#422210",
        inner_hi="#C93848",
        inner_sh="#5C121D",
    ).save(OUT / "btn_crimson_normal.png", "PNG")

    make_carved_frame(
        bg="#731624",
        border_hi="#C9943A",
        border_mid="#7A5220",
        border_sh="#3B1E10",
        rivet_hi="#FFE082",
        rivet_sh="#2B140C",
        inner_hi="#9E2232",
        inner_sh="#400B14",
        pressed=True,
    ).save(OUT / "btn_crimson_pressed.png", "PNG")

    # 9. Carved Arcane Violet & Gold Buttons (Selected Tabs)
    make_carved_frame(
        bg="#5B2C8E",
        border_hi="#FFE082",
        border_mid="#C9943A",
        border_sh="#5E3E1C",
        rivet_hi="#FFF5BD",
        rivet_sh="#3D2512",
        inner_hi="#8046BA",
        inner_sh="#351659",
    ).save(OUT / "btn_arcane_normal.png", "PNG")

    make_carved_frame(
        bg="#401C69",
        border_hi="#C9943A",
        border_mid="#7A5624",
        border_sh="#3B2512",
        rivet_hi="#FFE082",
        rivet_sh="#29180C",
        inner_hi="#5B2C8E",
        inner_sh="#240E3D",
        pressed=True,
    ).save(OUT / "btn_arcane_pressed.png", "PNG")

    print("Generated 15 carved dark-iron & antique-brass 9-slice UI frame PNGs.")


if __name__ == "__main__":
    main()
