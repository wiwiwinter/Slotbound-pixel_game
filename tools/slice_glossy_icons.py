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


def split_grid_2x6(rgba: Image.Image) -> list[Image.Image]:
    w, h = rgba.size
    top = rgba.crop((0, 0, w, h // 2))
    bot = rgba.crop((0, h // 2, w, h))
    return split_row_sprites(top, 6) + split_row_sprites(bot, 6)


def hue_shift_rgba(img: Image.Image, shift_deg: float) -> Image.Image:
    # Preserve dark-plum ink outline (#140F1C), shift interior hues for distinct glossy potion/relic variants
    rgba = img.convert("RGBA")
    hsv = rgba.convert("RGB").convert("HSV")
    h_px = hsv.load()
    r_px = rgba.load()
    w, h = rgba.size
    delta = int(round(shift_deg / 360.0 * 255.0))
    for y in range(h):
        for x in range(w):
            r, g, b, a = r_px[x, y]
            if a <= 24 or (r, g, b) == (20, 15, 28):
                continue
            hh, ss, vv = h_px[x, y]
            if ss > 45:
                h_px[x, y] = ((hh + delta) % 256, ss, vv)
    shifted = hsv.convert("RGB")
    s_px = shifted.load()
    out = rgba.copy()
    o_px = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = r_px[x, y]
            if a > 24 and (r, g, b) != (20, 15, 28):
                sr, sg, sb = s_px[x, y]
                o_px[x, y] = (sr, sg, sb, a)
    return out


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

    # 4. 10 Remaining Weapons & Accessories (2x5 grid: Stormblade Rapier, Grimoire, Axe, Mace, Twin Fangs, etc.)
    wa_files = sorted(BRAIN.glob("rpg_weapon_accessory_icons*.jpg"))
    if wa_files:
        crops = split_grid_2x5(remove_magenta_bg(Image.open(wa_files[-1])))
        targets = [
            ["items/wpn_stormblade.png"],
            ["items/wpn_cursed_grimoire.png"],
            ["items/wpn_reaver_axe.png"],
            ["items/wpn_sunforged_mace.png"],
            ["items/wpn_twin_fangs.png"],
            ["items/acc_coin_charm.png"],
            ["items/acc_diamond_loupe.png"],
            ["items/acc_loaded_gauntlets.png"],
            ["items/acc_lucky_horseshoe.png"],
            ["items/con_loaded_token.png"],
        ]
        for crop, paths in zip(crops, targets):
            save_icon(crop, paths, (24, 24))
        print("Sliced 10 Remaining Weapons, Accessories & Loaded Token.")

    # 5. 12 Relics & Map/UI Icons (2x6 grid)
    rm_files = sorted(BRAIN.glob("rpg_relic_map_icons_sheet*.jpg"))
    if rm_files:
        crops = split_grid_2x6(remove_magenta_bg(Image.open(rm_files[-1])))
        targets = [
            ["relics/relic_greed_idol.png"],
            ["relics/relic_thunder_coil.png"],
            ["relics/relic_weighted_drum.png"],
            ["relics/relic_wild_seed.png"],
            ["ui/icons/icon_normal_combat.png", "ui/icon_swords.png"],
            ["ui/icons/icon_elite_combat.png"],
            ["ui/icons/icon_boss_combat.png"],
            ["ui/icons/icon_merchant.png"],
            ["ui/icons/icon_blood_altar.png"],
            ["ui/icons/icon_forge.png"],
            ["ui/icons/icon_prism.png"],
            ["ui/icons/icon_upgrade.png"],
        ]
        for crop, paths in zip(crops, targets):
            save_icon(crop, paths, (24, 24))
        print("Sliced 12 Relics & Map/UI icons.")

    # 6. Derive glossy hue-shifted variants for remaining 6 consumables & 6 relics so 100% match!
    crimson_vial = Image.open(SPRITES / "ui/gear_potion.png").convert("RGBA")
    blue_tonic = Image.open(SPRITES / "items/con_iron_tonic.png").convert("RGBA")
    gold_chalice = Image.open(SPRITES / "items/con_elixir_of_destiny.png").convert("RGBA")
    green_pot = Image.open(SPRITES / "symbols/sym_potion.png").convert("RGBA")
    blood_fang = Image.open(SPRITES / "relics/relic_blood_fang.png").convert("RGBA")
    boss_skull = Image.open(SPRITES / "ui/icons/icon_boss_combat.png").convert("RGBA")
    horseshoe = Image.open(SPRITES / "items/acc_lucky_horseshoe.png").convert("RGBA")
    loaded_tok = Image.open(SPRITES / "items/con_loaded_token.png").convert("RGBA")
    wild_seed = Image.open(SPRITES / "relics/relic_wild_seed.png").convert("RGBA")
    hourglass = Image.open(SPRITES / "relics/relic_hourglass.png").convert("RGBA")

    hue_shift_rgba(crimson_vial, 28).save(SPRITES / "items/con_berserker_draught.png", "PNG")
    green_pot.save(SPRITES / "items/con_emerald_regen_tonic.png", "PNG")
    hue_shift_rgba(crimson_vial, 55).save(SPRITES / "items/con_gamblers_brew.png", "PNG")
    wild_seed.save(SPRITES / "items/con_purifying_herbs.png", "PNG")
    hue_shift_rgba(blue_tonic, -15).save(SPRITES / "items/con_storm_vial.png", "PNG")
    hue_shift_rgba(crimson_vial, -42).save(SPRITES / "items/con_void_blood_nectar.png", "PNG")

    green_pot.save(SPRITES / "relics/relic_alembic.png", "PNG")
    pixelize_sprite(boss_skull, 24, 24, 16).save(SPRITES / "relics/relic_bone_totem.png", "PNG")
    hue_shift_rgba(horseshoe, -40).save(SPRITES / "relics/relic_croupier_magnet.png", "PNG")
    loaded_tok.save(SPRITES / "relics/relic_double_down.png", "PNG")
    hue_shift_rgba(hourglass, 110).save(SPRITES / "relics/relic_echo_chamber.png", "PNG")
    gold_chalice.save(SPRITES / "relics/relic_fever_chalice.png", "PNG")
    blood_fang.save(SPRITES / "relics/relic_vampire_fang.png", "PNG")
    green_pot.resize((16, 16), Image.Resampling.NEAREST).save(SPRITES / "ui/icons/icon_heal.png", "PNG")
    print("Derived glossy variants for all remaining consumables & relics (100% coverage).")


if __name__ == "__main__":
    main()
