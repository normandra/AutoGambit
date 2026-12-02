class_name RewardModal
extends ResponsiveModal

## Post-battle / Chest loot screen: Gold + Gear/Relic + Pick 1-of-3 Gambit Chips.

signal reward_finished

var _run_state: RunState = null
var _body_vb: VBoxContainer
var _scroll: TouchScrollContainer
var _cards_vbox: VBoxContainer
var _header_loot_lbl: Label
var _skip_btn: Button
var _picked_gambit: bool = false


func _init() -> void:
	super._init("Victory Spoils", Vector2(760, 520), false)
	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 8)
	get_body_holder().add_child(_body_vb)

	_header_loot_lbl = UiTheme.make_wrap_label("", 14, UiTheme.COL_GOLD)
	_body_vb.add_child(_header_loot_lbl)

	_scroll = TouchScrollContainer.new()
	_body_vb.add_child(_scroll)

	_cards_vbox = VBoxContainer.new()
	_cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_vbox.add_theme_constant_override("separation", 8)
	_scroll.add_child(_cards_vbox)

	_skip_btn = Button.new()
	_skip_btn.name = "RewardSkipButton"
	_skip_btn.text = "Skip Gambit & Continue to Map"
	_skip_btn.custom_minimum_size = Vector2(180, 38)
	_skip_btn.pressed.connect(func():
		visible = false
		reward_finished.emit()
	)
	_body_vb.add_child(_skip_btn)


func open_rewards(run_state: RunState, gold_gained: int, bonus_gear_id: String, bonus_relic_id: String, offers: Array[String], title_txt: String = "Victory Spoils") -> void:
	_run_state = run_state
	_picked_gambit = false
	set_modal_title(title_txt)

	var loot_parts: Array[String] = ["+%d Gold" % gold_gained]
	if bonus_gear_id != "":
		loot_parts.append("Gear Found: %s" % str(ItemDB.get_gear(bonus_gear_id).get("name", bonus_gear_id)))
	if bonus_relic_id != "":
		loot_parts.append("Relic Found: %s" % str(ItemDB.get_relic(bonus_relic_id).get("name", bonus_relic_id)))
	_header_loot_lbl.text = " • ".join(loot_parts) + "\nChoose 1 Gambit Chip to add to your bag:"

	for ch in _cards_vbox.get_children():
		ch.queue_free()

	for gid in offers:
		var chip: Dictionary = GambitDB.get_chip(gid)
		if chip.is_empty():
			continue
		var cat: String = str(chip.get("category", ""))
		var col: Color = UiTheme.category_color(cat, str(chip.get("kind", "")))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, col, 8, 2))
		_cards_vbox.add_child(card)

		var hb := BoxContainer.new()
		hb.vertical = UiTheme.get_safe_vp_size(self).x < 480.0
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		hb.add_child(vb)

		vb.add_child(UiTheme.make_wrap_label("[%s • %s] %s" % [cat.to_upper(), str(chip.get("rarity", "common")).to_upper(), str(chip.get("name", gid))], 15, UiTheme.COL_GOLD))
		vb.add_child(UiTheme.make_wrap_label(str(chip.get("desc", "")), 13, UiTheme.COL_TEXT))

		var take_btn := Button.new()
		take_btn.name = "TakeReward_" + gid
		take_btn.text = "Claim"
		take_btn.custom_minimum_size = Vector2(90, 38)
		UiTheme.style_accent_button(take_btn, col)
		var cap_gid: String = gid
		take_btn.pressed.connect(func():
			if _picked_gambit or _scroll.was_recent_drag():
				return
			_picked_gambit = true
			if _run_state != null:
				_run_state.add_gambit_chip(cap_gid, false)
			visible = false
			reward_finished.emit()
		)
		hb.add_child(take_btn)

	visible = true
