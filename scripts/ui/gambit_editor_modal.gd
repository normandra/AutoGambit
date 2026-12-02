class_name GambitEditorModal
extends ResponsiveModal

## Core USP UI: FF12 Gambit Priority Programmer & Gear/Relics Loadout.

signal loadout_changed

var _run_state: RunState = null
var _selected_unit_uid: String = ""
var _active_tab: String = "gambits"  # "gambits" or "gear"
var _editing_row_idx: int = 0
var _editing_slot: String = "action"  # "target", "condition", "action"
var _picker_open: bool = true

var _top_bar: BoxContainer
var _unit_tabs_flow: HFlowContainer
var _subtab_gambits_btn: Button
var _subtab_gear_btn: Button
var _stats_lbl: Label

var _gambits_panel: VBoxContainer
var _rows_scroll: TouchScrollContainer
var _rows_vbox: VBoxContainer
var _picker_panel: PanelContainer
var _picker_header_lbl: Label
var _picker_clear_btn: Button
var _picker_scroll: TouchScrollContainer
var _picker_vbox: VBoxContainer

var _gear_panel: VBoxContainer
var _gear_scroll: TouchScrollContainer
var _gear_vbox: VBoxContainer


func _init() -> void:
	super._init("Gambit Programmer & Loadout", Vector2(920, 630), true)
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 6)
	get_body_holder().add_child(root_vb)

	# Hero selector + Sub-tab bar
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
	sub_hbox.add_theme_constant_override("separation", 6)
	_top_bar.add_child(sub_hbox)

	_subtab_gambits_btn = Button.new()
	_subtab_gambits_btn.name = "TabGambitsButton"
	_subtab_gambits_btn.text = "Gambits"
	_subtab_gambits_btn.custom_minimum_size = Vector2(88, 34)
	_subtab_gambits_btn.pressed.connect(func():
		_active_tab = "gambits"
		_refresh_view()
	)
	sub_hbox.add_child(_subtab_gambits_btn)

	_subtab_gear_btn = Button.new()
	_subtab_gear_btn.name = "TabGearButton"
	_subtab_gear_btn.text = "Gear & Relics"
	_subtab_gear_btn.custom_minimum_size = Vector2(114, 34)
	_subtab_gear_btn.pressed.connect(func():
		_active_tab = "gear"
		_refresh_view()
	)
	sub_hbox.add_child(_subtab_gear_btn)

	_stats_lbl = UiTheme.make_wrap_label("", 13, UiTheme.COL_MUTED)
	root_vb.add_child(_stats_lbl)

	# --- GAMBITS TAB ---
	_gambits_panel = VBoxContainer.new()
	_gambits_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gambits_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gambits_panel.add_theme_constant_override("separation", 6)
	root_vb.add_child(_gambits_panel)

	_rows_scroll = TouchScrollContainer.new()
	_rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows_scroll.size_flags_stretch_ratio = 1.15
	_gambits_panel.add_child(_rows_scroll)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 6)
	_rows_scroll.add_child(_rows_vbox)

	_picker_panel = PanelContainer.new()
	_picker_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_picker_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picker_panel.size_flags_stretch_ratio = 1.0
	_picker_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_DARK, UiTheme.BORDER_SLATE, 8, 2))
	_gambits_panel.add_child(_picker_panel)

	var p_vb := VBoxContainer.new()
	p_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_theme_constant_override("separation", 6)
	_picker_panel.add_child(p_vb)

	var p_head := HBoxContainer.new()
	p_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_head.add_theme_constant_override("separation", 6)
	p_vb.add_child(p_head)

	_picker_header_lbl = UiTheme.make_wrap_label("Tap any slot above to pick a Gambit Chip", 13, UiTheme.COL_GOLD)
	p_head.add_child(_picker_header_lbl)

	_picker_clear_btn = Button.new()
	_picker_clear_btn.name = "ClearSlotButton"
	_picker_clear_btn.text = "Clear Slot"
	_picker_clear_btn.custom_minimum_size = Vector2(88, 32)
	_picker_clear_btn.pressed.connect(func():
		if _run_state != null:
			_run_state.assign_chip_to_slot(_selected_unit_uid, _editing_row_idx, _editing_slot, 0)
			loadout_changed.emit()
			_refresh_view()
	)
	p_head.add_child(_picker_clear_btn)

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


func open_for_run(run_state: RunState, focus_unit_uid: String = "", start_tab: String = "gambits") -> void:
	_run_state = run_state
	_active_tab = start_tab
	if focus_unit_uid != "" and not run_state.get_unit_by_uid(focus_unit_uid).is_empty():
		_selected_unit_uid = focus_unit_uid
	elif not run_state.party.is_empty() and run_state.get_unit_by_uid(_selected_unit_uid).is_empty():
		_selected_unit_uid = str(run_state.party[0]["uid"])
	_editing_row_idx = 0
	_editing_slot = "action"
	_picker_open = true
	visible = true
	_refresh_view()


func set_active_tab(tab_name: String) -> void:
	_active_tab = tab_name
	_refresh_view()


func on_responsive_relayout(vp_size: Vector2, _modal_size: Vector2) -> void:
	if _top_bar != null:
		_top_bar.vertical = vp_size.x < 560.0
	if visible and _run_state != null:
		_refresh_view()


func _refresh_view() -> void:
	if _run_state == null or _run_state.party.is_empty():
		return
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
		btn.custom_minimum_size = Vector2(82, 32)
		if uid == _selected_unit_uid:
			UiTheme.style_accent_button(btn, UiTheme.COL_TARGET, UiTheme.BORDER_GOLD)
		btn.pressed.connect(func():
			_selected_unit_uid = uid
			_editing_row_idx = 0
			_refresh_view()
		)
		_unit_tabs_flow.add_child(btn)

	UiTheme.style_accent_button(_subtab_gambits_btn, UiTheme.COL_TARGET if _active_tab == "gambits" else Color(0.20, 0.24, 0.34))
	UiTheme.style_accent_button(_subtab_gear_btn, UiTheme.COL_RELIC if _active_tab == "gear" else Color(0.20, 0.24, 0.34))

	var eff: Dictionary = _run_state.get_effective_stats(unit)
	_stats_lbl.text = "%s (%s) • HP %d/%d • ATK %d • MND %d • DEF %d • SPD %d • Priority Rows: %d (Zero innate skills — acts only via Gambits)" % [
		str(unit["name"]), str(unit["role"]), int(unit["hp"]), int(eff["max_hp"]),
		int(eff["atk"]), int(eff["mnd"]), int(eff["def"]), int(eff["spd"]), int(eff["max_rows"])
	]

	_gambits_panel.visible = (_active_tab == "gambits")
	_gear_panel.visible = (_active_tab == "gear")
	if _active_tab == "gambits":
		_rebuild_gambit_rows(unit)
		_rebuild_chip_picker(unit)
	else:
		_rebuild_gear_tab(unit)


func _rebuild_gambit_rows(unit: Dictionary) -> void:
	for ch in _rows_vbox.get_children():
		ch.queue_free()

	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var narrow: bool = vp.x < 640.0
	var rows: Array = unit.get("gambit_rows", [])
	_editing_row_idx = clampi(_editing_row_idx, 0, maxi(0, rows.size() - 1))

	for r_idx in range(rows.size()):
		var row: Dictionary = rows[r_idx]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_sel_row: bool = (r_idx == _editing_row_idx)
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.BORDER_GOLD if is_sel_row else UiTheme.BORDER_SLATE, 8, 2))
		_rows_vbox.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var main_line := BoxContainer.new()
		main_line.vertical = narrow
		main_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main_line.add_theme_constant_override("separation", 6)
		cvb.add_child(main_line)

		# Priority badge + Move Up/Down
		var prio_hb := HBoxContainer.new()
		prio_hb.add_theme_constant_override("separation", 4)
		main_line.add_child(prio_hb)

		var num_lbl := Label.new()
		num_lbl.text = "#%d" % (r_idx + 1)
		num_lbl.custom_minimum_size = Vector2(26, 30)
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_size_override("font_size", 14)
		num_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD)
		prio_hb.add_child(num_lbl)

		var up_btn := Button.new()
		up_btn.text = "▲"
		up_btn.custom_minimum_size = Vector2(30, 30)
		up_btn.disabled = (r_idx == 0)
		var cap_r1: int = r_idx
		up_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_run_state.reorder_gambit_row(_selected_unit_uid, cap_r1, -1)
				_editing_row_idx = maxi(0, cap_r1 - 1)
				loadout_changed.emit()
				_refresh_view()
		)
		prio_hb.add_child(up_btn)

		var dn_btn := Button.new()
		dn_btn.text = "▼"
		dn_btn.custom_minimum_size = Vector2(30, 30)
		dn_btn.disabled = (r_idx == rows.size() - 1)
		dn_btn.pressed.connect(func():
			if not _rows_scroll.was_recent_drag():
				_run_state.reorder_gambit_row(_selected_unit_uid, cap_r1, 1)
				_editing_row_idx = mini(rows.size() - 1, cap_r1 + 1)
				loadout_changed.emit()
				_refresh_view()
		)
		prio_hb.add_child(dn_btn)

		# 3 Slot buttons
		var slots_box := BoxContainer.new()
		slots_box.vertical = narrow and vp.x < 460.0
		slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots_box.add_theme_constant_override("separation", 5)
		main_line.add_child(slots_box)

		var t_chip: Dictionary = _run_state.get_chip_instance(int(row.get("target", 0)))
		var c_chip: Dictionary = _run_state.get_chip_instance(int(row.get("condition", 0)))
		var a_chip: Dictionary = _run_state.get_chip_instance(int(row.get("action", 0)))
		var t_id: String = str(t_chip.get("gambit_id", ""))
		var c_id: String = str(c_chip.get("gambit_id", ""))
		var a_id: String = str(a_chip.get("gambit_id", ""))

		for spec in [
			{"slot": "target", "chip": t_chip, "id": t_id, "prefix": "Target"},
			{"slot": "condition", "chip": c_chip, "id": c_id, "prefix": "If"},
			{"slot": "action", "chip": a_chip, "id": a_id, "prefix": "Act"},
		]:
			var s_name: String = str(spec["slot"])
			var g_id: String = str(spec["id"])
			var g_def: Dictionary = GambitDB.get_chip(g_id)
			var is_upg: bool = bool(spec["chip"].get("upgraded", false))

			var s_btn := Button.new()
			s_btn.name = "Slot_%d_%s" % [r_idx, s_name]
			s_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			s_btn.custom_minimum_size = Vector2(78, 34)
			s_btn.clip_text = true
			if g_def.is_empty():
				s_btn.text = "[+ %s]" % str(spec["prefix"])
				UiTheme.style_accent_button(s_btn, Color(0.16, 0.19, 0.25), UiTheme.BORDER_SLATE)
			else:
				var short_txt: String = str(g_def.get("short", g_def.get("name", "?"))) + ("+" if is_upg else "")
				s_btn.text = short_txt
				var icon_p: String = str(g_def.get("icon", ""))
				if icon_p != "" and ResourceLoader.exists(icon_p):
					s_btn.icon = load(icon_p)
					s_btn.expand_icon = true
				var col: Color = UiTheme.category_color(s_name, str(g_def.get("kind", "")))
				var border_c: Color = UiTheme.BORDER_GOLD if (is_sel_row and _editing_slot == s_name) else Color.WHITE
				UiTheme.style_accent_button(s_btn, col, border_c)

			var cap_slot: String = s_name
			s_btn.pressed.connect(func():
				if not _rows_scroll.was_recent_drag():
					_editing_row_idx = cap_r1
					_editing_slot = cap_slot
					_picker_open = true
					_refresh_view()
			)
			slots_box.add_child(s_btn)

		var desc_text: String = GambitEngine.describe_ids(t_id, c_id, a_id)
		var warn: bool = desc_text.begins_with("Mismatch") or desc_text.begins_with("Incomplete")
		cvb.add_child(UiTheme.make_wrap_label(desc_text, 12, Color(1.0, 0.56, 0.45) if warn else UiTheme.COL_MUTED))


func _rebuild_chip_picker(unit: Dictionary) -> void:
	for ch in _picker_vbox.get_children():
		ch.queue_free()

	var slot_title: String = _editing_slot.capitalize()
	_picker_header_lbl.text = "Assign [%s] to %s Row #%d (Tap chip to equip or swap)" % [slot_title, str(unit["name"]), _editing_row_idx + 1]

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
		var g_def: Dictionary = GambitDB.get_chip(g_id)
		var owner: Dictionary = _run_state.find_chip_owner(inst_id)
		var is_here: bool = (inst_id == cur_inst_id)

		var item_panel := PanelContainer.new()
		item_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: Color = UiTheme.category_color(_editing_slot, str(g_def.get("kind", "")))
		item_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.BORDER_GOLD if is_here else col.darkened(0.25), 8, 2 if is_here else 1))
		_picker_vbox.add_child(item_panel)

		var row_hb := BoxContainer.new()
		var vp: Vector2 = UiTheme.get_safe_vp_size(self)
		row_hb.vertical = vp.x < 500.0
		row_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_theme_constant_override("separation", 8)
		item_panel.add_child(row_hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row_hb.add_child(info_vb)

		var owner_tag: String = "Equipped Here" if is_here else ("On %s #%d" % [str(owner["unit_name"]), int(owner["row"]) + 1] if not owner.is_empty() else "In Bag")
		var rarity_tag: String = str(g_def.get("rarity", "common")).to_upper()
		var title_line: String = "%s  [%s • %s]" % [GambitDB.format_chip_label(g_id, upg), rarity_tag, owner_tag]
		info_vb.add_child(UiTheme.make_wrap_label(title_line, 13, UiTheme.COL_GOLD if is_here else UiTheme.COL_TEXT))
		var desc_str: String = str(g_def.get("desc", "")) + (" (+28% Upgraded Bonus!)" if upg else "")
		info_vb.add_child(UiTheme.make_wrap_label(desc_str, 12, UiTheme.COL_MUTED))

		var pick_btn := Button.new()
		pick_btn.name = "PickChip_%d" % inst_id
		pick_btn.text = "Equipped" if is_here else ("Equip" if owner.is_empty() else "Swap")
		pick_btn.disabled = is_here
		pick_btn.custom_minimum_size = Vector2(82, 34)
		UiTheme.style_accent_button(pick_btn, col)
		var cap_inst: int = inst_id
		pick_btn.pressed.connect(func():
			if not _picker_scroll.was_recent_drag():
				_run_state.assign_chip_to_slot(_selected_unit_uid, _editing_row_idx, _editing_slot, cap_inst)
				loadout_changed.emit()
				_refresh_view()
		)
		row_hb.add_child(pick_btn)


func _rebuild_gear_tab(unit: Dictionary) -> void:
	for ch in _gear_vbox.get_children():
		ch.queue_free()

	_gear_vbox.add_child(UiTheme.make_wrap_label("Equipped Unit Gear (Up to 2 per Hero — freely swappable)", 14, UiTheme.COL_GOLD))
	var equipped: Array = unit.get("gear_ids", [])
	for slot_idx in range(BalanceConfig.MAX_GEAR_SLOTS):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 8, 1))
		_gear_vbox.add_child(card)

		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		if slot_idx < equipped.size():
			var gid: String = str(equipped[slot_idx])
			var g: Dictionary = ItemDB.get_gear(gid)
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label("Slot %d: %s" % [slot_idx + 1, str(g.get("name", gid))], 14, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(g.get("desc", "")), 12, UiTheme.COL_TEXT))
			hb.add_child(vb)

			var rem_btn := Button.new()
			rem_btn.text = "Unequip"
			rem_btn.custom_minimum_size = Vector2(88, 34)
			var cap_slot: int = slot_idx
			rem_btn.pressed.connect(func():
				if not _gear_scroll.was_recent_drag():
					_run_state.equip_gear(_selected_unit_uid, cap_slot, "")
					loadout_changed.emit()
					_refresh_view()
			)
			hb.add_child(rem_btn)
		else:
			hb.add_child(UiTheme.make_wrap_label("Slot %d: [Empty] — Select Gear below to equip" % (slot_idx + 1), 13, UiTheme.COL_MUTED))

	_gear_vbox.add_child(UiTheme.make_wrap_label("Gear Inventory (%d items)" % _run_state.gear_bag.size(), 14, UiTheme.COL_GOLD))
	if _run_state.gear_bag.is_empty():
		_gear_vbox.add_child(UiTheme.make_wrap_label("No spare Gear in bag. Win battles, open Chests, or visit Shops!", 13, UiTheme.COL_MUTED))
	else:
		for gid in _run_state.gear_bag:
			var g: Dictionary = ItemDB.get_gear(gid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_DARK, UiTheme.BORDER_SLATE, 8, 1))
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
			eq_btn.custom_minimum_size = Vector2(76, 34)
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

	_gear_vbox.add_child(UiTheme.make_wrap_label("Party Relics (%d active)" % _run_state.relic_ids.size(), 14, UiTheme.COL_RELIC.lightened(0.35)))
	if _run_state.relic_ids.is_empty():
		_gear_vbox.add_child(UiTheme.make_wrap_label("No Party Relics yet.", 13, UiTheme.COL_MUTED))
	else:
		for rid in _run_state.relic_ids:
			var r: Dictionary = ItemDB.get_relic(rid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.COL_RELIC, 8, 1))
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label(str(r.get("name", rid)), 13, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(r.get("desc", "")), 12, UiTheme.COL_TEXT))
			card.add_child(vb)
			_gear_vbox.add_child(card)
