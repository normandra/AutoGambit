# AutoGambit

A 3D tactical autobattler built in **Godot 4.7.2** (`gl_compatibility` / WebGL2) with composable priority Gambits, branching dungeon maps, structured RPG character sheets, studio tabletop lighting, and CC0 **Kenney 3D & 2D UI** assets.

- **Play Live (GitHub Pages):** https://normandra.github.io/AutoGambit/
- **Repository:** https://github.com/normandra/AutoGambit

## Consolidated Iteration History
All iterations live in this single repository with annotated release tags preserving earlier milestones:

- **Iteration 3 (`v3-iter3`):**
  - **FF12 Priority Gambit Ordering + Pythonic Rule Syntax:** Priority handles (`≡ 01`) with click-to-lift/place Move Mode & drag-and-drop reordering, per-row `ON/OFF` switches, and 2-line Pythonic `if target and condition:` / `action() # scaled effect` syntax (including in Enemy Gambit Inspector).
  - **Decluttered "Gilded Obsidian & Illuminated Script" UI:** Floating centered Title & Battle banners, slim glass Top HUD with clickable Relic counter, borderless inline RPG stat chips inside a Hero Ribbon, editorial underline tabs, and focused full-pane Chip Picker on mobile (`< 820px`).
- **Iteration 2 (`v2-iter2`):**
  - **Studio Tabletop Lighting & Shadows:** ACES tonemapping, cool hemisphere IBL, tight `SHADOW_ORTHOGONAL` 2048×2048 PCF13 soft key shadows, cool rim lighting, attenuated warm lantern pools, matte stone finishes, and soft foot contact shadows.
  - **Kenney 2D RPG UI & Character Sheets:** Ornate `Fantasy UI Borders`, `UI Pack RPG Expansion` beveled buttons/panels, and `Game Icons` stat tiles (`ATK`, `MND`, `DEF`, `SPD`, `ROWS`) with hover tooltips and visual HP bars.
  - **Uniform Slay-the-Spire Gambit Cards:** Consistent mechanical phrasing with stat-colored dynamic numbers (`ATK`, `MND`, `Heal`, `Shield`) and full scaling formula & nuance popups (`?`).
  - **Crisp Mobile Portrait Scaling:** Automatic DPR-aware `content_scale_factor` scaling on mobile phones.
- **Iteration 1 (`v1-iter1`):**
  - Core 3D Gambit autobattler (`[Target]` + `[Condition]` → `[Action]`, zero innate character skills), Slay-the-Spire-style branching dungeon map, unit gear & party relics, Kenney 3D diorama & fighters, and 3-tier automated Godot CI tests (`verify_game`, `balance_audit`, `ui_layout_audit`).

## Credits
- **3D Models & Textures:** Kenney (`Mini Dungeon`, `Graveyard Kit`, `Mini Arena`, `Blocky Characters`) — CC0 1.0 Universal (`https://kenney.nl/assets/category:3D/`).
- **2D UI Borders, RPG Controls & Icons:** Kenney (`Fantasy UI Borders`, `UI Pack RPG Expansion`, `Game Icons`) — CC0 1.0 Universal (`https://kenney.nl/assets/category:2D/`).
