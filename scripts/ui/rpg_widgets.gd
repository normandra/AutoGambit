class_name RpgWidgets
extends RefCounted

## Reusable structured RPG widgets built with Kenney 2D UI borders, RPG Expansion
## textures, and Game Icons: Character Sheet Headers, Stat Tiles, Slay-the-Spire
## Gambit Cards, and HUD Resource Badges.


static func build_stat_tile(icon_key: String, short_lbl: String, value_str: String, accent: Color, tooltip_str: String) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.name = "StatTile_" + short_lbl
	tile.tooltip_text = tooltip_str
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tile.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.09, 0.11, 0.16, 0.95), accent.darkened(0.25), 7, 1))
	var sb := tile.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.content_margin_left = 7
		sb.content_margin_right = 8
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 5)
	tile.add_child(hb)

	var tex: Texture2D = UiTheme.get_kenney_icon(icon_key)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(18, 18)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = accent.lightened(0.20)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tr)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)

	var val_lbl := Label.new()
	val_lbl.text = value_str
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(val_lbl)

	var k_lbl := Label.new()
	k_lbl.text = short_lbl
	k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k_lbl.add_theme_font_size_override("font_size", 10)
	k_lbl.add_theme_color_override("font_color", accent.lightened(0.30))
	vb.add_child(k_lbl)

	return tile


static func build_hud_resource_badge(icon_key: String, value_str: String, accent: Color, tooltip_str: String) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.tooltip_text = tooltip_str
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.10, 0.15, 0.92), accent.darkened(0.30), 6, 1))
	var sb := badge.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.content_margin_left = 6
		sb.content_margin_right = 8
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3

	var hb := HBoxContainer.new()
	hb.name = "HBox"
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 5)
	badge.add_child(hb)

	var tex: Texture2D = UiTheme.get_kenney_icon(icon_key)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(16, 16)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = accent.lightened(0.25)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tr)

	var lbl := Label.new()
	lbl.name = "ValLabel"
	lbl.text = value_str
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", accent.lightened(0.45))
	hb.add_child(lbl)
	return badge


static func build_character_sheet_header(unit_data: Dictionary, eff_stats: Dictionary, gear_ids: Array = [], show_rows: bool = true) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "CharacterSheetHeader"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var accent: Color = unit_data.get("accent_color", UiTheme.COL_TARGET)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.11, 0.135, 0.195, 0.98), accent, 10, 2))

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	# Row 1: Identity + Role Tag + Visual HP Bar
	var top_hb := BoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_theme_constant_override("separation", 8)
	vb.add_child(top_hb)

	var id_hb := HBoxContainer.new()
	id_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_hb.add_theme_constant_override("separation", 6)
	top_hb.add_child(id_hb)

	var crest := PanelContainer.new()
	crest.custom_minimum_size = Vector2(30, 30)
	crest.add_theme_stylebox_override("panel", UiTheme.make_panel_style(accent.darkened(0.55), accent, 6, 1))
	var c_sb := crest.get_theme_stylebox("panel") as StyleBoxFlat
	if c_sb != null:
		c_sb.set_content_margin_all(4)
	var crest_tex: Texture2D = UiTheme.get_kenney_icon("atk" if int(eff_stats.get("atk", 0)) >= int(eff_stats.get("mnd", 0)) else "mnd")
	if crest_tex != null:
		var c_icon := TextureRect.new()
		c_icon.texture = crest_tex
		c_icon.custom_minimum_size = Vector2(20, 20)
		c_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		crest.add_child(c_icon)
	id_hb.add_child(crest)

	var name_vb := VBoxContainer.new()
	name_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_vb.add_theme_constant_override("separation", 0)
	id_hb.add_child(name_vb)

	var name_lbl := Label.new()
	name_lbl.text = "%s — %s" % [str(unit_data.get("name", "Unit")), str(unit_data.get("role", ""))]
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	name_vb.add_child(name_lbl)

	# Visual HP Bar + Text
	var hp_cur: int = int(round(float(unit_data.get("hp", eff_stats.get("max_hp", 100)))))
	var hp_max: int = maxi(1, int(eff_stats.get("max_hp", unit_data.get("max_hp", 100))))
	var hp_box := HBoxContainer.new()
	hp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_box.add_theme_constant_override("separation", 6)
	name_vb.add_child(hp_box)

	var hp_icon := TextureRect.new()
	hp_icon.texture = UiTheme.get_kenney_icon("hp")
	hp_icon.custom_minimum_size = Vector2(16, 16)
	hp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hp_box.add_child(hp_icon)

	var hp_bar := ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(84, 14)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.max_value = float(hp_max)
	hp_bar.value = float(hp_cur)
	hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.26, 0.80, 0.44)
	fill.set_corner_radius_all(4)
	var bg_b := StyleBoxFlat.new()
	bg_b.bg_color = Color(0.06, 0.08, 0.11)
	bg_b.set_corner_radius_all(4)
	hp_bar.add_theme_stylebox_override("fill", fill)
	hp_bar.add_theme_stylebox_override("background", bg_b)
	hp_box.add_child(hp_bar)

	var hp_lbl := Label.new()
	hp_lbl.text = "%d / %d HP" % [hp_cur, hp_max]
	hp_lbl.add_theme_font_size_override("font_size", 12)
	hp_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.74))
	hp_box.add_child(hp_lbl)

	# Row 2: Stat Tiles Flow + Gear Sockets
	var stats_flow := HFlowContainer.new()
	stats_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_flow.add_theme_constant_override("h_separation", 6)
	stats_flow.add_theme_constant_override("v_separation", 4)
	vb.add_child(stats_flow)

	var atk_v: int = int(eff_stats.get("atk", 0))
	var mnd_v: int = int(eff_stats.get("mnd", 0))
	var def_v: int = int(eff_stats.get("def", 0))
	var spd_v: int = int(eff_stats.get("spd", 0))
	var mit_pct: int = int(round((1.0 - BalanceConfig.mitigation_factor(float(def_v))) * 100.0))
	var atb_rate: float = BalanceConfig.BASE_ATB_PER_SEC * (float(spd_v) / 30.0)

	stats_flow.add_child(build_stat_tile("atk", "ATK", str(atk_v), Color(1.0, 0.47, 0.35),
		"Attack (%d): Scales physical Strike, Shot, Cleave, Venom, Execute, Snipe, Bash & Blood Slash Gambits." % atk_v))
	stats_flow.add_child(build_stat_tile("mnd", "MND", str(mnd_v), Color(0.36, 0.78, 1.0),
		"Mind (%d): Scales Healing, Shields, Ember Bolt, Chain Lightning, Frost Nova & Detonate Gambits." % mnd_v))
	stats_flow.add_child(build_stat_tile("def", "DEF", str(def_v), Color(0.44, 0.84, 1.0),
		"Defense (%d): Reduces incoming hit damage by %d%% and boosts Shield strength (+0.65× DEF)." % [def_v, mit_pct]))
	stats_flow.add_child(build_stat_tile("spd", "SPD", str(spd_v), Color(0.98, 0.80, 0.32),
		"Speed (%d): Fills ATB at %.1f%% per second (Gambit fires at 100%% ATB)." % [spd_v, atb_rate]))

	if show_rows:
		var rows_v: int = int(eff_stats.get("max_rows", 3))
		stats_flow.add_child(build_stat_tile("rows", "ROWS", str(rows_v), Color(0.74, 0.60, 1.0),
			"Priority Rows (%d): Evaluated strictly top-to-bottom. Expand with Logic Crystal or Relics." % rows_v))

	if not gear_ids.is_empty():
		for gid in gear_ids:
			var g: Dictionary = ItemDB.get_gear(str(gid))
			if not g.is_empty():
				stats_flow.add_child(build_stat_tile("gear", "GEAR", str(g.get("name", gid)).left(14), UiTheme.COL_GOLD,
					"%s\n%s" % [str(g.get("name", gid)), str(g.get("desc", ""))]))

	return card


static func build_gambit_card(
	gambit_id: String,
	upgraded: bool,
	unit_stats: Dictionary,
	cta_btn: Button = null,
	owner_badge: String = "",
	on_inspect: Callable = Callable(),
	narrow: bool = false
) -> PanelContainer:
	var g_def: Dictionary = GambitDB.get_chip(gambit_id)
	var cat: String = str(g_def.get("category", ""))
	var kind: String = str(g_def.get("kind", ""))
	var col: Color = UiTheme.category_color(cat, kind)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.tooltip_text = GambitFormatter.format_chip_tooltip(gambit_id, upgraded, unit_stats)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, col, 9, 2))

	var outer := BoxContainer.new()
	outer.vertical = narrow
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 8)
	card.add_child(outer)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 4)
	outer.add_child(body_vb)

	# Header: Icon + Name + Inspect Button, then compact wrapped Rarity/Stat/Owner subtitle
	var head_hb := HBoxContainer.new()
	head_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_hb.add_theme_constant_override("separation", 6)
	body_vb.add_child(head_hb)

	var icon_p: String = str(g_def.get("icon", ""))
	if icon_p != "" and ResourceLoader.exists(icon_p):
		var icon_tr := TextureRect.new()
		icon_tr.texture = load(icon_p)
		icon_tr.custom_minimum_size = Vector2(24, 24)
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head_hb.add_child(icon_tr)

	var title_lbl := Label.new()
	title_lbl.text = GambitDB.format_chip_label(gambit_id, upgraded)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	head_hb.add_child(title_lbl)

	if on_inspect.is_valid():
		var info_btn := Button.new()
		info_btn.text = "?"
		info_btn.tooltip_text = "Inspect scaling & keyword rules"
		info_btn.custom_minimum_size = Vector2(28, 28)
		UiTheme.style_accent_button(info_btn, Color(0.18, 0.24, 0.36), col)
		info_btn.pressed.connect(on_inspect)
		head_hb.add_child(info_btn)

	var badge_parts: Array[String] = [cat.capitalize(), str(g_def.get("rarity", "common")).capitalize()]
	var stat_pill: String = GambitFormatter.get_chip_badge_text(gambit_id, upgraded)
	if stat_pill != "":
		badge_parts.append(stat_pill)
	if owner_badge != "":
		badge_parts.append(owner_badge)

	var pill_lbl := UiTheme.make_wrap_label(" • ".join(badge_parts), 11, col.lightened(0.42))
	pill_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vb.add_child(pill_lbl)

	# Uniform STS Description with Color-Coded Scaling Numbers
	var rtl := UiTheme.make_rich_desc(GambitFormatter.format_chip_bbcode(gambit_id, upgraded, unit_stats), 13)
	rtl.tooltip_text = card.tooltip_text
	body_vb.add_child(rtl)

	if cta_btn != null:
		cta_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		outer.add_child(cta_btn)

	return card


static func create_inspect_modal(parent_node: Node) -> ResponsiveModal:
	var modal := ResponsiveModal.new("Gambit Scaling & Rules", Vector2(540, 380), true)
	modal.visible = false
	parent_node.add_child(modal)
	return modal
