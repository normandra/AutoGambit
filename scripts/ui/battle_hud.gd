class_name BattleHud
extends Control

## Decluttered Battle Prep & Live Combat HUD:
## - Compact centered Obsidian encounter banner & Boss/Charge telegraph
## - Slimmer world-projected HP/ATB bars
## - Compact floating control dock & Pythonic Enemy Gambit Inspector

signal start_fight_requested
signal edit_gambits_requested
signal speed_toggled(new_speed: float)
signal pause_toggled(is_paused: bool)
signal camera_zoom_requested(mult: float)
signal camera_reset_requested

var _world_layer: Control
var _chrome_margin: MarginContainer
var _chrome_vbox: VBoxContainer
var _top_banner: PanelContainer
var _banner_lbl: Label
var _boss_bar_box: VBoxContainer
var _boss_hp_bar: ProgressBar
var _charge_lbl: Label
var _cam_panel: PanelContainer
var _cam_out_btn: Button
var _cam_fit_btn: Button
var _cam_in_btn: Button
var _bottom_dock: PanelContainer
var _prep_btns_box: BoxContainer
var _live_box: VBoxContainer
var _speed_btn: Button
var _pause_btn: Button
var _feed_lbl: Label

var _unit_widgets: Dictionary = {}
var _popups: Array[Dictionary] = []
var _feed_lines: Array[String] = []
var _speed_mult: float = 1.0
var _paused: bool = false

var _inspector_modal: ResponsiveModal
var _inspector_vbox: VBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.get_app_theme()

	_world_layer = Control.new()
	_world_layer.name = "WorldProjectedOverlay"
	_world_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world_layer.clip_contents = true
	_world_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world_layer)

	_chrome_margin = MarginContainer.new()
	_chrome_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chrome_margin.add_theme_constant_override("margin_left", 10)
	_chrome_margin.add_theme_constant_override("margin_right", 10)
	_chrome_margin.add_theme_constant_override("margin_top", 56)
	_chrome_margin.add_theme_constant_override("margin_bottom", 10)
	_chrome_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chrome_margin)

	_chrome_vbox = VBoxContainer.new()
	_chrome_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chrome_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chrome_vbox.add_theme_constant_override("separation", 4)
	_chrome_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome_margin.add_child(_chrome_vbox)

	# Centered Compact Top Battle Banner (Sculpted Gold-Bronze Plaque)
	_top_banner = PanelContainer.new()
	_top_banner.name = "BattleTopBanner"
	_top_banner.clip_contents = true
	_top_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_top_banner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_top_banner.add_theme_stylebox_override("panel", UiTheme.make_gold_plaque_style(14, 6))
	_chrome_vbox.add_child(_top_banner)

	var top_vb := VBoxContainer.new()
	top_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_vb.add_theme_constant_override("separation", 4)
	_top_banner.add_child(top_vb)

	_banner_lbl = UiTheme.make_wrap_label("Deployment", 14, UiTheme.COL_GOLD)
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.apply_ff12_text_outline(_banner_lbl, 14, UiTheme.COL_GOLD)
	top_vb.add_child(_banner_lbl)

	_boss_bar_box = VBoxContainer.new()
	_boss_bar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_bar_box.visible = false
	_boss_bar_box.add_theme_constant_override("separation", 3)
	top_vb.add_child(_boss_bar_box)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0, 10)
	_boss_hp_bar.show_percentage = false
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.88, 0.24, 0.26)
	sb_fill.set_corner_radius_all(3)
	_boss_hp_bar.add_theme_stylebox_override("fill", sb_fill)
	_boss_bar_box.add_child(_boss_hp_bar)

	_charge_lbl = UiTheme.make_wrap_label("", 11, Color(1.0, 0.82, 0.30))
	_charge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_charge_lbl.visible = false
	_boss_bar_box.add_child(_charge_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome_vbox.add_child(spacer)

	# Compact Floating Camera Controls Pill (- / Fit / +)
	_cam_panel = PanelContainer.new()
	_cam_panel.name = "BattleCameraControls"
	_cam_panel.clip_contents = true
	_cam_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	_cam_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	_cam_panel.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.BORDER_GOLD, 6, 4))
	_chrome_vbox.add_child(_cam_panel)

	var cam_hb := HBoxContainer.new()
	cam_hb.add_theme_constant_override("separation", 4)
	_cam_panel.add_child(cam_hb)

	_cam_out_btn = Button.new()
	_cam_out_btn.name = "CameraZoomOutButton"
	_cam_out_btn.text = "-"
	_cam_out_btn.tooltip_text = "Zoom Out Camera"
	_cam_out_btn.custom_minimum_size = Vector2(32, 28)
	_cam_out_btn.pressed.connect(func(): camera_zoom_requested.emit(1.18))
	cam_hb.add_child(_cam_out_btn)

	_cam_fit_btn = Button.new()
	_cam_fit_btn.name = "CameraFitButton"
	_cam_fit_btn.text = "Fit"
	_cam_fit_btn.tooltip_text = "Reset & Auto-Fit Battle Camera"
	_cam_fit_btn.custom_minimum_size = Vector2(40, 28)
	_cam_fit_btn.pressed.connect(func(): camera_reset_requested.emit())
	cam_hb.add_child(_cam_fit_btn)

	_cam_in_btn = Button.new()
	_cam_in_btn.name = "CameraZoomInButton"
	_cam_in_btn.text = "+"
	_cam_in_btn.tooltip_text = "Zoom In Camera"
	_cam_in_btn.custom_minimum_size = Vector2(32, 28)
	_cam_in_btn.pressed.connect(func(): camera_zoom_requested.emit(0.84))
	cam_hb.add_child(_cam_in_btn)

	# Centered Compact Floating Bottom Dock (Sculpted Gold-Bronze Plaque)
	_bottom_dock = PanelContainer.new()
	_bottom_dock.name = "BattleBottomDock"
	_bottom_dock.clip_contents = true
	_bottom_dock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom_dock.size_flags_vertical = Control.SIZE_SHRINK_END
	_bottom_dock.add_theme_stylebox_override("panel", UiTheme.make_gold_plaque_style(12, 8))
	_chrome_vbox.add_child(_bottom_dock)

	var dock_vb := VBoxContainer.new()
	dock_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_vb.add_theme_constant_override("separation", 6)
	_bottom_dock.add_child(dock_vb)

	_prep_btns_box = BoxContainer.new()
	_prep_btns_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prep_btns_box.add_theme_constant_override("separation", 8)
	dock_vb.add_child(_prep_btns_box)

	var prep_gambit_btn := Button.new()
	prep_gambit_btn.name = "PrepGambitsButton"
	prep_gambit_btn.text = "Gambit Board"
	prep_gambit_btn.icon = UiTheme.get_kenney_icon("gambit")
	prep_gambit_btn.expand_icon = true
	prep_gambit_btn.custom_minimum_size = Vector2(124, 38)
	prep_gambit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(prep_gambit_btn, UiTheme.COL_TARGET, Color.WHITE)
	prep_gambit_btn.pressed.connect(func(): edit_gambits_requested.emit())
	_prep_btns_box.add_child(prep_gambit_btn)

	var fight_btn := Button.new()
	fight_btn.name = "FightButton"
	fight_btn.text = "FIGHT"
	fight_btn.icon = UiTheme.get_kenney_icon("play")
	fight_btn.expand_icon = true
	fight_btn.custom_minimum_size = Vector2(124, 38)
	fight_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(fight_btn, UiTheme.COL_SUPPORT, Color(0.55, 1.0, 0.65))
	fight_btn.pressed.connect(func(): start_fight_requested.emit())
	_prep_btns_box.add_child(fight_btn)

	_live_box = VBoxContainer.new()
	_live_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_live_box.visible = false
	_live_box.add_theme_constant_override("separation", 4)
	dock_vb.add_child(_live_box)

	var live_ctrl := HBoxContainer.new()
	live_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	live_ctrl.add_theme_constant_override("separation", 6)
	_live_box.add_child(live_ctrl)

	_speed_btn = Button.new()
	_speed_btn.name = "SpeedToggleButton"
	_speed_btn.text = "1x"
	_speed_btn.icon = UiTheme.get_kenney_icon("spd")
	_speed_btn.expand_icon = true
	_speed_btn.custom_minimum_size = Vector2(72, 32)
	_speed_btn.pressed.connect(func():
		_speed_mult = 2.0 if _speed_mult < 1.5 else 1.0
		_speed_btn.text = "%dx" % int(_speed_mult)
		speed_toggled.emit(_speed_mult)
	)
	live_ctrl.add_child(_speed_btn)

	_pause_btn = Button.new()
	_pause_btn.name = "PauseToggleButton"
	_pause_btn.text = "Pause"
	_pause_btn.icon = UiTheme.get_kenney_icon("pause")
	_pause_btn.expand_icon = true
	_pause_btn.custom_minimum_size = Vector2(82, 32)
	_pause_btn.pressed.connect(func():
		_paused = not _paused
		_pause_btn.text = "Resume" if _paused else "Pause"
		_pause_btn.icon = UiTheme.get_kenney_icon("play" if _paused else "pause")
		pause_toggled.emit(_paused)
	)
	live_ctrl.add_child(_pause_btn)

	_feed_lbl = UiTheme.make_wrap_label("Combat Ready", 12, UiTheme.COL_TEXT)
	_feed_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	live_ctrl.add_child(_feed_lbl)

	_build_inspector_modal()


func _build_inspector_modal() -> void:
	_inspector_modal = ResponsiveModal.new("Unit Gambit Inspector", Vector2(640, 480), true)
	_inspector_modal.visible = false
	add_child(_inspector_modal)

	var scroll := TouchScrollContainer.new()
	_inspector_modal.get_body_holder().add_child(scroll)

	_inspector_vbox = VBoxContainer.new()
	_inspector_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspector_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_inspector_vbox)


func _ready() -> void:
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_relayout()


func set_top_offset(px: float) -> void:
	if _chrome_margin != null:
		_chrome_margin.add_theme_constant_override("margin_top", maxi(48, int(ceil(px)) + 4))


func _relayout() -> void:
	if _prep_btns_box == null:
		return
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	_prep_btns_box.vertical = vp.x < 380.0
	if _top_banner != null:
		_top_banner.custom_minimum_size.x = minf(maxf(220.0, vp.x - 24.0), 540.0)
	if _bottom_dock != null:
		_bottom_dock.custom_minimum_size.x = minf(maxf(220.0, vp.x - 24.0), 460.0)
	if _feed_lbl != null:
		_feed_lbl.visible = vp.y >= 460.0
	if _cam_out_btn != null:
		var btn_h: float = 26.0 if vp.y < 440.0 else 28.0
		_cam_out_btn.custom_minimum_size = Vector2(32, btn_h)
		_cam_fit_btn.custom_minimum_size = Vector2(40, btn_h)
		_cam_in_btn.custom_minimum_size = Vector2(32, btn_h)


func is_inspector_open() -> bool:
	return _inspector_modal != null and _inspector_modal.visible


func begin_prep(encounter_title: String, units: Array[Dictionary]) -> void:
	_paused = false
	_speed_mult = 1.0
	_speed_btn.text = "1x"
	_pause_btn.text = "Pause"
	_pause_btn.icon = UiTheme.get_kenney_icon("pause")
	_prep_btns_box.visible = true
	_live_box.visible = false
	_boss_bar_box.visible = false
	_charge_lbl.visible = false
	_banner_lbl.text = "%s · Deployment" % encounter_title
	_banner_lbl.tooltip_text = "Tap an ally then a blue pad to move, tap an enemy to inspect, or drag/pinch to pan & zoom."
	_feed_lines.clear()
	_rebuild_unit_widgets(units)


func begin_live(encounter_title: String, units: Array[Dictionary]) -> void:
	_paused = false
	_pause_btn.text = "Pause"
	_pause_btn.icon = UiTheme.get_kenney_icon("pause")
	_prep_btns_box.visible = false
	_live_box.visible = true
	_banner_lbl.text = encounter_title
	_feed_lines.clear()
	_feed_lbl.text = "Battle engaged"
	_rebuild_unit_widgets(units)


func _rebuild_unit_widgets(units: Array[Dictionary]) -> void:
	for ch in _world_layer.get_children():
		ch.queue_free()
	_unit_widgets.clear()
	_popups.clear()

	for u in units:
		var uid: String = str(u["uid"])
		var box := PanelContainer.new()
		box.name = "Bar_" + uid
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.custom_minimum_size = Vector2(108, 30)
		var is_player: bool = str(u.get("team", "player")) == "player"
		box.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.065, 0.10, 0.84), Color(0.32, 0.74, 1.0, 0.78) if is_player else Color(0.95, 0.38, 0.35, 0.78), 5, 1))
		var sb := box.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.content_margin_left = 4
			sb.content_margin_right = 4
			sb.content_margin_top = 2
			sb.content_margin_bottom = 2
		_world_layer.add_child(box)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 2)
		box.add_child(vb)

		var name_lbl := Label.new()
		name_lbl.text = str(u["name"]).left(18)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiTheme.apply_ff12_text_outline(name_lbl, 10, Color.WHITE)
		vb.add_child(name_lbl)

		var hp_bar := ProgressBar.new()
		hp_bar.custom_minimum_size = Vector2(92, 5)
		hp_bar.show_percentage = false
		hp_bar.max_value = maxf(1.0, float(u["max_hp"]))
		hp_bar.value = float(u["hp"])
		var hp_fill := StyleBoxFlat.new()
		hp_fill.bg_color = Color(0.32, 0.88, 0.48) if is_player else Color(0.94, 0.32, 0.32)
		hp_bar.add_theme_stylebox_override("fill", hp_fill)
		vb.add_child(hp_bar)

		var atb_bar := ProgressBar.new()
		atb_bar.custom_minimum_size = Vector2(92, 3)
		atb_bar.show_percentage = false
		atb_bar.max_value = 100.0
		atb_bar.value = float(u.get("atb", 0.0))
		var atb_fill := StyleBoxFlat.new()
		atb_fill.bg_color = Color(0.96, 0.78, 0.25)
		atb_bar.add_theme_stylebox_override("fill", atb_fill)
		vb.add_child(atb_bar)

		var st_lbl := Label.new()
		st_lbl.text = ""
		st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st_lbl.add_theme_font_size_override("font_size", 9)
		st_lbl.add_theme_color_override("font_color", Color(0.85, 0.94, 1.0))
		st_lbl.visible = false
		vb.add_child(st_lbl)

		_unit_widgets[uid] = {
			"panel": box,
			"hp": hp_bar,
			"atb": atb_bar,
			"status": st_lbl,
		}


func sync_from_sim(sim: BattleSimulator, arena: BattleArena3D) -> void:
	if sim == null or arena == null:
		return
	var cam: Camera3D = arena.camera
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var boss_unit: Dictionary = {}
	var charging_unit: Dictionary = {}

	for u in sim.units:
		var uid: String = str(u["uid"])
		if bool(u.get("is_boss", false)) or bool(u.get("is_elite", false)):
			if float(u["hp"]) > 0.0 and (boss_unit.is_empty() or bool(u.get("is_boss", false))):
				boss_unit = u
		if float(u.get("charging_sec", 0.0)) > 0.0 and float(u["hp"]) > 0.0:
			charging_unit = u

		if not _unit_widgets.has(uid):
			continue
		var w: Dictionary = _unit_widgets[uid]
		var panel: PanelContainer = w["panel"]
		var vis: UnitVisual3D = arena.get_visual(uid)
		if float(u["hp"]) <= 0.0 or vis == null or cam == null:
			panel.visible = false
			continue

		var spos: Vector2 = vis.get_head_screen_pos(cam)
		var p_size: Vector2 = panel.get_combined_minimum_size()
		var target_pos: Vector2 = Vector2(spos.x - p_size.x * 0.5, spos.y - p_size.y)
		if target_pos.x < -20.0 or target_pos.x + p_size.x > vp.x + 20.0 or target_pos.y < -10.0 or target_pos.y + p_size.y > vp.y + 10.0:
			panel.visible = false
			continue

		panel.visible = true
		panel.position = Vector2(clampf(target_pos.x, 4.0, maxf(4.0, vp.x - p_size.x - 4.0)), clampf(target_pos.y, 4.0, maxf(4.0, vp.y - p_size.y - 4.0)))
		(w["hp"] as ProgressBar).max_value = maxf(1.0, float(u["max_hp"]))
		(w["hp"] as ProgressBar).value = float(u["hp"])
		(w["atb"] as ProgressBar).value = float(u.get("atb", 0.0))

		var tags: Array[String] = []
		if float(u.get("shield", 0.0)) > 1.0:
			tags.append("SH:%d" % int(round(float(u["shield"]))))
		if int(u.get("poison", 0)) > 0:
			tags.append("PSN:%d" % int(u["poison"]))
		if int(u.get("burn", 0)) > 0:
			tags.append("BRN:%d" % int(u["burn"]))
		if float(u.get("vulnerable_sec", 0.0)) > 0.0:
			tags.append("VULN")
		if float(u.get("chill_sec", 0.0)) > 0.0:
			tags.append("CHILL")
		if float(u.get("might_sec", 0.0)) > 0.0:
			tags.append("MIGHT")
		var st_lbl: Label = w["status"]
		st_lbl.visible = not tags.is_empty()
		if not tags.is_empty():
			st_lbl.text = " ".join(tags)

	if not boss_unit.is_empty():
		_boss_bar_box.visible = true
		_boss_hp_bar.max_value = maxf(1.0, float(boss_unit["max_hp"]))
		_boss_hp_bar.value = float(boss_unit["hp"])
	else:
		_boss_bar_box.visible = false

	if not charging_unit.is_empty():
		_boss_bar_box.visible = true
		_charge_lbl.visible = true
		_charge_lbl.text = "CHARGING: %s (%.1fs) — Interrupt with Bash!" % [str(charging_unit["name"]), float(charging_unit["charging_sec"])]
	else:
		_charge_lbl.visible = false


func sync_prep_positions(party: Array[Dictionary], arena: BattleArena3D) -> void:
	if arena == null or arena.camera == null:
		return
	var cam: Camera3D = arena.camera
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	for uid in _unit_widgets.keys():
		var w: Dictionary = _unit_widgets[uid]
		var panel: PanelContainer = w["panel"]
		var vis: UnitVisual3D = arena.get_visual(uid)
		if vis == null:
			panel.visible = false
			continue
		var spos: Vector2 = vis.get_head_screen_pos(cam)
		var p_size: Vector2 = panel.get_combined_minimum_size()
		var target_pos: Vector2 = Vector2(spos.x - p_size.x * 0.5, spos.y - p_size.y)
		if target_pos.x < -10.0 or target_pos.x + p_size.x > vp.x + 10.0 or target_pos.y < -10.0 or target_pos.y + p_size.y > vp.y + 10.0:
			panel.visible = false
		else:
			panel.visible = true
			panel.position = Vector2(clampf(target_pos.x, 4.0, maxf(4.0, vp.x - p_size.x - 4.0)), clampf(target_pos.y, 4.0, maxf(4.0, vp.y - p_size.y - 4.0)))
	for u in party:
		var uid: String = str(u["uid"])
		if _unit_widgets.has(uid):
			(_unit_widgets[uid]["hp"] as ProgressBar).value = float(u["hp"])


func add_feed_line(line: String) -> void:
	_feed_lines.append(line)
	if _feed_lines.size() > 1:
		_feed_lines.pop_front()
	if _feed_lbl != null:
		_feed_lbl.text = _feed_lines[0]


func spawn_world_popup(world_pos: Vector3, cam: Camera3D, text_str: String, color: Color) -> void:
	if cam == null or cam.is_position_behind(world_pos):
		return
	var spos: Vector2 = cam.unproject_position(world_pos)
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	if spos.x < 10.0 or spos.x > vp.x - 40.0 or spos.y < 10.0 or spos.y > vp.y - 20.0:
		return
	var lbl := Label.new()
	lbl.text = text_str
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = Vector2(clampf(spos.x - 20.0, 4.0, maxf(4.0, vp.x - 90.0)), clampf(spos.y - 16.0, 4.0, maxf(4.0, vp.y - 28.0)))
	_world_layer.add_child(lbl)
	_popups.append({"lbl": lbl, "life": 0.75})


func _process(delta: float) -> void:
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["life"] = float(p["life"]) - delta
		var lbl: Label = p["lbl"]
		if float(p["life"]) <= 0.0 or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			_popups.remove_at(i)
		else:
			lbl.position.y -= 28.0 * delta
			lbl.modulate.a = clampf(float(p["life"]) * 1.6, 0.0, 1.0)


func show_unit_inspector(unit_data: Dictionary) -> void:
	if unit_data.is_empty():
		return
	for ch in _inspector_vbox.get_children():
		ch.queue_free()

	_inspector_modal.set_modal_title("%s — Combat Profile" % str(unit_data.get("name", "Unit")))
	var rows: Array = unit_data.get("resolved_rows", unit_data.get("rows", []))
	var eff: Dictionary = {
		"max_hp": int(round(float(unit_data.get("max_hp", 100)))),
		"atk": int(unit_data.get("atk", 10)),
		"mnd": int(unit_data.get("mnd", 10)),
		"def": int(unit_data.get("def", 0)),
		"spd": int(unit_data.get("spd", 28)),
		"max_rows": rows.size(),
		"support_mult": 0.0,
	}
	_inspector_vbox.add_child(RpgWidgets.build_character_sheet_header(unit_data, eff, [], true))
	_inspector_vbox.add_child(UiTheme.make_wrap_label("Gambits (Evaluated Top to Bottom):", 13, UiTheme.COL_GOLD))

	var narrow_insp: bool = UiTheme.get_safe_vp_size(self).x < 520.0
	for idx in range(rows.size()):
		var r: Dictionary = rows[idx]
		var t_id: String = str(r.get("target", ""))
		var c_id: String = str(r.get("condition", ""))
		var a_id: String = str(r.get("action", ""))
		var tone: String = "blue" if GambitDB.is_support_row(t_id, a_id) else "red"

		var row_wrap := VBoxContainer.new()
		row_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_wrap.add_theme_constant_override("separation", 3)
		_inspector_vbox.add_child(row_wrap)

		var bar := PanelContainer.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.tooltip_text = GambitFormatter.format_chip_tooltip(a_id, false, eff)
		bar.add_theme_stylebox_override("panel", UiTheme.make_gambit_bar_style(tone))
		row_wrap.add_child(bar)

		var bar_box := BoxContainer.new()
		bar_box.vertical = narrow_insp
		bar_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_box.add_theme_constant_override("separation", 6)
		bar.add_child(bar_box)

		var left_hb := HBoxContainer.new()
		left_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_hb.add_theme_constant_override("separation", 6)
		bar_box.add_child(left_hb)

		var num := Label.new()
		num.text = "%02d" % (idx + 1)
		num.custom_minimum_size = Vector2(22, 24)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.apply_ff12_text_outline(num, 12, UiTheme.COL_GOLD)
		left_hb.add_child(num)

		var cond_lbl := UiTheme.make_wrap_label("%s : %s" % [GambitDB.get_ff_label(t_id, false), GambitDB.get_ff_label(c_id, false)], 13, Color.WHITE)
		cond_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.apply_ff12_text_outline(cond_lbl, 13, Color.WHITE)
		left_hb.add_child(cond_lbl)

		var cap := PanelContainer.new()
		cap.custom_minimum_size = Vector2(128, 28)
		cap.add_theme_stylebox_override("panel", UiTheme.make_gambit_capsule_style(tone, false, false))
		bar_box.add_child(cap)

		var cap_hb := HBoxContainer.new()
		cap_hb.add_theme_constant_override("separation", 5)
		cap.add_child(cap_hb)

		var arr := TextureRect.new()
		arr.texture = UiTheme.get_kenney_icon("ff_arrow")
		arr.custom_minimum_size = Vector2(14, 14)
		arr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		arr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cap_hb.add_child(arr)

		var act_lbl := Label.new()
		act_lbl.text = GambitDB.get_ff_label(a_id, false)
		UiTheme.apply_ff12_text_outline(act_lbl, 13, Color.WHITE)
		cap_hb.add_child(act_lbl)

		var eff_rtl := UiTheme.make_rich_desc("    " + GambitFormatter.format_row_effect_bbcode(t_id, c_id, a_id, 0, eff, [], idx, true), 12)
		row_wrap.add_child(eff_rtl)

	_inspector_modal.visible = true
