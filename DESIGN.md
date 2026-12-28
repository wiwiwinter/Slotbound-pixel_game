# Devil's Gamble Design Direction

## Identity & Mood
- **Genre:** Portrait mobile dark-fantasy roguelike RPG with mechanical casino slot-machine combat.
- **Visual Language:** Grim gothic ironwork paired with torn battle-scroll parchment, chunky stone equipment tabs, and crisp 1px-outlined pixel art directly inspired by the project reference artwork.
- **Dial:** `ENERGY 2 / RHYTHM 2 / MOTION 2`

## Core Palette (3 Core Families + 1 Deliberate Accent)

1. **Gothic Plum-Iron (UI Casing & Chrome)**
   - Deep Void Background: `#1C1621`
   - HUD & Drawer Surface: `#261E2C`
   - Cabinet Slate Body: `#3A2F42`
   - Raised Iron Bevel: `#54465E`
   - Pixel Outline: `#120D16`
2. **Weathered Parchment & Canyon Ochre (World & Scroll Motifs)**
   - Scroll Parchment Frame: `#DFD0AE` (shadow trim `#BFA982`)
   - Canyon Sky: `#D6BE99`
   - Badlands Ground: `#C49567` (ridge `#9C6C46`, mesa `#754D31`)
   - Primary UI Text (Cream Bone): `#F2E7CC` (13.09:1 on `#261E2C`, 10.26:1 on `#3A2F42`)
   - Secondary UI Text (Muted Bone): `#D4C8B4` (9.75:1 on `#261E2C`)
   - Scroll Ink Text: `#231914` (11.28:1 on `#DFD0AE`)
3. **Cold Carved Stone (Reel Strips & Equipment Tabs)**
   - Reel Face: `#D4D2CA` (inner shade `#B5B2A8`)
   - Inactive Stone Tab: `#465059` (border `#78848F`, text `#F4EBDC` at 6.96:1)
4. **Deliberate Accent (Crimson Lever & Ember Gold)**
   - Mechanical Lever / Primary Spin Action: `#8F2424` (highlight `#B83535`, text `#FFF6E8` at 8.01:1)
   - Active Equipment Tab / Focus Ring: `#D89548` / `#F5B942` (dark ink `#1E1724` at 6.91:1; focus ring 9.12:1 on `#261E2C`)

## Portrait Mobile Layout Hierarchy (`360x640` Base Canvas)
The landscape reference composition is reflowed purposefully into a four-zone vertical stack tailored for single-thumb Android portrait play:
1. **Top HUD (`52px` min height):** Hanging parchment floor scroll badge (`FL 1`) on the left paired with a dark plum-iron resource strip (Gold, HP, Block, Luck/Mana, Wave progress, and Symbol Guide toggle button at `44x44` touch size).
2. **Parchment-Framed Battle Arena (flexible upper-middle focal stage):** Torn parchment border around an ochre canyon battlefield with top wave crest banner (`1`), left hero knight sprite + overhead HP bar, and right raider enemy sprite + overhead HP bar + intent indicator.
3. **Skull-Crested Slot Machine Cabinet (lower-middle tactile centerpiece):** Bone-skull header ornament, 3 vertical stone reels showing a 3x3 symbol window with center payline markers, right-mounted mechanical crimson lever, and a full-thumb `48px`-tall spin trigger bar.
4. **Bottom Equipment & Relic Tray (`88px` min height):** Five `52x52` chunky stone tabs (Weapon, Shield, Helm, Relic, Potion) plus one empty slot (`5/6` capacity) and a dedicated 1-line active slot inspection strip above/below so touch taps never rely on hover tooltips.

## One-Line Design Rationale (R-31)
- **Why dark plum-iron + warm parchment:** Separating cold iron UI chrome from warm parchment arena framing lets the player distinguish machine controls from battlefield state at a glance.
- **Why `360x640` portrait with `canvas_items` + `expand`:** `360` divides cleanly into `720p`, `1080p`, and `1440p` Android screens (2x/3x/4x) while `expand` adapts vertically to 9:16 through 9:21 phones without horizontal overflow.
- **Why crisp non-antialiased pixel typography:** Turning off font subpixel antialiasing preserves sharp pixel edges consistent with nearest-neighbor sprites while maintaining 7:1 to 13:1 WCAG AA readability.
- **Why stone tabs with `>=48x48` hitboxes and `6px` gaps:** Mobile thumbs require `>=44x44` targets with clear separation, and solid stone tabs mirror the reference artwork's tactile fantasy inventory bar.
- **Why zero glassmorphism or neon gradients:** Solid pixel bevels and 1px dark outlines match authentic dark-fantasy pixel craftsmanship and keep hierarchy grounded.
- **Why player-triggered `MOTION 2` sequential reel motion:** Staggered downward reel scrolling (`0.36s`, `0.64s`, `0.92s`) with a 2px mechanical settle builds anticipation on each spin while stopping completely (`set_process(false)`) when idle so no endless loops distract the eye.
- **Why paired border + text payline feedback:** Highlighting matched center cells in gold (`#F5B942`) or crimson (`#8F2424`) alongside explicit text labels (`3x Match!`, `Pair Match`, `Skull Omen`) ensures spin outcomes are readable without relying on color alone.
- **Why brief `0.16s` combat tint flashes and inline `+NB` block readouts:** Short hit/heal sprite flashes (`MOTION 2`) and explicit numeric Block suffixes (`50/50 +8B`) communicate turn damage, shielding, and healing immediately without adding clutter or overflowing the `360x640` portrait frame.
- **Why stacked `288x44` full-width reward and encounter choice buttons:** Presenting post-battle rewards, branching dungeon paths, and Treasure/Merchant/Rest options as full-width wrapping stone buttons (`>=44px` tall, `6px` gaps) inside the centered iron modal guarantees comfortable single-thumb portrait selection and zero horizontal overflow.
- **Why persistent inline tooltips in `BottomEquipmentBar` and `InventoryModal`:** Mobile touchscreens have no hover cursor, so tapping any equipment or backpack slot displays its bracketed rarity (`[Common]`..`[Epic]`), stat/probability summary, and full description in a dedicated recessed text box while keeping `tooltip_text` populated for desktop hover.
- **Why `>=44px` Hold buttons beneath the reels and a side-by-side Spin/Reroll row:** Aligning `Hold 1..3` directly under `ReelCol0..2` maps each lock control spatially to its reel column, while pairing `Reroll (N)` beside `Spin Reels` adds tactical reel manipulation within the `360x640` portrait frame without extra vertical scrolling.
- **Why explicit text status badges (`BLD`, `PSN`, `WKN`, `VLN`, `RGN`, `HEX`) and `[P2]` Boss headers inside fixed-slot sprite containers:** Pairing WCAG AA status color tokens (`#FF8A80` debuffs, `#F5C76B` buffs/Boss Phase 2) with explicit text codes communicates status stacks without relying on color alone, while wrapping `PlayerSprite` and `EnemySprite` in `48x40` `Control` slots lets event-driven attack lunges, knockbacks, and Boss Phase 2 swells settle cleanly without reflowing `VBoxContainer` cards.
