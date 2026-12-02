# AutoGambit — Living Game Design Document (Iteration 2)

## 1. High Concept & Core Loop
**AutoGambit** is a 3D tactical autobattler built in Godot 4.7.2 (`gl_compatibility` / WebGL2) combining CC0 Kenney 3D & 2D RPG UI assets, structured character sheets, and composable Gambit Priority Boards.

- **Strict Zero Innate Skills Rule:** Heroes and enemies have **no default auto-attacks or passive skills**. Every single strike, shot, heal, shield, buff, or interrupt comes strictly from equipped 3-slot Gambit Priority Rows (`[TARGET] + [TRIGGER] -> [ACTION]`). If no row matches, the unit waits.
- **Core Run Loop:**
  1. **Title Diorama (`0:00`)** -> **1-of-3 Opening Kit Draft** (immediate strategic identity).
  2. **10-Floor Branching Map (`The Clockwork Catacombs`):** Choose paths through Battles, Elites, Dungeon Events, Catacomb Outfitters, Campfire Sanctuaries, Treasure Vaults, and Floor 10 Act Boss (**The Iron Sovereign**), plus Endless Act 2+.
  3. **Tactical Deployment:** Tap/move heroes onto 3×3 formation tiles, tap enemies to open their structured Gambit Combat Profile, and adjust your squad's Gambit Board or Gear before clicking **FIGHT!**.
  4. **Real-Time ATB Combat:** Gambits evaluate top-to-bottom on full ATB (`100`). Telegraphed Boss/Elite Charges can be counter-programmed with `Charging Enemy + Target Charging -> Interrupt Bash`.
  5. **Loot & Power Progression:** Gain Gold, Gambit Chips (`Target`, `Condition`, `Action`), Unit Gear (including `+1 Gambit Row` Logic Crystals & Echo Circuits), Party Relics, Hero Recruits, and `+` Rank Upgrades (`1.28×` multiplier). Defeating Floor 10 unlocks **Endless Act 2+**.

---

## 2. Shipped Reality (Iteration 2)

### A. Gambit Catalog & Uniform Scaling Presentation (`gambit_db.gd` + `gambit_formatter.gd`)
- **10 Target Gambits:** `Nearest Enemy`, `Lowest HP Enemy`, `Highest Attack Enemy`, `Farthest Enemy`, `Boss or Elite`, `Afflicted Enemy`, `Charging Enemy`, `Lowest HP Ally`, `Frontline Ally`, `Self`.
- **12 Condition Gambits:** `Always (1.00×)` plus 11 tactical triggers scaling **`1.28×`–`1.55×`**: `Target HP = 100%`, `Target HP < 50%`, `Target HP < 30%`, `Self Shield = 0`, `Self HP < 55%`, `Target Afflicted`, `Target Charging`, `Battle Start (Once)`, `Every 3rd Action`, `2+ Enemies Alive`, `All Allies > 65% HP`.
- **19 Obtainable Action Gambits (+1 Boss Action):** `Melee Strike`, `Quick Shot`, `Mend`, `Iron Brace`, `Heavy Cleave`, `Venom Dart`, `Ember Bolt`, `Armor Sunder`, `Executioner Edge`, `Piercing Snipe`, `Interrupt Bash`, `Chain Lightning`, `Vampiric Slash`, `Affliction Detonate`, `Aegis Ward`, `Radiant Heal`, `Frost Nova`, `Battle Cry`, `Arcane Surge`, and Boss `Sovereign Slam`.
- **Uniform Slay-the-Spire Grammar & Stat Color Coding:** Every chip uses consistent mechanical phrasing (`Deal {VAL} damage.`, `Restore {VAL} HP.`, `Gain {VAL} Shield.`), dynamically computes unit-scaled values colored by scaling stat (`ATK` coral-red, `MND` cyan-blue, `Heal` emerald, `Shield` ice-blue), and exposes full formula & cap nuances via hover tooltips and tap-to-inspect `[?]` popups.

### B. Visuals, Lighting & Kenney 2D RPG UI
- **3D Studio Lighting (`battle_arena_3d.gd` + `unit_visual_3d.gd`):** ACES tonemapping (`tonemap_white = 4.5`), `ProceduralSkyMaterial` cool hemisphere IBL, tight `22m` `SHADOW_ORTHOGONAL` `2048×2048` PCF13 soft key shadows, cool rear rim light, attenuated warm lantern light pools, matte stone roughness tuning (`>= 0.86`), and soft radial foot contact shadows under every miniature.
- **Kenney 2D UI Assets (`assets/kenney/ui/`):** Official Kenney `Fantasy UI Borders`, `UI Pack RPG Expansion`, and `Game Icons` powering ornate modal frames, beveled RPG buttons, HUD resource badges, and structured Character Sheet stat tiles (`ATK`, `MND`, `DEF`, `SPD`, `ROWS` + Gear sockets).

### B. Roster, Items & Encounters
- **7 Playable Heroes:** Sir Aldric (Vanguard), Lyra (Ranger-Cleric), Kael (Berserker), Vex (Alchemist), Sera (Paladin), Orin (Arcanist), Nyx (Assassin).
- **9 Enemies + Act Boss:** Goblin Raider, Orc Bruiser, Bone Marksman, Crypt Ghoul, Hex Acolyte, Bone Sentinel, Orc Warchief (Elite), Crimson Count (Elite), Crypt Overseer (Elite), and The Iron Sovereign (Floor 10 Boss).
- **10 Gear Items & 8 Party Relics:** Includes `Logic Crystal` (+1 Gambit Row), `Echo Circuit` (every 4th Gambit repeats at 55%), `Tactician's Compass` (+22% Row #1), `Synergy Prism` (+20% non-Always Gambits), and `Gambit Overclock` (+1 Row party-wide).
- **8 Interactive Events** (`scripts/data/event_db.gd`) + Shop Buy & Chip Salvage (`45%` Gold refund).

### C. Balance Formulas & Guardrails (`scripts/core/balance_config.gd`)
- **ATB Rate:** `34.0 * (SPD / 30.0)` per second (modified by Haste `1.30×` / Chill `0.70×`).
- **Damage Mitigation:** `100 / (100 + DEF * 8.0)`, minimum `2.0` damage.
- **Anti-Exploit Caps:** Poison max `12` stacks (`2.0s` tick), Burn max `10` stacks (`1.5s` tick), Shield max `75%` Max HP, Lifesteal max `18%` Max HP per proc, Overtime escalates `+40%` damage, `-22%` heal/shield sustain, strips `35%` Shield, and deals `4.5% × Level` Sudden Death Fatigue every `4.0s` past `40.0s`.

### D. Architecture & Automated CI Verification
- **Rendering:** Godot `4.7.2` `gl_compatibility` (WebGL2), single-threaded Web export (`variant/thread_support=false`) for GitHub Pages and mobile Safari/Chrome.
- **CI Gates:**
  1. `tests/verify_game.gd` — Functional smoke, DB integrity, zero-innate-skill invariant, Charge-Interrupt & Detonate checks, full run lifecycle.
  2. `tests/balance_audit.gd` — Quantitative combat win rates, TTK corridors, conditional Gambit power delta (`>= 1.35×`), overtime stalemate break, and dual-window economy check.
  3. `tests/ui_layout_audit.gd` — 6-viewport (`360×640` to `1280×720`) + pre-resize cold-boot responsive UI containment, hit target, scroll, and overlap audit.

---

## 3. Planned / Candidate Upgrades (Future Iterations)
- Custom character portraits & drag-and-drop chip animations inside Gambit Editor.
- Additional Acts / Bosses (Ice Crypt & Obsidian Citadel biomes using Kenney Fantasy/Castle packs).
- Run History & Codex screen to track unlocked Gambit synergies across runs.
