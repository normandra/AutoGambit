# AutoGambit

A 3D tactical autobattler built in **Godot 4.7.2** (`gl_compatibility` / WebGL2) with composable priority Gambits, branching dungeon maps, structured RPG character sheets, studio tabletop lighting, and CC0 **Kenney 3D & 2D UI** assets.

- **Play Live (GitHub Pages):** https://normandra.github.io/AutoGambit/
- **Repository:** https://github.com/normandra/AutoGambit

## Consolidated Iteration History
All iterations live in this single repository with annotated release tags preserving earlier milestones:

- **Iteration 5 (`v5-iter5`):**
  - **Mobile Touch Scrolling Fix:** Reworked `TouchScrollContainer` to handle `InputEventScreenTouch`, `InputEventScreenDrag`, `InputEventPanGesture`, and mouse wheel in `_input()` with topmost modal hit guards and tap-vs-drag suppression so touch scrolling works smoothly over buttons and cards across all mobile screens.
  - **Auto-Fit Battle Camera Framing:** Computed exact frustum fit across all 6×3 formation tiles for every viewport aspect ratio (including narrow portrait phones like `390×844` and `360×640`) with dynamic depth-fog and shadow distance scaling so no fighters get cut off.
  - **Interactive Battle Camera Zoom & Pan:** Added smooth damped camera pan & zoom across mobile (1-finger drag pan, 2-finger pinch zoom), desktop (mouse wheel, drag pan, trackpad gestures, `+`/`-`/`R`), and compact on-screen `-` / `Fit` / `+` controls.
- **Iteration 4 (`v4-iter4`):**
  - **Authentic FF12 Glossy Metallic Gambit Bars:** Replaced code-like rule formatting with natural FF12 bars (`ON | Target : Condition | ▶ Action`) skinned with glossy Sapphire-Blue (support), Rose-Crimson (offense), Pewter-Slate (disabled), and Imperial Gold (swap) SVG gradients plus semicircular curved Action capsules and a pointing-glove row selector.
  - **Stylized Fantasy Portraits & Typography:** Generated 7 matching painterly RPG Hero Portraits + atmospheric Ivalice backdrop, bundled **Cinzel** carved serif display & **Lato** outlined fonts, and sculpted bronze/indigo filigree UI frames, plaques, and gemstone buttons across every modal and HUD.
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
- **Fonts:** Cinzel & Lato — SIL Open Font License 1.1.
