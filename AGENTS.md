# Devil's Gamble — Workspace UI & Game-Dev Rules

These rules are **always active** for all agents and subagents working in `d:\CODE\PIXEL GAME`.

---

## 1. Hard Project Invariants
- **Resolution & Art Style:** `360x640` portrait 16-bit dark-fantasy pixel art (nearest-neighbor filtering, crisp `1px` dark outlines, zero glassmorphism, zero generic neon gradients).
- **Single Global Font:** `res://assets/fonts/jersey10.ttf` only. Never introduce or revert to other fonts.
- **Touch Hitboxes:** Every interactive button MUST keep `custom_minimum_size >= Vector2(44, 44)` across `360x640`, `360x780`, `360x800`, and `768x1024`.
- **Save Compatibility:** Never change Android package `com.devilsgamble.roguelike` or save path `user://devils_gamble_saves/`.
- **Sprite Facing:** Heroes face RIGHT; enemies & bosses face LEFT (`python tools/art_lint.py` must pass with 0 errors).

---

## 2. One Coherent HUD & Button Design Law

### Law 1 — Strictly Two Button Families (NEVER Mix in One Row)
1. **Family A — Rounded Beveled Stone Tablet Buttons (`UIDesignSystem.style_button()`):**
   - ALL 5 variants (`&"stone"`, `&"primary"`/`&"amber"`, `&"danger"`, `&"emerald"`, `&"selected"`/`&"arcane"`) MUST share the **exact same `64x44` Rounded Beveled Stone Tablet silhouette** (`5px` stepped rounded pixel corners, `4px` sculpted 45°-faceted bevel rim, subtle corner stone chips, zero protruding side gems), identical **`34px` visual height** (`pad_y = 5` inside `44px` hitbox), and **`content_margin_left/right >= 8px`** (clearing the `8px` side bevel cleanly).
   - Never mix a flat 44px square box beside a 34px bevel plate.
2. **Family B — Compact Icon Buttons (`44–48px` square/round, `UIDesignSystem.style_icon_button()`):**
   - NEVER use wide gem-end-cap plaques (`style_button`) on narrow `44–56px` icon-only buttons (`TopHud` nav/Sanctuary, `MapHeader` Jump/Legend/Close).
   - Always use `UIDesignSystem.style_icon_button(btn, variant)` (`&"stone"`, `&"gold"`, `&"crimson"`, `&"emerald"`, `&"round"`) backed by `48x48` filigree square sockets or `socket_round_bronze.png` (`8px` margins).

### Law 2 — Verified WCAG AA Contrast (`>= 4.5:1`)
- **Dark interiors** (`socket_gold_active` `#342416`, `btn_stone`, disabled plaques): MUST use light bone/gold text (`#FFF4D2` ≥ 12:1; disabled `#C4BDD0` ≥ 7.8:1).
- **Bright gold interiors** (`btn_gold_ruby` `#E8A631`, `btn_deck_spin`): MUST use dark ink (`#1C1018` ≥ 8.7:1) across ALL states (`font_color`, `font_hover_color`, `font_focus_color`, `font_pressed_color`).
- Never pair `#1C1018` on dark bronze sockets or `#7D7584` on disabled dark frames.

### Law 3 — Context-Aware HUD & Single Modal Shell
- **Non-Combat Rooms** (`Rest`, `Treasure`, `Merchant`): `BattleArena.bind_non_combat_event()` MUST hide `EnemyHpSkullCap`, `EnemyHpBar`, and `EnemyHpText`.
- **Single Modal Shell:** Every modal MUST use `UIDesignSystem.style_modal_card()` (dark-iron 9-slice cabinet + centered crimson silk ribbon header) and `UIDesignSystem.style_recessed_box()` for inner trays — zero raw `UIPalette.make_pixel_box()` overrides on modal cards/trays.
- **Hide Non-Applicable Actions:** Hide mode-specific buttons when inactive (e.g. hide `Restock` in `ShopModal` Sell mode).
- **Riveted Pill Padding:** Any label using `panel_recessed_well.png` (`12px` corner rivets) MUST use `pad_h >= 12, pad_v >= 6` so text never touches rivets.

### Law 4 — Mandatory Verification Before Done
1. `powershell -ExecutionPolicy Bypass -File tools/run_tests.ps1` (including `test_ui_layout_gate.gd` and `test_ui_coherence_gate.gd`).
2. `python tools/art_lint.py` (0 errors, 0 warnings).
3. Live Vulkan `360x640` screenshot capture (`test/tools/capture_ui.gd`) visually inspected for clipping, overlap, and contrast.
