class_name RpgWidgets
extends RefCounted

## Stylized Ivalice RPG UI widgets:
## - Hero Portrait Avatars with active gold / idle steel filigree frames
## - Sculpted Hero Ribbon with portrait thumbnail, Cinzel title & beveled HP bar
## - Borderless translucent Stat Chips & HUD resource badges
## - Sculpted metallic Gambit Cards with natural FF12 labels & Slay-the-Spire numbers


static func build_hero_portrait_card(unit_data: Dictionary, active: bool, compact: bool = false, on_click: Callable = Callable()) -> Button:
	var sz: Vector2 = Vector2(54, 58) if compact else Vector2(74, 78)
	var btn := Button.new()
	btn.name = "HeroPortrait_" + str(unit_data.get("uid", unit_data.get("id", "unit")))
	btn.custom_minimum_size = sz
	btn.tooltip_text = "%s — %s" % [str(unit_data.get("name", "Unit")), str(unit_data.get("role", ""))]
	btn.clip_contents = true

	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(0.06, 0.08, 0.13, 0.96)
	flat.set_border_width_all(0)
	flat.set_corner_radius_all(6)
	flat.set_content_margin_all(2)
	btn.add_theme_stylebox_override("normal", flat)
	btn.add_theme_stylebox_override("hover", flat)
	btn.add_theme_stylebox_override("pressed", flat)

	var p_path: String = str(unit_data.get("portrait", UnitDB.get_hero_portrait_path(str(unit_data.get("hero_id", "")))))
	var p_tex: Texture2D = UiTheme._load_tex(p_path)
	if p_tex != null:
		var tr := TextureRect.new()
		tr.texture = p_tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.modulate = Color.WHITE if active else Color(0.45, 0.50, 0.62, 0.78)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tr)

	# Bottom dark gradient strip for crisp readable Hero name
	var band := ColorRect.new()
	band.color = Color(0.03, 0.04, 0.08, 0.78)
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_top = -17.0
	band.offset_bottom = 0.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(band)

	var nm := Label.new()
	nm.text = str(unit_data.get("name", "Hero")).replace("Sir ", "").left(9)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	nm.offset_top = -18.0
	nm.offset_bottom = -1.0
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_ff12_text_outline(nm, 10 if compact else 11, UiTheme.COL_GOLD if active else Color(0.75, 0.80, 0.90))
	btn.add_child(nm)

	# Filigree Frame Overlay
	var frame_tex: Texture2D = UiTheme._load_tex(UiTheme.TEX_PORTRAIT_ACTIVE if active else UiTheme.TEX_PORTRAIT_IDLE)
	if frame_tex != null:
		var np := NinePatchRect.new()
		np.texture = frame_tex
		np.patch_margin_left = 10
		np.patch_margin_right = 10
		np.patch_margin_top = 10
		np.patch_margin_bottom = 10
		np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(np)

	if on_click.is_valid():
		btn.pressed.connect(on_click)
	return btn


static func build_stat_tile(icon_key: String, short_lbl: String, value_str: String, accent: Color, tooltip_str: String) -> PanelContainer:
	var tile := PanelContainer.new()
	tile.name = "StatTile_" + short_lbl
	tile.tooltip_text = tooltip_str
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.070, 0.115, 0.78)
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 6
	sb.content_margin_right = 7
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	tile.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 4)
	tile.add_child(hb)

	var tex: Texture2D = UiTheme.get_kenney_icon(icon_key)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(15, 15)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = accent.lightened(0.25)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tr)

	var val_lbl := Label.new()
	val_lbl.text = value_str
	val_lbl.custom_minimum_size = Vector2(10, 14)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_ff12_text_outline(val_lbl, 12, Color.WHITE)
	hb.add_child(val_lbl)

	var k_lbl := Label.new()
	k_lbl.text = short_lbl
	k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k_lbl.add_theme_font_override("font", UiTheme.get_bold_font())
	k_lbl.add_theme_font_size_override("font_size", 10)
	k_lbl.add_theme_color_override("font_color", accent.lightened(0.35))
	hb.add_child(k_lbl)

	return tile


static func build_hud_resource_badge(icon_key: String, value_str: String, accent: Color, tooltip_str: String) -> PanelContainer:
	var badge := PanelContainer.new()
	badge.tooltip_text = tooltip_str
	badge.mouse_filter = Control.MOUSE_FILTER_PASS
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb.set_border_width_all(0)
	sb.content_margin_left = 4
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.name = "HBox"
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 5)
	badge.add_child(hb)

	var tex: Texture2D = UiTheme.get_kenney_icon(icon_key)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.custom_minimum_size = Vector2(15, 15)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = accent.lightened(0.25)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tr)

	var lbl := Label.new()
	lbl.name = "ValLabel"
	lbl.text = value_str
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.apply_ff12_text_outline(lbl, 13, accent.lightened(0.42))
	hb.add_child(lbl)
	return badge


static func build_character_sheet_header(unit_data: Dictionary, eff_stats: Dictionary, gear_ids: Array = [], show_rows: bool = true) -> PanelContainer:
	var accent: Color = unit_data.get("accent_color", UiTheme.COL_TARGET)
	var card := PanelContainer.new()
	card.name = "CharacterSheetHeader"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(accent, 10, 7))

	var outer_hb := HBoxContainer.new()
	outer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_hb.add_theme_constant_override("separation", 10)
	card.add_child(outer_hb)

	var p_path: String = str(unit_data.get("portrait", UnitDB.get_hero_portrait_path(str(unit_data.get("hero_id", "")))))
	var p_tex: Texture2D = UiTheme._load_tex(p_path)
	if p_tex != null:
		var p_holder := Control.new()
		p_holder.custom_minimum_size = Vector2(44, 44)
		p_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var p_tr := TextureRect.new()
		p_tr.texture = p_tex
		p_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p_holder.add_child(p_tr)
		var f_tex := UiTheme._load_tex(UiTheme.TEX_PORTRAIT_ACTIVE)
		if f_tex != null:
			var np := NinePatchRect.new()
			np.texture = f_tex
			np.patch_margin_left = 8
			np.patch_margin_right = 8
			np.patch_margin_top = 8
			np.patch_margin_bottom = 8
			np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			p_holder.add_child(np)
		outer_hb.add_child(p_holder)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 5)
	outer_hb.add_child(vb)

	# Row 1: Engraved Name + Role + Sleek HP Bar
	var id_hb := HBoxContainer.new()
	id_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_hb.add_theme_constant_override("separation", 6)
	vb.add_child(id_hb)

	var name_lbl := Label.new()
	name_lbl.text = str(unit_data.get("name", "Unit"))
	UiTheme.apply_display_font(name_lbl, 16, UiTheme.COL_GOLD)
	id_hb.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = str(unit_data.get("role", ""))
	role_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_lbl.clip_text = true
	role_lbl.add_theme_font_size_override("font_size", 12)
	role_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)
	id_hb.add_child(role_lbl)

	var hp_cur: int = int(round(float(unit_data.get("hp", eff_stats.get("max_hp", 100)))))
	var hp_max: int = maxi(1, int(eff_stats.get("max_hp", unit_data.get("max_hp", 100))))

	var hp_bar := ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(68, 9)
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.max_value = float(hp_max)
	hp_bar.value = float(hp_cur)
	hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.28, 0.84, 0.50)
	fill.border_color = Color(0.75, 1.0, 0.85, 0.6)
	fill.border_width_top = 1
	fill.set_corner_radius_all(3)
	var bg_b := StyleBoxFlat.new()
	bg_b.bg_color = Color(0.04, 0.05, 0.09)
	bg_b.border_color = Color(0.32, 0.38, 0.50, 0.7)
	bg_b.set_border_width_all(1)
	bg_b.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("fill", fill)
	hp_bar.add_theme_stylebox_override("background", bg_b)
	id_hb.add_child(hp_bar)

	var hp_lbl := Label.new()
	hp_lbl.text = "%d/%d" % [hp_cur, hp_max]
	UiTheme.apply_ff12_text_outline(hp_lbl, 12, Color(0.70, 0.96, 0.78))
	id_hb.add_child(hp_lbl)

	vb.add_child(UiTheme.make_hairline())

	# Row 2: Borderless Stat Chips
	var stats_flow := HFlowContainer.new()
	stats_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_flow.add_theme_constant_override("h_separation", 5)
	stats_flow.add_theme_constant_override("v_separation", 4)
	vb.add_child(stats_flow)

	var atk_v: int = int(eff_stats.get("atk", 0))
	var mnd_v: int = int(eff_stats.get("mnd", 0))
	var def_v: int = int(eff_stats.get("def", 0))
	var spd_v: int = int(eff_stats.get("spd", 0))
	var mit_pct: int = int(round((1.0 - BalanceConfig.mitigation_factor(float(def_v))) * 100.0))
	var atb_rate: float = BalanceConfig.BASE_ATB_PER_SEC * (float(spd_v) / 30.0)

	stats_flow.add_child(build_stat_tile("atk", "ATK", str(atk_v), Color(1.0, 0.48, 0.42),
		"Attack (%d): Scales physical Strike, Shot, Cleave, Venom, Execute, Snipe, Bash & Blood Slash Gambits." % atk_v))
	stats_flow.add_child(build_stat_tile("mnd", "MND", str(mnd_v), Color(0.40, 0.82, 1.0),
		"Mind (%d): Scales Healing, Shields, Ember Bolt, Chain Lightning, Frost Nova & Detonate Gambits." % mnd_v))
	stats_flow.add_child(build_stat_tile("def", "DEF", str(def_v), Color(0.46, 0.84, 1.0),
		"Defense (%d): Reduces incoming hit damage by %d%% and boosts Shield strength (+0.65× DEF)." % [def_v, mit_pct]))
	stats_flow.add_child(build_stat_tile("spd", "SPD", str(spd_v), Color(0.96, 0.80, 0.36),
		"Speed (%d): Fills ATB at %.1f%% per second (Gambit fires at 100%% ATB)." % [spd_v, atb_rate]))

	if show_rows:
		var rows_v: int = int(eff_stats.get("max_rows", 3))
		stats_flow.add_child(build_stat_tile("rows", "ROWS", str(rows_v), Color(0.76, 0.62, 1.0),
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
	card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(col, 10, 7))

	var outer := BoxContainer.new()
	outer.vertical = narrow
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("separation", 8)
	card.add_child(outer)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 3)
	outer.add_child(body_vb)

	# Header: Icon + Crisp FF12 Label + Inspect Button
	var head_hb := HBoxContainer.new()
	head_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_hb.add_theme_constant_override("separation", 6)
	body_vb.add_child(head_hb)

	var icon_p: String = str(g_def.get("icon", ""))
	if icon_p != "" and ResourceLoader.exists(icon_p):
		var icon_tr := TextureRect.new()
		icon_tr.texture = load(icon_p)
		icon_tr.custom_minimum_size = Vector2(20, 20)
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head_hb.add_child(icon_tr)

	var title_lbl := UiTheme.make_wrap_label(GambitDB.get_ff_label(gambit_id, upgraded), 14, UiTheme.COL_GOLD if upgraded else Color.WHITE)
	UiTheme.apply_ff12_text_outline(title_lbl, 14, UiTheme.COL_GOLD if upgraded else Color.WHITE)
	head_hb.add_child(title_lbl)

	if on_inspect.is_valid():
		var info_btn := Button.new()
		info_btn.text = "?"
		info_btn.tooltip_text = "Inspect scaling & keyword rules"
		info_btn.custom_minimum_size = Vector2(26, 26)
		UiTheme.style_accent_button(info_btn, col, col)
		info_btn.pressed.connect(on_inspect)
		head_hb.add_child(info_btn)

	var badge_parts: Array[String] = [cat.capitalize(), str(g_def.get("rarity", "common")).capitalize()]
	var stat_pill: String = GambitFormatter.get_chip_badge_text(gambit_id, upgraded)
	if stat_pill != "":
		badge_parts.append(stat_pill)
	if owner_badge != "":
		badge_parts.append(owner_badge)

	var pill_lbl := UiTheme.make_wrap_label(" · ".join(badge_parts), 11, col.lightened(0.45))
	pill_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_vb.add_child(pill_lbl)

	# Uniform STS Description with Color-Coded Scaling Numbers
	var rtl := UiTheme.make_rich_desc(GambitFormatter.format_chip_bbcode(gambit_id, upgraded, unit_stats), 12)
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
