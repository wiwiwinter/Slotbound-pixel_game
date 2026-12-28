"""Slice all 30 new glossy 16-bit icon sheets (symbols, lever, weapons, armor, potions, relics, map icons)."""
from __future__ import annotations

from pathlib import Path
from PIL import Image
from slice_and_pixelize_sprites import remove_magenta_bg, split_row_sprites, pixelize_sprite

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"
BRAIN = Path(r"C:\Users\meepo\.gemini\antigravity\brain\551d8971-a46f-4129-9e19-3e741cf94c33")


def split_grid_2x5(rgba: Image.Image) -> list[Image.Image]:
    w, h = rgba.size
    top = rgba.crop((0, 0, w, h // 2))
    bot = rgba.crop((0, h // 2, w, h))
    return split_row_sprites(top, 5) + split_row_sprites(bot, 5)


def save_icon(crop: Image.Image, rel_paths: list[str], size: tuple[int, int], max_colors: int = 16) -> None:
    pix = pixelize_sprite(crop, size[0], size[1], max_colors=max_colors)
    for rel in rel_paths:
        p = SPRITES / rel
        if p.exists():
            # Preserve exact existing canvas size if different (e.g. 16x16 vs 24x24)
            ew, eh = Image.open(p).size
            if (ew, eh) != size:
                pixelize_sprite(crop, ew, eh, max_colors=max_colors).save(p, "PNG")
            else:
                pix.save(p, "PNG")
        else:
            pix.save(p, "PNG")


def main() -> None:
    # 1. 9 Slot Symbols + Brass & Ruby Lever (1x10 row)
    sym_files = sorted(BRAIN.glob("dark_fantasy_rpg_icons_sheet*.jpg"))
    if sym_files:
        crops = split_row_sprites(remove_magenta_bg(Image.open(sym_files[-1])), 10)
        targets = [
            (["symbols/sym_sword.png"], (24, 24)),
            (["symbols/sym_shield.png", "ui/icon_shield.png"], (24, 24)),
            (["symbols/sym_heart.png", "ui/icon_heart.png"], (24, 24)),
            (["symbols/sym_lightning.png"], (24, 24)),
            (["symbols/sym_potion.png"], (24, 24)),
            (["symbols/sym_gold.png", "ui/icon_coin.png"], (24, 24)),
            (["symbols/sym_diamond.png"], (24, 24)),
            (["symbols/sym_skull.png", "ui/icon_skull_small.png"], (24, 24)),
            (["symbols/sym_wild.png"], (24, 24)),
            (["ui/lever_handle.png"], (24, 32)),
        ]
        for crop, (paths, sz) in zip(crops, targets):
            save_icon(crop, paths, sz)
        print("Sliced 9 Slot Symbols + Brass/Ruby Lever + HUD icons.")

    # 2. 10 Equipment & Gear Icons (2x5 grid)
    eq_files = sorted(BRAIN.glob("rpg_equipment_icons_sheet*.jpg"))
    if eq_files:
        crops = split_grid_2x5(remove_magenta_bg(Image.open(eq_files[-1])))
        targets = [
            ["ui/gear_sword.png", "items/wpn_rusted_broadsword.png", "items/wpn_iron_longsword.png"],
            ["items/wpn_stormblade_rapier.png", "items/wpn_lightning_lance.png"],
            ["items/wpn_crimson_greatsword.png", "items/wpn_blood_cleaver.png"],
            ["items/wpn_thunderlord_scepter.png", "items/wpn_arcane_wand.png"],
            ["items/wpn_excalibur_seven.png"],
            ["ui/gear_armor.png", "items/arm_aegis_plate.png", "items/arm_brigandine_coat.png"],
            ["items/arm_shadow_cloak.png", "items/arm_astral_mantle.png", "items/arm_gamblers_vest.png"],
            ["items/arm_sovereign_aegis.png", "items/arm_thornmail_hauberk.png"],
            ["ui/gear_helm.png"],
            ["ui/icon_bag.png"],
        ]
        for crop, paths in zip(crops, targets):
            existing = [p for p in paths if (SPRITES / p).exists()]
            if existing:
                save_icon(crop, existing, (24, 24))
        print("Sliced 10 Equipment & Bottom-Bar Gear icons.")

    # 3. 10 Potion, Accessory, Relic & Map Icons (2x5 grid)
    pr_files = sorted(BRAIN.glob("rpg_potion_relic_icons*.jpg"))
    if pr_files:
        crops = split_grid_2x5(remove_magenta_bg(Image.open(pr_files[-1])))
        targets = [
            ["ui/gear_potion.png", "items/con_crimson_vial.png", "items/con_phoenix_elixir.png"],
            ["items/con_iron_tonic.png", "items/con_bastion_flask.png", "items/con_chrono_elixir.png"],
            ["items/con_elixir_of_destiny.png", "items/con_fortune_elixir.png"],
            ["items/acc_croupiers_ring.png", "items/acc_ward_signet.png", "items/acc_clover_signet.png"],
            ["items/acc_crown_of_fortune.png", "relics/relic_prismatic_crown.png"],
            ["relics/relic_blood_fang.png", "items/acc_vampiric_fang.png"],
            ["relics/relic_hourglass.png"],
            ["relics/relic_loaded_die.png"],
            ["ui/icons/icon_treasure.png"],
            ["ui/icons/icon_rest.png"],
        ]
        for crop, paths in zip(crops, targets):
            existing = [p for p in paths if (SPRITES / p).exists()]
            if existing:
                save_icon(crop, existing, (24, 24))
        print("Sliced 10 Potion, Accessory, Relic & Map icons.")


if __name__ == "__main__":
    main()
