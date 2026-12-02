class_name TopHudBar
extends MarginContainer

## Adaptive 1-row (desktop) / 2-row (narrow phone) persistent Top Run HUD.

signal open_gambits_requested
signal toggle_audio_requested

var _panel: PanelContainer
var _outer_box: BoxContainer
var _info_row: HBoxContainer
var _action_row: HBoxContainer
var _floor_lbl: Label
var _gold_lbl: Label
var _party_lbl: Label
var _relic_lbl: Label
var _gambits_btn: Button
var _mute_btn: Button
var _relic_modal: ResponsiveModal
var _relic_list_box: VBoxContainer
var _last_run_state: RunState = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.get_app_theme()
	add_theme_constant_override("margin_left", 8)
	add_theme_constant_override("margin_right", 8)
	add_theme_constant_override("margin_top", 6)

	_panel = PanelContainer.new()
	_panel.name = "TopHudPanel"
	_panel.clip_contents = true
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.09, 0.11, 0.16, 0.93), UiTheme.BORDER_SLATE, 10, 2))
	add_child(_panel)

	_outer_box = BoxContainer.new()
	_outer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outer_box.add_theme_constant_override("separation", 8)
	_panel.add_child(_outer_box)

	_info_row = HBoxContainer.new()
	_info_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_row.add_theme_constant_override("separation", 10)
	_outer_box.add_child(_info_row)

	_floor_lbl = _make_pill("Floor 0/10", UiTheme.COL_TEXT)
	_gold_lbl = _make_pill("45 Gold", UiTheme.COL_GOLD)
	_party_lbl = _make_pill("2 Heroes", Color(0.50, 0.90, 0.62))
	_relic_lbl = _make_pill("Relics: 0", Color(0.76, 0.62, 1.0))

	_info_row.add_child(_floor_lbl)
	_info_row.add_child(_gold_lbl)
	_info_row.add_child(_party_lbl)
	_info_row.add_child(_relic_lbl)

	_action_row = HBoxContainer.new()
	_action_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	_action_row.add_theme_constant_override("separation", 6)
	_outer_box.add_child(_action_row)

	var relics_btn := Button.new()
	relics_btn.name = "RelicsInfoButton"
	relics_btn.text = "Relics"
	relics_btn.custom_minimum_size = Vector2(68, 32)
	relics_btn.pressed.connect(_open_relics_modal)
	_action_row.add_child(relics_btn)

	_gambits_btn = Button.new()
	_gambits_btn.name = "TopGambitsButton"
	_gambits_btn.text = "Gambits & Gear"
	_gambits_btn.custom_minimum_size = Vector2(118, 32)
	UiTheme.style_accent_button(_gambits_btn, UiTheme.COL_TARGET, Color.WHITE)
	_gambits_btn.pressed.connect(func(): open_gambits_requested.emit())
	_action_row.add_child(_gambits_btn)

	_mute_btn = Button.new()
	_mute_btn.name = "AudioToggleButton"
	_mute_btn.text = "SFX On"
	_mute_btn.custom_minimum_size = Vector2(72, 32)
	_mute_btn.pressed.connect(func(): toggle_audio_requested.emit())
	_action_row.add_child(_mute_btn)


func _make_pill(txt: String, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.clip_text = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", col)
	return l


func _ready() -> void:
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_relayout()


func refresh(run_state: RunState, allow_gambits_edit: bool, is_muted: bool) -> void:
	_last_run_state = run_state
	if run_state == null:
		return
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var narrow: bool = vp.x < 620.0
	var act_tag: String = "" if run_state.act_number == 1 else ("A%d " % run_state.act_number)
	_floor_lbl.text = "%sF%d/%d" % [act_tag, run_state.floor_index, MapGenerator.TOTAL_FLOORS] if narrow else "%sFloor %d / %d" % [act_tag, run_state.floor_index, MapGenerator.TOTAL_FLOORS]
	_gold_lbl.text = "%dG" % run_state.gold if narrow else "%d Gold" % run_state.gold

	var total_hp: int = 0
	var total_max: int = 0
	for u in run_state.party:
		var eff: Dictionary = run_state.get_effective_stats(u)
		total_hp += int(u["hp"])
		total_max += int(eff["max_hp"])
	_party_lbl.text = "%d/%d HP" % [total_hp, total_max] if narrow else "Party: %d/%d HP" % [total_hp, total_max]
	_relic_lbl.text = "R:%d" % run_state.relic_ids.size() if narrow else "Relics: %d" % run_state.relic_ids.size()

	_gambits_btn.disabled = not allow_gambits_edit
	_gambits_btn.text = "Gambits" if narrow else "Gambits & Gear"
	_mute_btn.text = "Muted" if is_muted else "SFX On"


func set_gambit_button_enabled(enabled: bool) -> void:
	if _gambits_btn != null:
		_gambits_btn.disabled = not enabled


func _relayout() -> void:
	if _outer_box == null:
		return
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var narrow: bool = vp.x < 760.0
	_outer_box.vertical = narrow
	_action_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_SHRINK_END
	for lbl in [_floor_lbl, _gold_lbl, _party_lbl, _relic_lbl]:
		# Never clip pills on desktop headers; only allow compact wrapping/fill on narrow screens
		lbl.clip_text = vp.x < 520.0
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_SHRINK_BEGIN
	if _last_run_state != null:
		refresh(_last_run_state, not _gambits_btn.disabled, _mute_btn.text == "Muted")


func _open_relics_modal() -> void:
	if _relic_modal == null:
		_relic_modal = ResponsiveModal.new("Collected Party Relics", Vector2(560, 400), true)
		get_parent().add_child(_relic_modal)
		var scroll := TouchScrollContainer.new()
		_relic_modal.get_body_holder().add_child(scroll)
		_relic_list_box = VBoxContainer.new()
		_relic_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_relic_list_box.add_theme_constant_override("separation", 8)
		scroll.add_child(_relic_list_box)

	for ch in _relic_list_box.get_children():
		ch.queue_free()

	if _last_run_state == null or _last_run_state.relic_ids.is_empty():
		_relic_list_box.add_child(UiTheme.make_wrap_label("No Relics collected yet. Defeat Elites, open Chests, or visit Shops!", 14, UiTheme.COL_MUTED))
	else:
		for rid in _last_run_state.relic_ids:
			var r: Dictionary = ItemDB.get_relic(rid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.COL_RELIC, 8, 2))
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label(str(r.get("name", rid)), 15, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(r.get("desc", "")), 13, UiTheme.COL_TEXT))
			card.add_child(vb)
			_relic_list_box.add_child(card)
	_relic_modal.visible = true


func get_bar_height() -> float:
	if _panel != null:
		return _panel.get_rect().size.y + 12.0
	return 52.0
