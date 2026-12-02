class_name GambitEditorModal
extends ResponsiveModal

## Authentic Final Fantasy XII (Ivalice)-Inspired Gambit Board:
## - Illustrated Hero Portrait gallery at top (gold frame active / dimmed steel inactive)
## - Glossy Sapphire (Support) & Rose-Crimson (Offense) FF12 metallic bars
## - Semicircular curved Action capsule (`▶ Action`) with outlined typography
## - Classic pointing-hand cursor, ON/OFF toggle, FF12 lift/place Move Mode & drag-and-drop
## - Single Selected-Row Slay-the-Spire scaling readout & compact priority controls below

signal loadout_changed

var _run_state: RunState = null
var _selected_unit_uid: String = ""
var _active_tab: String = "gambits"  # "gambits" or "gear"
var _editing_row_idx: int = 0
var _editing_slot: String = "action"  # "target", "condition", "action"
var _moving_row_idx: int = -1
var _mobile_picker_open: bool = false

var _top_bar: BoxContainer
var _unit_tabs_flow: HFlowContainer
var _subtab_gambits_btn: Button
var _subtab_gear_btn: Button
var _sheet_holder: MarginContainer

var _gambits_panel: VBoxContainer
var _workspace_box: BoxContainer
var _board_panel: PanelContainer
var _board_head_lbl: Label
var _rows_scroll: TouchScrollContainer
var _rows_vbox: VBoxContainer

var _detail_panel: PanelContainer
var _row_sel_lbl: Label
var _detail_rtl: RichTextLabel
var _detail_info_btn: Button
var _util_up_btn: Button
var _util_dn_btn: Button
var _util_move_btn: Button

var _picker_panel: PanelContainer
var _picker_back_btn: Button
var _picker_header_lbl: Label
var _picker_clear_btn: Button
var _picker_scroll: TouchScrollContainer
var _picker_vbox: VBoxContainer

var _gear_panel: VBoxContainer
var _gear_scroll: TouchScrollContainer
var _gear_vbox: VBoxContainer

var _inspect_modal: ResponsiveModal
var _inspect_rtl: RichTextLabel
var _last_relayout_mode: String = ""
var _in_refresh: bool = false


func _init() -> void:
	super._init("Gambit Board", Vector2(1020, 680), true)
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 6)
	get_body_holder().add_child(root_vb)

	# Top Portrait Strip + Sub-Tabs
	_top_bar = BoxContainer.new()
	_top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(_top_bar)

	_unit_tabs_flow = HFlowContainer.new()
	_unit_tabs_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unit_tabs_flow.add_theme_constant_override("h_separation", 6)
	_unit_tabs_flow.add_theme_constant_override("v_separation", 4)
	_top_bar.add_child(_unit_tabs_flow)

	var sub_hbox := HBoxContainer.new()
	sub_hbox.size_flags_horizontal = Control.SIZE_SHRINK_END
	sub_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sub_hbox.add_theme_constant_override("separation", 6)
	_top_bar.add_child(sub_hbox)

	_subtab_gambits_btn = Button.new()
	_subtab_gambits_btn.name = "TabGambitsButton"
	_subtab_gambits_btn.text = "Gambits"
	_subtab_gambits_btn.icon = UiTheme.get_kenney_icon("gambit")
	_subtab_gambits_btn.expand_icon = true
	_subtab_gambits_btn.custom_minimum_size = Vector2(96, 34)
	_subtab_gambits_btn.pressed.connect(func():
		_active_tab = "gambits"
		_moving_row_idx = -1
		_mobile_picker_open = false
		_refresh_view()
	)
	sub_hbox.add_child(_subtab_gambits_btn)

	_subtab_gear_btn = Button.new()
	_subtab_gear_btn.name = "TabGearButton"
	_subtab_gear_btn.text = "Gear"
	_subtab_gear_btn.icon = UiTheme.get_kenney_icon("gear")
	_subtab_gear_btn.expand_icon = true
	_subtab_gear_btn.custom_minimum_size = Vector2(82, 34)
	_subtab_gear_btn.pressed.connect(func():
		_active_tab = "gear"
		_moving_row_idx = -1
		_mobile_picker_open = false
		_refresh_view()
	)
	sub_hbox.add_child(_subtab_gear_btn)

	# Sculpted Hero Stat Ribbon Holder
	_sheet_holder = MarginContainer.new()
	_sheet_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(_sheet_holder)

	# --- GAMBITS TAB ---
	_gambits_panel = VBoxContainer.new()
	_gambits_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gambits_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gambits_panel.add_theme_constant_override("separation", 6)
	root_vb.add_child(_gambits_panel)

	_workspace_box = BoxContainer.new()
	_workspace_box.vertical = false
	_workspace_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workspace_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workspace_box.add_theme_constant_override("separation", 8)
	_gambits_panel.add_child(_workspace_box)

	# Left / Main Pane: Glossy FF12 Gambit List + Selected Row Inspector
	_board_panel = PanelContainer.new()
	_board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_panel.size_flags_stretch_ratio = 1.42
	_board_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.04, 0.055, 0.095, 0.72), Color(0.55, 0.66, 0.85, 0.38), 8, 1))
	_workspace_box.add_child(_board_panel)

	var board_vb := VBoxContainer.new()
	board_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_vb.add_theme_constant_override("separation", 6)
	_board_panel.add_child(board_vb)

	_board_head_lbl = UiTheme.make_wrap_label("Priority · ON/OFF · Target : Condition  ->  Action", 12, UiTheme.COL_MUTED)
	board_vb.add_child(_board_head_lbl)

	_rows_scroll = TouchScrollContainer.new()
	_rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_vb.add_child(_rows_scroll)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 5)
	_rows_scroll.add_child(_rows_vbox)

	# Single Selected-Row STS Effect Readout + Priority Controls
	_detail_panel = PanelContainer.new()
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_panel.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.BORDER_GOLD, 10, 6))
	board_vb.add_child(_detail_panel)

	var det_vb := VBoxContainer.new()
	det_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_vb.add_theme_constant_override("separation", 5)
	_detail_panel.add_child(det_vb)

	var det_top := HBoxContainer.new()
	det_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_top.add_theme_constant_override("separation", 6)
	det_vb.add_child(det_top)

	_row_sel_lbl = Label.new()
	_row_sel_lbl.text = "Row #01"
	_row_sel_lbl.custom_minimum_size = Vector2(58, 24)
	_row_sel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiTheme.apply_ff12_text_outline(_row_sel_lbl, 12, UiTheme.COL_GOLD)
	det_top.add_child(_row_sel_lbl)

	_detail_rtl = UiTheme.make_rich_desc("", 13)
	_detail_rtl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	det_top.add_child(_detail_rtl)

	_detail_info_btn = Button.new()
	_detail_info_btn.text = "?"
	_detail_info_btn.tooltip_text = "Inspect full scaling formula & keyword rules"
	_detail_info_btn.custom_minimum_size = Vector2(28, 28)
	UiTheme.style_accent_button(_detail_info_btn, UiTheme.COL_TARGET, UiTheme.BORDER_GOLD)
	_detail_info_btn.pressed.connect(_on_detail_inspect_pressed)
	det_top.add_child(_detail_info_btn)

	var util_flow := HFlowContainer.new()
	util_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_flow.add_theme_constant_override("h_separation", 6)
	util_flow.add_theme_constant_override("v_separation", 4)
	det_vb.add_child(util_flow)

	_util_up_btn = Button.new()
	_util_up_btn.name = "MoveRowUpButton"
	_util_up_btn.text = "Move Up"
	_util_up_btn.icon = UiTheme.get_kenney_icon("up")
	_util_up_btn.expand_icon = true
	_util_up_btn.custom_minimum_size = Vector2(86, 28)
	_util_up_btn.pressed.connect(func():
		if _run_state == null:
			return
		if _run_state.reorder_gambit_row(_selected_unit_uid, _editing_row_idx, -1):
			_editing_row_idx = maxi(0, _editing_row_idx - 1)
			_moving_row_idx = -1
			loadout_changed.emit()
			_refresh_view()
	)
	util_flow.add_child(_util_up_btn)

	_util_dn_btn = Button.new()
	_util_dn_btn.name = "MoveRowDownButton"
	_util_dn_btn.text = "Move Down"
	_util_dn_btn.icon = UiTheme.get_kenney_icon("down")
	_util_dn_btn.expand_icon = true
	_util_dn_btn.custom_minimum_size = Vector2(96, 28)
	_util_dn_btn.pressed.connect(func():
		if _run_state == null:
			return
		var unit: Dictionary = _run_state.get_unit_by_uid(_selected_unit_uid)
		var max_r: int = maxi(0, unit.get("gambit_rows", []).size() - 1)
		if _run_state.reorder_gambit_row(_selected_unit_uid, _editing_row_idx, 1):
			_editing_row_idx = mini(max_r, _editing_row_idx + 1)
			_moving_row_idx = -1
			loadout_changed.emit()
			_refresh_view()
	)
	util_flow.add_child(_util_dn_btn)

	_util_move_btn = Button.new()
	_util_move_btn.name = "MoveRowModeButton"
	_util_move_btn.text = "Swap Priority"
	_util_move_btn.tooltip_text = "Pick up selected row and tap any priority slot to place it"
	_util_move_btn.custom_minimum_size = Vector2(106, 28)
	_util_move_btn.pressed.connect(func():
		_moving_row_idx = -1 if _moving_row_idx == _editing_row_idx else _editing_row_idx
		_refresh_view()
	)
	util_flow.add_child(_util_move_btn)

	# Right / Contextual Pane: Chip Library Picker
	_picker_panel = PanelContainer.new()
	_picker_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picker_panel.size_flags_stretch_ratio = 1.0
	_picker_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.04, 0.055, 0.095, 0.72), Color(0.55, 0.66, 0.85, 0.38), 8, 1))
	_workspace_box.add_child(_picker_panel)

	var p_vb := VBoxContainer.new()
	p_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_theme_constant_override("separation", 6)
	_picker_panel.add_child(p_vb)

	var p_head := HBoxContainer.new()
	p_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_head.add_theme_constant_override("separation", 6)
	p_vb.add_child(p_head)

	_picker_back_btn = Button.new()
	_picker_back_btn.name = "PickerBackButton"
	_picker_back_btn.text = "< Board"
	_picker_back_btn.custom_minimum_size = Vector2(76, 28)
	_picker_back_btn.visible = false
	UiTheme.style_accent_button(_picker_back_btn, Color(0.18, 0.22, 0.30), UiTheme.BORDER_SLATE)
	_picker_back_btn.pressed.connect(func():
		_mobile_picker_open = false
		_refresh_view()
	)
	p_head.add_child(_picker_back_btn)

	_picker_header_lbl = UiTheme.make_wrap_label("Assign Action — Row #01", 13, UiTheme.COL_GOLD)
	UiTheme.apply_ff12_text_outline(_picker_header_lbl, 13, UiTheme.COL_GOLD)
	p_head.add_child(_picker_header_lbl)

	_picker_clear_btn = Button.new()
	_picker_clear_btn.name = "ClearSlotButton"
	_picker_clear_btn.text = "Unassign"
	_picker_clear_btn.custom_minimum_size = Vector2(78, 28)
	_picker_clear_btn.pressed.connect(func():
		if _run_state != null:
			_run_state.assign_chip_to_slot(_selected_unit_uid, _editing_row_idx, _editing_slot, 0)
			_mobile_picker_open = false
			loadout_changed.emit()
			_refresh_view()
	)
	p_head.add_child(_picker_clear_btn)

	p_vb.add_child(UiTheme.make_hairline())

	_picker_scroll = TouchScrollContainer.new()
	p_vb.add_child(_picker_scroll)

	_picker_vbox = VBoxContainer.new()
	_picker_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_vbox.add_theme_constant_override("separation", 6)
	_picker_scroll.add_child(_picker_vbox)

	# --- GEAR & RELICS TAB ---
	_gear_panel = VBoxContainer.new()
	_gear_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gear_panel.visible = false
	root_vb.add_child(_gear_panel)

	_gear_scroll = TouchScrollContainer.new()
	_gear_panel.add_child(_gear_scroll)

	_gear_vbox = VBoxContainer.new()
	_gear_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gear_vbox.add_theme_constant_override("separation", 8)
	_gear_scroll.add_child(_gear_vbox)


func _is_single_pane_mode() -> bool:
	return UiTheme.get_safe_vp_size(self).x < 840.0


func open_for_run(run_state: RunState, focus_unit_uid: String = "", start_tab: String = "gambits") -> void:
	_run_state = run_state
	_active_tab = start_tab
	if focus_unit_uid != "" and not run_state.get_unit_by_uid(focus_unit_uid).is_empty():
		_selected_unit_uid = focus_unit_uid
	elif not run_state.party.is_empty() and run_state.get_unit_by_uid(_selected_unit_uid).is_empty():
		_selected_unit_uid = str(run_state.party[0]["uid"])
	_editing_row_idx = 0
	_editing_slot = "action"
	_moving_row_idx = -1
	_mobile_picker_open = false
	visible = true
	_refresh_view()


func set_active_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_moving_row_idx = -1
	_mobile_picker_open = false
	_refresh_view()


func open_mobile_picker_for_slot(row_idx: int, slot_name: String) -> void:
	_active_tab = "gambits"
	_editing_row_idx = maxi(0, row_idx)
	_editing_slot = slot_name
	_mobile_picker_open = true
	_refresh_view()


func on_responsive_relayout(vp_size: Vector2, _modal_size: Vector2) -> void:
	if _top_bar != null:
		_top_bar.vertical = vp_size.x < 600.0
	var mode: String = "%s_%s_%s_%s" % [str(vp_size.x < 840.0), str(vp_size.x < 600.0), str(vp_size.x < 540.0), str(vp_size.x < 440.0)]
	if visible and _run_state != null and mode != _last_relayout_mode:
		_last_relayout_mode = mode
		_refresh_view()


func _refresh_view() -> void:
	if _run_state == null or _run_state.party.is_empty() or _in_refresh:
		return
	_in_refresh = true
	var unit: Dictionary = _run_state.get_unit_by_uid(_selected_unit_uid)
	if unit.is_empty():
		unit = _run_state.party[0]
		_selected_unit_uid = str(unit["uid"])

	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var compact_portraits: bool = vp.x < 680.0

	for ch in _unit_tabs_flow.get_children():
		ch.queue_free()
	for u in _run_state.party:
		var uid: String = str(u["uid"])
		var is_cur_u: bool = (uid == _selected_unit_uid)
		var portrait_btn := RpgWidgets.build_hero_portrait_card(
			u, is_cur_u, compact_portraits,
			func():
				_selected_unit_uid = uid
				_editing_row_idx = 0
				_moving_row_idx = -1
				_mobile_picker_open = false
				_refresh_view()
		)
		portrait_btn.name = "HeroTab_" + uid
		_unit_tabs_flow.add_child(portrait_btn)

	UiTheme.style_accent_button(_subtab_gambits_btn, UiTheme.COL_TARGET if _active_tab == "gambits" else Color(0.15, 0.19, 0.28), UiTheme.BORDER_GOLD if _active_tab == "gambits" else UiTheme.BORDER_SLATE)
	UiTheme.style_accent_button(_subtab_gear_btn, UiTheme.COL_RELIC if _active_tab == "gear" else Color(0.15, 0.19, 0.28), UiTheme.BORDER_GOLD if _active_tab == "gear" else UiTheme.BORDER_SLATE)

	var eff: Dictionary = _run_state.get_effective_stats(unit)
	for ch in _sheet_holder.get_children():
		ch.queue_free()
	_sheet_holder.add_child(RpgWidgets.build_character_sheet_header(unit, eff, unit.get("gear_ids", []), true))

	_gambits_panel.visible = (_active_tab == "gambits")
	_gear_panel.visible = (_active_tab == "gear")
	if _active_tab == "gambits":
		var single_pane: bool = _is_single_pane_mode()
		_board_panel.visible = (not single_pane) or (not _mobile_picker_open)
		_picker_panel.visible = (not single_pane) or _mobile_picker_open
		_picker_back_btn.visible = single_pane
		_rebuild_gambit_rows(unit, eff)
		_rebuild_chip_picker(unit, eff)
	else:
		_rebuild_gear_tab(unit)
	_in_refresh = false


func _on_priority_handle_clicked(row_idx: int) -> void:
	if _run_state == null:
		return
	if _moving_row_idx < 0:
		_moving_row_idx = row_idx
		_editing_row_idx = row_idx
		_refresh_view()
	elif _moving_row_idx == row_idx:
		_moving_row_idx = -1
		_refresh_view()
	else:
		if _run_state.move_gambit_row(_selected_unit_uid, _moving_row_idx, row_idx):
			_editing_row_idx = row_idx
			_moving_row_idx = -1
			loadout_changed.emit()
			_refresh_view()


func _on_row_dropped(from_idx: int, to_idx: int) -> void:
	if _run_state == null:
		return
	if _run_state.move_gambit_row(_selected_unit_uid, from_idx, to_idx):
		_editing_row_idx = to_idx
		_moving_row_idx = -1
		loadout_changed.emit()
		_refresh_view()


func _on_detail_inspect_pressed() -> void:
	if _run_state == null:
		return
	var unit: Dictionary = _run_state.get_unit_by_uid(_selected_unit_uid)
	var rows: Array = unit.get("gambit_rows", [])
	if _editing_row_idx < 0 or _editing_row_idx >= rows.size():
		return
	var row: Dictionary = rows[_editing_row_idx]
	var t_chip: Dictionary = _run_state.get_chip_instance(int(row.get("target", 0)))
	var c_chip: Dictionary = _run_state.get_chip_instance(int(row.get("condition", 0)))
	var a_chip: Dictionary = _run_state.get_chip_instance(int(row.get("action", 0)))
	var a_id: String = str(a_chip.get("gambit_id", ""))
	if a_id == "":
		return
	var upg_slots: int = 0
	for ch_d in [t_chip, c_chip, a_chip]:
		if not ch_d.is_empty() and bool(ch_d.get("upgraded", false)):
			upg_slots += 1
	var eff: Dictionary = _run_state.get_effective_stats(unit)
	_show_inspect_popup(a_id, upg_slots > 0, eff, _compute_row_mult(str(t_chip.get("gambit_id", "")), str(c_chip.get("gambit_id", "")), upg_slots, _editing_row_idx))


func _rebuild_gambit_rows(unit: Dictionary, eff: Dictionary) -> void:
	for ch in _rows_vbox.get_children():
		ch.queue_free()

	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var compact_bar: bool = vp.x < 540.0
	var rows: Array = unit.get("gambit_rows", [])
	_editing_row_idx = clampi(_editing_row_idx, 0, maxi(0, rows.size() - 1))

	if _moving_row_idx >= 0 and _moving_row_idx < rows.size():
		_board_head_lbl.text = "SWAP PRIORITY: Moving Row #%02d — tap another row's hand icon to place" % (_moving_row_idx + 1)
		_board_head_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	else:
		_board_head_lbl.text = "ON/OFF · Target : Condition  |>  Action   (Drag or tap row index to reorder)"
		_board_head_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)

	var sel_row_info := {}

	for r_idx in range(rows.size()):
		var row: Dictionary = rows[r_idx]
		var row_enabled: bool = bool(row.get("enabled", true))
		var is_sel_row: bool = (r_idx == _editing_row_idx)
		var is_moving: bool = (r_idx == _moving_row_idx)

		var t_chip: Dictionary = _run_state.get_chip_instance(int(row.get("target", 0)))
		var c_chip: Dictionary = _run_state.get_chip_instance(int(row.get("condition", 0)))
		var a_chip: Dictionary = _run_state.get_chip_instance(int(row.get("action", 0)))
		var t_id: String = str(t_chip.get("gambit_id", ""))
		var c_id: String = str(c_chip.get("gambit_id", ""))
		var a_id: String = str(a_chip.get("gambit_id", ""))
		var t_upg: bool = bool(t_chip.get("upgraded", false))
		var c_upg: bool = bool(c_chip.get("upgraded", false))
		var a_upg: bool = bool(a_chip.get("upgraded", false))

		var upg_slots: int = 0
		for ch_d in [t_chip, c_chip, a_chip]:
			if not ch_d.is_empty() and bool(ch_d.get("upgraded", false)):
				upg_slots += 1

		if is_sel_row:
			sel_row_info = {
				"t_id": t_id, "c_id": c_id, "a_id": a_id,
				"upg": upg_slots, "enabled": row_enabled,
			}

		var bar_tone: String = "off"
		if is_moving:
			bar_tone = "move"
		elif not row_enabled or (t_id == "" and c_id == "" and a_id == ""):
			bar_tone = "off"
		elif GambitDB.is_support_row(t_id, a_id):
			bar_tone = "blue"
		else:
			bar_tone = "red"

		var card := _GambitRowPanel.new()
		card.row_idx = r_idx
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.row_dropped.connect(_on_row_dropped)
		card.add_theme_stylebox_override("panel", UiTheme.make_gambit_bar_style(bar_tone))
		_rows_vbox.add_child(card)

		var outer_bar := BoxContainer.new()
		outer_bar.vertical = compact_bar
		outer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer_bar.add_theme_constant_override("separation", 4)
		card.add_child(outer_bar)

		# Left Side of FF12 Bar: Pointing Hand / Priority Handle + ON/OFF + Target : Condition
		var cond_hb := HBoxContainer.new()
		cond_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cond_hb.add_theme_constant_override("separation", 3)
		outer_bar.add_child(cond_hb)

		var pri_btn := _PriorityHandle.new()
		pri_btn.row_idx = r_idx
		pri_btn.flat = true
		pri_btn.icon = UiTheme.get_kenney_icon("ff_hand" if (is_sel_row or is_moving) else "rows")
		pri_btn.expand_icon = true
		pri_btn.text = "%02d" % (r_idx + 1)
		pri_btn.tooltip_text = "Drag or click to reorder Row #%d" % (r_idx + 1)
		pri_btn.custom_minimum_size = Vector2(46, 28)
		UiTheme.style_token_button(pri_btn, is_moving)
		UiTheme.apply_ff12_text_outline(pri_btn, 12, UiTheme.COL_GOLD if (is_sel_row or is_moving) else Color(0.86, 0.90, 0.98))
		var cap_r1: int = r_idx
		pri_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_on_priority_handle_clicked(cap_r1)
		)
		cond_hb.add_child(pri_btn)

		var on_btn := Button.new()
		on_btn.name = "ToggleRow_%d" % r_idx
		on_btn.text = "ON" if row_enabled else "OFF"
		on_btn.tooltip_text = "Toggle Gambit row ON or OFF in combat"
		on_btn.custom_minimum_size = Vector2(34, 28)
		UiTheme.style_token_button(on_btn, false)
		UiTheme.apply_ff12_text_outline(on_btn, 12, Color(1.0, 0.90, 0.54) if row_enabled else Color(0.58, 0.63, 0.72))
		on_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_run_state.toggle_gambit_row_enabled(_selected_unit_uid, cap_r1)
				loadout_changed.emit()
				_refresh_view()
		)
		cond_hb.add_child(on_btn)

		var clause_flow := HFlowContainer.new()
		clause_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clause_flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clause_flow.add_theme_constant_override("h_separation", 2)
		clause_flow.add_theme_constant_override("v_separation", 2)
		cond_hb.add_child(clause_flow)

		var t_btn := _build_clause_btn(r_idx, "target", t_id, t_upg, eff, is_sel_row, row_enabled)
		clause_flow.add_child(t_btn)

		var colon_lbl := Label.new()
		colon_lbl.text = ":"
		colon_lbl.custom_minimum_size = Vector2(10, 24)
		colon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		colon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UiTheme.apply_ff12_text_outline(colon_lbl, 14, Color.WHITE if row_enabled else UiTheme.COL_MUTED)
		clause_flow.add_child(colon_lbl)

		var c_btn := _build_clause_btn(r_idx, "condition", c_id, c_upg, eff, is_sel_row, row_enabled)
		clause_flow.add_child(c_btn)

		# Right Curved FF12 Action Capsule (`▶ Action`)
		var a_btn := _build_action_capsule_btn(r_idx, a_id, a_upg, eff, is_sel_row, bar_tone, row_enabled, compact_bar)
		outer_bar.add_child(a_btn)

	# Update Selected-Row Slay-the-Spire Effect & Priority Strip
	_row_sel_lbl.text = "Row #%02d" % (_editing_row_idx + 1)
	if not sel_row_info.is_empty():
		var eff_bb: String = GambitFormatter.format_row_effect_bbcode(
			str(sel_row_info["t_id"]),
			str(sel_row_info["c_id"]),
			str(sel_row_info["a_id"]),
			int(sel_row_info["upg"]),
			eff,
			_run_state.relic_ids,
			_editing_row_idx,
			bool(sel_row_info["enabled"])
		)
		_detail_rtl.text = eff_bb
		_detail_info_btn.visible = (str(sel_row_info["a_id"]) != "")
	else:
		_detail_rtl.text = ""
		_detail_info_btn.visible = false

	_util_up_btn.disabled = (_editing_row_idx <= 0)
	_util_dn_btn.disabled = (_editing_row_idx >= rows.size() - 1)
	_util_move_btn.text = "Cancel Swap" if (_moving_row_idx == _editing_row_idx and _moving_row_idx >= 0) else "Swap Priority"
	UiTheme.style_accent_button(_util_move_btn, UiTheme.COL_COND if _moving_row_idx >= 0 else Color(0.18, 0.22, 0.30), UiTheme.BORDER_GOLD if _moving_row_idx >= 0 else UiTheme.BORDER_SLATE)


func _build_clause_btn(r_idx: int, s_name: String, g_id: String, is_upg: bool, eff: Dictionary, is_sel_row: bool, row_enabled: bool) -> Button:
	var g_def: Dictionary = GambitDB.get_chip(g_id)
	var btn := Button.new()
	btn.name = "Slot_%d_%s" % [r_idx, s_name]
	btn.custom_minimum_size = Vector2(52, 26)
	var is_slot_sel: bool = is_sel_row and (_editing_slot == s_name)
	UiTheme.style_token_button(btn, is_slot_sel)

	if g_def.is_empty():
		btn.text = "+ %s" % s_name.capitalize()
		btn.tooltip_text = "Empty %s slot. Tap to assign." % s_name.capitalize()
		UiTheme.apply_ff12_text_outline(btn, 13, Color(0.75, 0.80, 0.90))
	else:
		btn.text = GambitDB.get_ff_label(g_id, is_upg)
		btn.tooltip_text = GambitFormatter.format_chip_tooltip(g_id, is_upg, eff)
		var txt_col: Color = Color.WHITE if row_enabled else Color(0.65, 0.70, 0.80)
		UiTheme.apply_ff12_text_outline(btn, 13, txt_col)

	var cap_r: int = r_idx
	var cap_s: String = s_name
	btn.pressed.connect(func():
		if not _rows_scroll.was_recent_drag():
			_moving_row_idx = -1
			_editing_row_idx = cap_r
			_editing_slot = cap_s
			if _is_single_pane_mode():
				_mobile_picker_open = true
			_refresh_view()
	)
	return btn


func _build_action_capsule_btn(r_idx: int, a_id: String, is_upg: bool, eff: Dictionary, is_sel_row: bool, bar_tone: String, row_enabled: bool, compact_bar: bool) -> Button:
	var g_def: Dictionary = GambitDB.get_chip(a_id)
	var btn := Button.new()
	btn.name = "Slot_%d_action" % r_idx
	btn.icon = UiTheme.get_kenney_icon("ff_arrow")
	btn.expand_icon = true
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(120, 30) if compact_bar else Vector2(148, 32)
	if compact_bar:
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var is_slot_sel: bool = is_sel_row and (_editing_slot == "action")
	var cap_tone: String = bar_tone
	if g_def.is_empty() or not row_enabled:
		cap_tone = "off"
	elif is_sel_row and _moving_row_idx == r_idx:
		cap_tone = "move"

	btn.add_theme_stylebox_override("normal", UiTheme.make_gambit_capsule_style(cap_tone, is_slot_sel, false))
	btn.add_theme_stylebox_override("hover", UiTheme.make_gambit_capsule_style(cap_tone, is_slot_sel, true))
	btn.add_theme_stylebox_override("pressed", UiTheme.make_gambit_capsule_style(cap_tone, true, false))

	if g_def.is_empty():
		btn.text = "+ Action"
		btn.tooltip_text = "Empty Action slot. Tap to assign."
		UiTheme.apply_ff12_text_outline(btn, 13, Color(0.75, 0.80, 0.90))
	else:
		btn.text = GambitDB.get_ff_label(a_id, is_upg)
		btn.tooltip_text = GambitFormatter.format_chip_tooltip(a_id, is_upg, eff)
		UiTheme.apply_ff12_text_outline(btn, 13, Color.WHITE if row_enabled else Color(0.68, 0.72, 0.80))

	var cap_r: int = r_idx
	btn.pressed.connect(func():
		if not _rows_scroll.was_recent_drag():
			_moving_row_idx = -1
			_editing_row_idx = cap_r
			_editing_slot = "action"
			if _is_single_pane_mode():
				_mobile_picker_open = true
			_refresh_view()
	)
	return btn


func _compute_row_mult(t_id: String, c_id: String, upg_slots: int, row_idx: int) -> float:
	var m: float = float(GambitDB.get_chip(t_id).get("power_mult", 1.0)) * float(GambitDB.get_chip(c_id).get("power_mult", 1.0))
	if upg_slots > 0:
		m *= pow(BalanceConfig.UPGRADE_POWER_MULT, float(upg_slots))
	if row_idx == 0 and _run_state.has_relic("relic_tactician_compass"):
		m *= (1.0 + float(ItemDB.get_relic("relic_tactician_compass").get("first_row_mult", 0.22)))
	if c_id != "c_always" and _run_state.has_relic("relic_synergy_prism"):
		m *= (1.0 + float(ItemDB.get_relic("relic_synergy_prism").get("non_always_mult", 0.20)))
	return m


func _rebuild_chip_picker(unit: Dictionary, eff: Dictionary) -> void:
	for ch in _picker_vbox.get_children():
		ch.queue_free()

	var slot_title: String = _editing_slot.capitalize()
	var narrow: bool = UiTheme.get_safe_vp_size(self).x < 500.0
	_picker_header_lbl.text = "%s · Row #%02d" % [slot_title, _editing_row_idx + 1] if narrow else "Set %s for %s (#%02d)" % [slot_title, str(unit["name"]), _editing_row_idx + 1]

	var rows: Array = unit.get("gambit_rows", [])
	var cur_inst_id: int = 0
	if _editing_row_idx >= 0 and _editing_row_idx < rows.size():
		cur_inst_id = int(rows[_editing_row_idx].get(_editing_slot, 0))
	_picker_clear_btn.disabled = (cur_inst_id == 0)

	var matching: Array[Dictionary] = []
	for chip in _run_state.gambit_bag:
		if str(chip.get("category", "")) == _editing_slot:
			matching.append(chip)

	if matching.is_empty():
		_picker_vbox.add_child(UiTheme.make_wrap_label("No %s Gambits in your bag yet." % slot_title, 13, UiTheme.COL_MUTED))
		return

	for chip in matching:
		var inst_id: int = int(chip["inst_id"])
		var g_id: String = str(chip["gambit_id"])
		var upg: bool = bool(chip.get("upgraded", false))
		var owner: Dictionary = _run_state.find_chip_owner(inst_id)
		var is_here: bool = (inst_id == cur_inst_id)
		var owner_tag: String = "Equipped Here" if is_here else ("On %s #%d" % [str(owner["unit_name"]), int(owner["row"]) + 1] if not owner.is_empty() else "In Bag")

		var g_def: Dictionary = GambitDB.get_chip(g_id)
		var col: Color = UiTheme.category_color(_editing_slot, str(g_def.get("kind", "")))
		var pick_btn := Button.new()
		pick_btn.name = "PickChip_%d" % inst_id
		pick_btn.text = "Active" if is_here else ("Equip" if owner.is_empty() else "Swap")
		pick_btn.disabled = is_here
		pick_btn.custom_minimum_size = Vector2(76, 30)
		UiTheme.style_accent_button(pick_btn, col)
		var cap_inst: int = inst_id
		pick_btn.pressed.connect(func():
			if not _picker_scroll.was_recent_drag():
				_run_state.assign_chip_to_slot(_selected_unit_uid, _editing_row_idx, _editing_slot, cap_inst)
				_mobile_picker_open = false
				loadout_changed.emit()
				_refresh_view()
		)

		var cap_gid: String = g_id
		var cap_upg: bool = upg
		var card := RpgWidgets.build_gambit_card(
			g_id, upg, eff, pick_btn, owner_tag,
			func(): _show_inspect_popup(cap_gid, cap_upg, eff, 1.0),
			narrow
		)
		_picker_vbox.add_child(card)


func _show_inspect_popup(gambit_id: String, upgraded: bool, eff: Dictionary, row_mult: float) -> void:
	if _inspect_modal == null:
		_inspect_modal = RpgWidgets.create_inspect_modal(self)
		var sc := TouchScrollContainer.new()
		_inspect_modal.get_body_holder().add_child(sc)
		_inspect_rtl = UiTheme.make_rich_desc("", 14)
		sc.add_child(_inspect_rtl)
	_inspect_modal.set_modal_title(GambitDB.get_ff_label(gambit_id, upgraded) + " — Rules")
	var bb: String = GambitFormatter.format_chip_bbcode(gambit_id, upgraded, eff, row_mult)
	var tip: String = GambitFormatter.format_chip_tooltip(gambit_id, upgraded, eff, row_mult)
	_inspect_rtl.text = "%s\n\n[color=%s]%s[/color]" % [bb, GambitFormatter.HEX_MUTED, tip]
	_inspect_modal.visible = true


func _rebuild_gear_tab(unit: Dictionary) -> void:
	for ch in _gear_vbox.get_children():
		ch.queue_free()

	_gear_vbox.add_child(UiTheme.make_wrap_label("Equipped Unit Gear (2 Sockets per Hero)", 13, UiTheme.COL_GOLD))
	var equipped: Array = unit.get("gear_ids", [])
	for slot_idx in range(BalanceConfig.MAX_GEAR_SLOTS):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.BORDER_GOLD if slot_idx < equipped.size() else UiTheme.BORDER_SLATE, 10, 7))
		_gear_vbox.add_child(card)

		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var ic := TextureRect.new()
		ic.texture = UiTheme.get_kenney_icon("gear")
		ic.custom_minimum_size = Vector2(20, 20)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

		if slot_idx < equipped.size():
			var gid: String = str(equipped[slot_idx])
			var g: Dictionary = ItemDB.get_gear(gid)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label("Socket %d: %s" % [slot_idx + 1, str(g.get("name", gid))], 13, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(g.get("desc", "")), 12, UiTheme.COL_TEXT))
			hb.add_child(vb)

			var rem_btn := Button.new()
			rem_btn.text = "Unequip"
			rem_btn.custom_minimum_size = Vector2(82, 30)
			var cap_slot: int = slot_idx
			rem_btn.pressed.connect(func():
				if not _gear_scroll.was_recent_drag():
					_run_state.equip_gear(_selected_unit_uid, cap_slot, "")
					loadout_changed.emit()
					_refresh_view()
			)
			hb.add_child(rem_btn)
		else:
			hb.add_child(UiTheme.make_wrap_label("Socket %d: Empty — Equip Gear below" % (slot_idx + 1), 12, UiTheme.COL_MUTED))

	_gear_vbox.add_child(UiTheme.make_wrap_label("Gear Satchel (%d items)" % _run_state.gear_bag.size(), 13, UiTheme.COL_GOLD))
	if _run_state.gear_bag.is_empty():
		_gear_vbox.add_child(UiTheme.make_wrap_label("No spare Gear in satchel. Win battles, open Chests, or visit Shops.", 12, UiTheme.COL_MUTED))
	else:
		for gid in _run_state.gear_bag:
			var g: Dictionary = ItemDB.get_gear(gid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.BORDER_SLATE, 10, 7))
			_gear_vbox.add_child(card)

			var hb := HBoxContainer.new()
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label(str(g.get("name", gid)), 13, UiTheme.COL_TEXT))
			vb.add_child(UiTheme.make_wrap_label(str(g.get("desc", "")), 12, UiTheme.COL_MUTED))
			hb.add_child(vb)

			var eq_btn := Button.new()
			eq_btn.text = "Equip"
			eq_btn.custom_minimum_size = Vector2(72, 30)
			UiTheme.style_accent_button(eq_btn, UiTheme.COL_SUPPORT)
			var cap_gid: String = str(gid)
			eq_btn.pressed.connect(func():
				if not _gear_scroll.was_recent_drag():
					var target_slot: int = 0 if equipped.size() == 0 else (1 if equipped.size() == 1 else 0)
					_run_state.equip_gear(_selected_unit_uid, target_slot, cap_gid)
					loadout_changed.emit()
					_refresh_view()
			)
			hb.add_child(eq_btn)

	_gear_vbox.add_child(UiTheme.make_wrap_label("Party Relics (%d active)" % _run_state.relic_ids.size(), 13, UiTheme.COL_RELIC.lightened(0.35)))
	if _run_state.relic_ids.is_empty():
		_gear_vbox.add_child(UiTheme.make_wrap_label("No Party Relics yet.", 12, UiTheme.COL_MUTED))
	else:
		for rid in _run_state.relic_ids:
			var r: Dictionary = ItemDB.get_relic(rid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.COL_RELIC, 10, 7))
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label(str(r.get("name", rid)), 13, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(r.get("desc", "")), 12, UiTheme.COL_TEXT))
			card.add_child(vb)
			_gear_vbox.add_child(card)


class _PriorityHandle extends Button:
	var row_idx: int = 0

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var prev := PanelContainer.new()
		prev.add_theme_stylebox_override("panel", UiTheme.make_gambit_bar_style("move"))
		var lbl := Label.new()
		lbl.text = "Move Row #%02d" % (row_idx + 1)
		UiTheme.apply_ff12_text_outline(lbl, 13, UiTheme.COL_GOLD)
		prev.add_child(lbl)
		set_drag_preview(prev)
		return {"type": "gambit_row", "from_idx": row_idx}


class _GambitRowPanel extends PanelContainer:
	signal row_dropped(from_idx: int, to_idx: int)
	var row_idx: int = 0

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and str(data.get("type", "")) == "gambit_row"

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary:
			var from_idx: int = int(data.get("from_idx", -1))
			if from_idx >= 0 and from_idx != row_idx:
				row_dropped.emit(from_idx, row_idx)
