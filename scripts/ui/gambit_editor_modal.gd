class_name GambitEditorModal
extends ResponsiveModal

## FF12-Meets-Pythonic Gambit Board & Loadout:
## - Priority gutter (≡ 01) supporting both FF12 click-to-lift/place Move Mode & drag-and-drop
## - Per-row ON/OFF toggle switches skipping disabled rules cleanly in battle
## - Pythonic `if / elif` syntax (`if target and condition: action() # scaled effect`)
## - Contextual split-pane Chip Picker on desktop; focused full-pane Picker on mobile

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

var _row_sel_lbl: Label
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
	super._init("Gambit Board", Vector2(980, 660), true)
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 6)
	get_body_holder().add_child(root_vb)

	# Hero selector + Sub-tab strip (editorial underline tabs)
	_top_bar = BoxContainer.new()
	_top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_bar.add_theme_constant_override("separation", 8)
	root_vb.add_child(_top_bar)

	_unit_tabs_flow = HFlowContainer.new()
	_unit_tabs_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unit_tabs_flow.add_theme_constant_override("h_separation", 4)
	_unit_tabs_flow.add_theme_constant_override("v_separation", 4)
	_top_bar.add_child(_unit_tabs_flow)

	var sub_hbox := HBoxContainer.new()
	sub_hbox.size_flags_horizontal = Control.SIZE_SHRINK_END
	sub_hbox.add_theme_constant_override("separation", 4)
	_top_bar.add_child(sub_hbox)

	_subtab_gambits_btn = Button.new()
	_subtab_gambits_btn.name = "TabGambitsButton"
	_subtab_gambits_btn.text = "Gambits"
	_subtab_gambits_btn.icon = UiTheme.get_kenney_icon("gambit")
	_subtab_gambits_btn.expand_icon = true
	_subtab_gambits_btn.custom_minimum_size = Vector2(92, 32)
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
	_subtab_gear_btn.custom_minimum_size = Vector2(78, 32)
	_subtab_gear_btn.pressed.connect(func():
		_active_tab = "gear"
		_moving_row_idx = -1
		_mobile_picker_open = false
		_refresh_view()
	)
	sub_hbox.add_child(_subtab_gear_btn)

	# Calm Hero Ribbon Header Holder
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

	# Left / Main Pane: FF12 Pythonic Gambit Board
	_board_panel = PanelContainer.new()
	_board_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_panel.size_flags_stretch_ratio = 1.38
	_board_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_DARK, UiTheme.BORDER_SLATE, 8, 1))
	_workspace_box.add_child(_board_panel)

	var board_vb := VBoxContainer.new()
	board_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_vb.add_theme_constant_override("separation", 5)
	_board_panel.add_child(board_vb)

	_board_head_lbl = UiTheme.make_wrap_label("PRI  ·  ON  ·  PYTHONIC RULE (TOP TO BOTTOM)", 11, UiTheme.COL_MUTED)
	board_vb.add_child(_board_head_lbl)
	board_vb.add_child(UiTheme.make_hairline())

	_rows_scroll = TouchScrollContainer.new()
	_rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_vb.add_child(_rows_scroll)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 2)
	_rows_scroll.add_child(_rows_vbox)

	board_vb.add_child(UiTheme.make_hairline())

	# Single Bottom Priority Utility Strip (eliminates repeated per-row arrow buttons)
	var util_flow := HFlowContainer.new()
	util_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	util_flow.add_theme_constant_override("h_separation", 6)
	util_flow.add_theme_constant_override("v_separation", 4)
	board_vb.add_child(util_flow)

	_row_sel_lbl = Label.new()
	_row_sel_lbl.text = "Row #01"
	_row_sel_lbl.custom_minimum_size = Vector2(58, 28)
	_row_sel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_row_sel_lbl.add_theme_font_size_override("font_size", 12)
	_row_sel_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	util_flow.add_child(_row_sel_lbl)

	_util_up_btn = Button.new()
	_util_up_btn.name = "MoveRowUpButton"
	_util_up_btn.text = "Up"
	_util_up_btn.icon = UiTheme.get_kenney_icon("up")
	_util_up_btn.expand_icon = true
	_util_up_btn.custom_minimum_size = Vector2(64, 28)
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
	_util_dn_btn.text = "Down"
	_util_dn_btn.icon = UiTheme.get_kenney_icon("down")
	_util_dn_btn.expand_icon = true
	_util_dn_btn.custom_minimum_size = Vector2(74, 28)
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
	_util_move_btn.text = "Reorder"
	_util_move_btn.tooltip_text = "Lift selected row and click any # priority handle to place it"
	_util_move_btn.custom_minimum_size = Vector2(78, 28)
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
	_picker_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_DARK, UiTheme.BORDER_SLATE, 8, 1))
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
	_picker_back_btn.custom_minimum_size = Vector2(72, 28)
	_picker_back_btn.visible = false
	UiTheme.style_accent_button(_picker_back_btn, Color(0.18, 0.22, 0.30), UiTheme.BORDER_SLATE)
	_picker_back_btn.pressed.connect(func():
		_mobile_picker_open = false
		_refresh_view()
	)
	p_head.add_child(_picker_back_btn)

	_picker_header_lbl = UiTheme.make_wrap_label("Assign [Action] to Row #01", 12, UiTheme.COL_GOLD)
	p_head.add_child(_picker_header_lbl)

	_picker_clear_btn = Button.new()
	_picker_clear_btn.name = "ClearSlotButton"
	_picker_clear_btn.text = "Clear"
	_picker_clear_btn.custom_minimum_size = Vector2(64, 28)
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
	return UiTheme.get_safe_vp_size(self).x < 820.0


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
		_top_bar.vertical = vp_size.x < 560.0
	var mode: String = "%s_%s_%s_%s" % [str(vp_size.x < 820.0), str(vp_size.x < 640.0), str(vp_size.x < 500.0), str(vp_size.x < 440.0)]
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

	for ch in _unit_tabs_flow.get_children():
		ch.queue_free()
	for u in _run_state.party:
		var uid: String = str(u["uid"])
		var btn := Button.new()
		btn.name = "HeroTab_" + uid
		btn.text = str(u["name"])
		btn.custom_minimum_size = Vector2(78, 30)
		var is_cur_u: bool = (uid == _selected_unit_uid)
		UiTheme.style_tab_button(btn, is_cur_u, u.get("accent_color", UiTheme.BORDER_GOLD))
		btn.pressed.connect(func():
			_selected_unit_uid = uid
			_editing_row_idx = 0
			_moving_row_idx = -1
			_mobile_picker_open = false
			_refresh_view()
		)
		_unit_tabs_flow.add_child(btn)

	UiTheme.style_tab_button(_subtab_gambits_btn, _active_tab == "gambits", UiTheme.COL_TARGET)
	UiTheme.style_tab_button(_subtab_gear_btn, _active_tab == "gear", UiTheme.COL_RELIC)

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


func _rebuild_gambit_rows(unit: Dictionary, eff: Dictionary) -> void:
	for ch in _rows_vbox.get_children():
		ch.queue_free()

	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var compact: bool = vp.x < 520.0
	var rows: Array = unit.get("gambit_rows", [])
	_editing_row_idx = clampi(_editing_row_idx, 0, maxi(0, rows.size() - 1))

	if _moving_row_idx >= 0 and _moving_row_idx < rows.size():
		_board_head_lbl.text = "MOVE ROW #%02d — Tap any row # to place here (or tap #%02d to cancel)" % [_moving_row_idx + 1, _moving_row_idx + 1]
		_board_head_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
	else:
		_board_head_lbl.text = "PRI  ·  ON  ·  PYTHONIC RULE (TOP TO BOTTOM · DRAG OR TAP # TO ORDER)"
		_board_head_lbl.add_theme_color_override("font_color", UiTheme.COL_MUTED)

	_row_sel_lbl.text = "Row #%02d" % (_editing_row_idx + 1)
	_util_up_btn.disabled = (_editing_row_idx <= 0)
	_util_dn_btn.disabled = (_editing_row_idx >= rows.size() - 1)
	_util_move_btn.text = "Cancel Move" if (_moving_row_idx == _editing_row_idx and _moving_row_idx >= 0) else "Reorder"
	UiTheme.style_accent_button(_util_move_btn, UiTheme.COL_COND if _moving_row_idx >= 0 else Color(0.16, 0.20, 0.28), UiTheme.BORDER_GOLD if _moving_row_idx >= 0 else UiTheme.BORDER_SLATE)

	for r_idx in range(rows.size()):
		var row: Dictionary = rows[r_idx]
		var row_enabled: bool = bool(row.get("enabled", true))
		var is_sel_row: bool = (r_idx == _editing_row_idx)
		var is_moving: bool = (r_idx == _moving_row_idx)

		var card := _GambitRowPanel.new()
		card.row_idx = r_idx
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.row_dropped.connect(_on_row_dropped)

		var row_bg: Color = Color(0.14, 0.13, 0.10, 0.96) if is_moving else (Color(0.09, 0.108, 0.155, 0.96) if is_sel_row else Color(0.06, 0.072, 0.105, 0.94))
		var row_accent: Color = UiTheme.BORDER_GOLD if (is_moving or is_sel_row) else Color(0.24, 0.29, 0.40, 0.55)
		var card_sb: StyleBoxFlat = UiTheme.make_left_accent_card_style(row_accent, row_bg, 6)
		card_sb.border_width_left = 3 if (is_moving or is_sel_row) else 2
		card_sb.border_width_top = 1 if is_moving else 0
		card_sb.border_width_right = 1 if is_moving else 0
		card_sb.border_width_bottom = 1
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 8
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", card_sb)
		_rows_vbox.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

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

		# --- LINE 1: FF12 Priority Gutter + ON/OFF Switch + `if/elif [target] and [trigger]:` ---
		var line1 := HFlowContainer.new()
		line1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line1.add_theme_constant_override("h_separation", 5)
		line1.add_theme_constant_override("v_separation", 4)
		cvb.add_child(line1)

		var pri_btn := _PriorityHandle.new()
		pri_btn.row_idx = r_idx
		pri_btn.text = "%02d" % (r_idx + 1)
		pri_btn.icon = UiTheme.get_kenney_icon("play" if is_moving else "rows")
		pri_btn.expand_icon = true
		pri_btn.tooltip_text = "Drag or click to reorder priority #%d" % (r_idx + 1)
		pri_btn.custom_minimum_size = Vector2(54, 28)
		UiTheme.style_accent_button(pri_btn, UiTheme.COL_COND if is_moving else Color(0.14, 0.17, 0.24), UiTheme.BORDER_GOLD if is_moving else UiTheme.BORDER_SLATE)
		var cap_r1: int = r_idx
		pri_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_on_priority_handle_clicked(cap_r1)
		)
		line1.add_child(pri_btn)

		var on_btn := Button.new()
		on_btn.name = "ToggleRow_%d" % r_idx
		on_btn.text = "ON" if row_enabled else "OFF"
		on_btn.tooltip_text = "Toggle Gambit row ON or OFF in combat"
		on_btn.custom_minimum_size = Vector2(40, 28)
		UiTheme.style_accent_button(on_btn, UiTheme.COL_SUPPORT if row_enabled else Color(0.14, 0.16, 0.21), Color(0.45, 0.92, 0.60) if row_enabled else UiTheme.BORDER_SLATE)
		on_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_run_state.toggle_gambit_row_enabled(_selected_unit_uid, cap_r1)
				loadout_changed.emit()
				_refresh_view()
		)
		line1.add_child(on_btn)

		var kw_if := Label.new()
		kw_if.text = "if" if r_idx == 0 else "elif"
		kw_if.custom_minimum_size = Vector2(24, 24)
		kw_if.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kw_if.add_theme_font_size_override("font_size", 13)
		kw_if.add_theme_color_override("font_color", UiTheme.COL_KW)
		line1.add_child(kw_if)

		var t_btn := _build_token_btn(r_idx, "target", t_id, t_upg, eff, is_sel_row, false)
		line1.add_child(t_btn)

		var kw_and := Label.new()
		kw_and.text = "and"
		kw_and.custom_minimum_size = Vector2(24, 24)
		kw_and.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		kw_and.add_theme_font_size_override("font_size", 13)
		kw_and.add_theme_color_override("font_color", UiTheme.COL_KW)
		line1.add_child(kw_and)

		var c_btn := _build_token_btn(r_idx, "condition", c_id, c_upg, eff, is_sel_row, true)
		line1.add_child(c_btn)

		# --- LINE 2: Indented `[action()]  # computed effect  [?]` ---
		var indent := MarginContainer.new()
		indent.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		indent.add_theme_constant_override("margin_left", 14 if compact else 28)
		cvb.add_child(indent)

		var body_box := BoxContainer.new()
		body_box.vertical = compact
		body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body_box.add_theme_constant_override("separation", 6)
		indent.add_child(body_box)

		var act_hb := HBoxContainer.new()
		act_hb.add_theme_constant_override("separation", 4)
		body_box.add_child(act_hb)

		var a_btn := _build_token_btn(r_idx, "action", a_id, a_upg, eff, is_sel_row, false)
		act_hb.add_child(a_btn)

		if a_id != "":
			var info_btn := Button.new()
			info_btn.text = "?"
			info_btn.tooltip_text = "Inspect row scaling & keyword nuances"
			info_btn.custom_minimum_size = Vector2(26, 26)
			UiTheme.style_accent_button(info_btn, Color(0.14, 0.18, 0.26), UiTheme.BORDER_SLATE)
			var cap_t: String = t_id
			var cap_c: String = c_id
			var cap_a: String = a_id
			var cap_u: int = upg_slots
			info_btn.pressed.connect(func():
				_show_inspect_popup(cap_a, cap_u > 0, eff, _compute_row_mult(cap_t, cap_c, cap_u, cap_r1))
			)
			act_hb.add_child(info_btn)

		var comment_bb: String = GambitFormatter.format_row_effect_comment_bbcode(
			t_id, c_id, a_id, upg_slots, eff, _run_state.relic_ids, r_idx, row_enabled
		)
		var eff_rtl := UiTheme.make_rich_desc(comment_bb, 12)
		eff_rtl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if a_id != "":
			eff_rtl.tooltip_text = GambitFormatter.format_chip_tooltip(a_id, upg_slots > 0, eff, _compute_row_mult(t_id, c_id, upg_slots, r_idx))
		body_box.add_child(eff_rtl)

		if not row_enabled:
			var dim := Color(0.66, 0.70, 0.78, 0.65)
			kw_if.modulate = dim
			t_btn.modulate = dim
			kw_and.modulate = dim
			c_btn.modulate = dim
			indent.modulate = dim


func _build_token_btn(r_idx: int, s_name: String, g_id: String, is_upg: bool, eff: Dictionary, is_sel_row: bool, append_colon: bool) -> Button:
	var g_def: Dictionary = GambitDB.get_chip(g_id)
	var btn := Button.new()
	btn.name = "Slot_%d_%s" % [r_idx, s_name]
	btn.custom_minimum_size = Vector2(68, 28)
	var is_slot_sel: bool = is_sel_row and (_editing_slot == s_name)

	if g_def.is_empty():
		var empty_txt: String = "+ target" if s_name == "target" else ("+ trigger:" if s_name == "condition" else "+ action()")
		btn.text = empty_txt
		btn.tooltip_text = "Empty %s slot. Tap to assign." % s_name.capitalize()
		UiTheme.style_token_button(btn, UiTheme.BORDER_SLATE, is_slot_sel, true)
	else:
		var py_tok: String = GambitDB.get_py_token(g_id, is_upg)
		if append_colon:
			py_tok += ":"
		btn.text = py_tok
		btn.tooltip_text = GambitFormatter.format_chip_tooltip(g_id, is_upg, eff)
		var col: Color = UiTheme.category_color(s_name, str(g_def.get("kind", "")))
		UiTheme.style_token_button(btn, col, is_slot_sel, false)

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

	var slot_title: String = "Trigger" if _editing_slot == "condition" else _editing_slot.capitalize()
	var narrow: bool = UiTheme.get_safe_vp_size(self).x < 500.0
	_picker_header_lbl.text = "[%s] · Row #%02d" % [slot_title, _editing_row_idx + 1] if narrow else "Assign [%s] to %s Row #%02d" % [slot_title, str(unit["name"]), _editing_row_idx + 1]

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
		_picker_vbox.add_child(UiTheme.make_wrap_label("No %s chips in your Gambit bag yet." % slot_title, 13, UiTheme.COL_MUTED))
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
		pick_btn.text = "Active" if is_here else ("Assign" if owner.is_empty() else "Swap")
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
	_inspect_modal.set_modal_title(GambitDB.format_chip_label(gambit_id, upgraded) + " — Details")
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
		card.add_theme_stylebox_override("panel", UiTheme.make_left_accent_card_style(UiTheme.BORDER_GOLD if slot_idx < equipped.size() else UiTheme.BORDER_SLATE, UiTheme.BG_CARD, 7))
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
			card.add_theme_stylebox_override("panel", UiTheme.make_left_accent_card_style(UiTheme.BORDER_SLATE, UiTheme.BG_DARK, 7))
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
			card.add_theme_stylebox_override("panel", UiTheme.make_left_accent_card_style(UiTheme.COL_RELIC, UiTheme.BG_CARD, 7))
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
		prev.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.08, 0.10, 0.14, 0.95), UiTheme.BORDER_GOLD, 6, 1))
		var lbl := Label.new()
		lbl.text = "Move Row #%02d" % (row_idx + 1)
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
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
