class_name TitleOverlay
extends Control

## Cold-boot-safe Title Screen leaving >= 35% clear center for the 3D Kenney Diorama.

signal start_run_requested(seed_val: int)

var _margin: MarginContainer
var _root_vbox: VBoxContainer
var _top_card: PanelContainer
var _bottom_card: PanelContainer
var _how_modal: ResponsiveModal
var _seed_val: int = 0
var _seed_lbl: Label
var _sub_lbl: Label
var _btn_box: BoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	theme = UiTheme.get_app_theme()
	_seed_val = (int(Time.get_unix_time_from_system()) & 0xFFFF) + 101

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.add_theme_constant_override("margin_left", 16)
	_margin.add_theme_constant_override("margin_right", 16)
	_margin.add_theme_constant_override("margin_top", 14)
	_margin.add_theme_constant_override("margin_bottom", 14)
	_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_margin)

	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_margin.add_child(_root_vbox)

	# Top Title Card
	_top_card = PanelContainer.new()
	_top_card.name = "TitleTopCard"
	_top_card.clip_contents = true
	_top_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_top_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.085, 0.105, 0.155, 0.90), UiTheme.BORDER_GOLD, 12, 2))
	_root_vbox.add_child(_top_card)

	var top_vb := VBoxContainer.new()
	top_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_vb.add_theme_constant_override("separation", 4)
	_top_card.add_child(top_vb)

	var title_lbl := Label.new()
	title_lbl.text = "AUTOGAMBIT"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	top_vb.add_child(title_lbl)

	top_vb.add_child(UiTheme.make_kenney_divider(UiTheme.BORDER_GOLD))

	_sub_lbl = UiTheme.make_wrap_label("Tactics Written in Steel", 14, UiTheme.COL_MUTED)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_vb.add_child(_sub_lbl)

	# Clear Center Spacer revealing the 3D Kenney Dungeon
	var spacer := Control.new()
	spacer.name = "TitleCenterSpacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vbox.add_child(spacer)

	# Bottom CTA Card
	_bottom_card = PanelContainer.new()
	_bottom_card.name = "TitleBottomCard"
	_bottom_card.clip_contents = true
	_bottom_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bottom_card.size_flags_vertical = Control.SIZE_SHRINK_END
	_bottom_card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.085, 0.105, 0.155, 0.92), UiTheme.BORDER_SLATE, 12, 2))
	_root_vbox.add_child(_bottom_card)

	var bot_vb := VBoxContainer.new()
	bot_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_vb.add_theme_constant_override("separation", 8)
	_bottom_card.add_child(bot_vb)

	_btn_box = BoxContainer.new()
	_btn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_box.add_theme_constant_override("separation", 8)
	bot_vb.add_child(_btn_box)

	var start_btn := Button.new()
	start_btn.name = "StartRunButton"
	start_btn.text = "New Expedition"
	start_btn.icon = UiTheme.get_kenney_icon("play")
	start_btn.expand_icon = true
	start_btn.custom_minimum_size = Vector2(140, 44)
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(start_btn, Color(0.18, 0.56, 0.36), Color(0.45, 0.95, 0.65))
	start_btn.pressed.connect(func(): start_run_requested.emit(_seed_val))
	_btn_box.add_child(start_btn)

	var how_btn := Button.new()
	how_btn.name = "HowItWorksButton"
	how_btn.text = "Field Guide"
	how_btn.icon = UiTheme.get_kenney_icon("info")
	how_btn.expand_icon = true
	how_btn.custom_minimum_size = Vector2(130, 44)
	how_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(how_btn, Color(0.18, 0.36, 0.58), UiTheme.COL_TARGET)
	how_btn.pressed.connect(func():
		if _how_modal != null:
			_how_modal.visible = true
	)
	_btn_box.add_child(how_btn)

	var seed_row := HBoxContainer.new()
	seed_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_row.add_theme_constant_override("separation", 8)
	bot_vb.add_child(seed_row)

	_seed_lbl = UiTheme.make_wrap_label("Expedition Seed: #%d" % _seed_val, 12, UiTheme.COL_MUTED)
	_seed_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seed_row.add_child(_seed_lbl)

	var reroll_btn := Button.new()
	reroll_btn.text = "New Seed"
	reroll_btn.custom_minimum_size = Vector2(88, 32)
	reroll_btn.pressed.connect(func():
		_seed_val = (_seed_val * 48271 + 17) & 0x7FFF
		_seed_lbl.text = "Expedition Seed: #%d" % _seed_val
	)
	seed_row.add_child(reroll_btn)

	_build_how_modal()


func _build_how_modal() -> void:
	_how_modal = ResponsiveModal.new("Tactician's Field Guide", Vector2(640, 440), true)
	_how_modal.visible = false
	add_child(_how_modal)

	var scroll := TouchScrollContainer.new()
	_how_modal.get_body_holder().add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)

	var rules: Array[Dictionary] = [
		{"title": "1. Command by Gambit", "icon": "gambit", "col": UiTheme.COL_TARGET,
			"body": "Units act solely from their Gambit Board. Combine a Target, a Trigger, and an Action on each row."},
		{"title": "2. Top-to-Bottom Priority", "icon": "rows", "col": UiTheme.COL_COND,
			"body": "At 100% ATB, a unit checks Row #1 first and executes the highest row whose Target exists and Trigger is true."},
		{"title": "3. Scaling & Conditional Power", "icon": "atk", "col": UiTheme.COL_ACTION,
			"body": "Action numbers scale directly with ATK (red) or MND (blue). Specific Triggers multiply power higher than Always."},
		{"title": "4. Scout & Counter", "icon": "floor", "col": UiTheme.COL_SUPPORT,
			"body": "Tap enemies to inspect their Gambits, drag allies onto tactical pads, and interrupt Charging strikes."},
	]
	for r in rules:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, r["col"], 8, 1))
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)
		var ic := TextureRect.new()
		ic.texture = UiTheme.get_kenney_icon(str(r["icon"]))
		ic.custom_minimum_size = Vector2(22, 22)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)
		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_child(UiTheme.make_wrap_label(str(r["title"]), 14, UiTheme.COL_GOLD))
		cvb.add_child(UiTheme.make_wrap_label(str(r["body"]), 13, UiTheme.COL_TEXT))
		hb.add_child(cvb)
		vb.add_child(card)


func _ready() -> void:
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_relayout()


func _relayout() -> void:
	if _btn_box == null:
		return
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	_btn_box.vertical = vp.x < 440.0
	var compact: bool = vp.y < 540.0 or vp.x < 480.0
	_sub_lbl.text = "Tactics in Steel" if compact else "Tactics Written in Steel"
	var m: int = 8 if vp.y < 540.0 else 14
	_margin.add_theme_constant_override("margin_top", m)
	_margin.add_theme_constant_override("margin_bottom", m)


func get_top_chrome() -> Control:
	return _top_card


func get_bottom_chrome() -> Control:
	return _bottom_card
