class_name TopHudBar
extends MarginContainer

## Slim Obsidian Glass Top Run HUD with inline icon metrics & clickable Relic counter.

signal open_gambits_requested
signal toggle_audio_requested
signal bar_height_changed(new_height: float)

var _panel: PanelContainer
var _outer_box: BoxContainer
var _info_flow: HFlowContainer
var _action_row: HBoxContainer
var _floor_lbl: Label
var _gold_lbl: Label
var _hp_lbl: Label
var _relics_btn: Button
var _gambits_btn: Button
var _mute_btn: Button
var _relic_modal: ResponsiveModal
var _relic_list_box: VBoxContainer
var _last_run_state: RunState = null
var _in_relayout: bool = false
var _last_narrow: bool = false
var _has_relayout: bool = false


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
	var hud_sb := UiTheme.make_panel_style(Color(0.055, 0.066, 0.098, 0.90), Color(0.86, 0.70, 0.36, 0.45), 8, 1)
	hud_sb.content_margin_left = 10
	hud_sb.content_margin_right = 10
	hud_sb.content_margin_top = 5
	hud_sb.content_margin_bottom = 5
	_panel.add_theme_stylebox_override("panel", hud_sb)
	_panel.resized.connect(func(): bar_height_changed.emit(get_bar_height()))
	add_child(_panel)

	_outer_box = BoxContainer.new()
	_outer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_outer_box.add_theme_constant_override("separation", 8)
	_panel.add_child(_outer_box)

	_info_flow = HFlowContainer.new()
	_info_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_flow.add_theme_constant_override("h_separation", 8)
	_info_flow.add_theme_constant_override("v_separation", 2)
	_outer_box.add_child(_info_flow)

	var b_floor := RpgWidgets.build_hud_resource_badge("floor", "Floor 0/10", UiTheme.COL_TEXT, "Current Catacomb Floor")
	_floor_lbl = b_floor.get_node("HBox/ValLabel") as Label
	_info_flow.add_child(b_floor)

	var b_gold := RpgWidgets.build_hud_resource_badge("gold", "45G", UiTheme.COL_GOLD, "Gold for Outfitter Shops & Events")
	_gold_lbl = b_gold.get_node("HBox/ValLabel") as Label
	_info_flow.add_child(b_gold)

	var b_hp := RpgWidgets.build_hud_resource_badge("hp", "0/0", Color(0.36, 0.90, 0.52), "Combined Party Health")
	_hp_lbl = b_hp.get_node("HBox/ValLabel") as Label
	_info_flow.add_child(b_hp)

	_relics_btn = Button.new()
	_relics_btn.name = "RelicsInfoButton"
	_relics_btn.text = "0"
	_relics_btn.tooltip_text = "Collected Party Relics (click to inspect)"
	_relics_btn.icon = UiTheme.get_kenney_icon("relic")
	_relics_btn.expand_icon = true
	_relics_btn.custom_minimum_size = Vector2(54, 28)
	UiTheme.style_accent_button(_relics_btn, Color(0.16, 0.14, 0.25), UiTheme.COL_RELIC)
	_relics_btn.pressed.connect(_open_relics_modal)
	_info_flow.add_child(_relics_btn)

	_action_row = HBoxContainer.new()
	_action_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	_action_row.add_theme_constant_override("separation", 6)
	_outer_box.add_child(_action_row)

	_gambits_btn = Button.new()
	_gambits_btn.name = "TopGambitsButton"
	_gambits_btn.text = "Gambit Board"
	_gambits_btn.icon = UiTheme.get_kenney_icon("gambit")
	_gambits_btn.expand_icon = true
	_gambits_btn.custom_minimum_size = Vector2(114, 30)
	UiTheme.style_accent_button(_gambits_btn, UiTheme.COL_TARGET, Color.WHITE)
	_gambits_btn.pressed.connect(func(): open_gambits_requested.emit())
	_action_row.add_child(_gambits_btn)

	_mute_btn = Button.new()
	_mute_btn.name = "AudioToggleButton"
	_mute_btn.text = "SFX"
	_mute_btn.icon = UiTheme.get_kenney_icon("audio_on")
	_mute_btn.expand_icon = true
	_mute_btn.custom_minimum_size = Vector2(64, 30)
	UiTheme.style_accent_button(_mute_btn, Color(0.13, 0.15, 0.22), UiTheme.BORDER_SLATE)
	_mute_btn.pressed.connect(func(): toggle_audio_requested.emit())
	_action_row.add_child(_mute_btn)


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

	var total_hp: int = 0
	var total_max: int = 0
	for u in run_state.party:
		var eff: Dictionary = run_state.get_effective_stats(u)
		total_hp += int(u["hp"])
		total_max += int(eff["max_hp"])

	_floor_lbl.text = "%sF%d/%d" % [act_tag, run_state.floor_index, MapGenerator.TOTAL_FLOORS] if narrow else "%sFloor %d/%d" % [act_tag, run_state.floor_index, MapGenerator.TOTAL_FLOORS]
	_gold_lbl.text = "%dG" % run_state.gold
	_hp_lbl.text = "%d/%d" % [total_hp, total_max]
	_relics_btn.text = "%d" % run_state.relic_ids.size()

	_gambits_btn.disabled = not allow_gambits_edit
	_gambits_btn.text = "Gambits" if narrow else "Gambit Board"
	_mute_btn.text = "Off" if is_muted else "SFX"
	_mute_btn.icon = UiTheme.get_kenney_icon("audio_off" if is_muted else "audio_on")


func set_gambit_button_enabled(enabled: bool) -> void:
	if _gambits_btn != null:
		_gambits_btn.disabled = not enabled


func _relayout() -> void:
	if _outer_box == null or _in_relayout:
		return
	_in_relayout = true
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var narrow: bool = vp.x < 660.0
	if not _has_relayout or narrow != _last_narrow:
		_has_relayout = true
		_last_narrow = narrow
		_outer_box.vertical = narrow
		_action_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_SHRINK_END
	if _last_run_state != null:
		refresh(_last_run_state, not _gambits_btn.disabled, _mute_btn.text == "Off")
	bar_height_changed.emit(get_bar_height())
	_in_relayout = false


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
		_relic_list_box.add_child(UiTheme.make_wrap_label("No Relics collected yet. Defeat Elites, open Chests, or visit Shops.", 14, UiTheme.COL_MUTED))
	else:
		for rid in _last_run_state.relic_ids:
			var r: Dictionary = ItemDB.get_relic(rid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_left_accent_card_style(UiTheme.COL_RELIC, UiTheme.BG_CARD, 8))
			var hb := HBoxContainer.new()
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)
			var ic := TextureRect.new()
			ic.texture = UiTheme.get_kenney_icon("relic")
			ic.custom_minimum_size = Vector2(20, 20)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hb.add_child(ic)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label(str(r.get("name", rid)), 14, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(r.get("desc", "")), 12, UiTheme.COL_TEXT))
			hb.add_child(vb)
			_relic_list_box.add_child(card)
	_relic_modal.visible = true


func get_bar_height() -> float:
	if _panel != null:
		return maxf(_panel.get_rect().size.y, _panel.get_combined_minimum_size().y) + 10.0
	return 48.0
