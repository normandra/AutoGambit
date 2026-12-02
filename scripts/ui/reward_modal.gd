class_name RewardModal
extends ResponsiveModal

## Post-battle / Chest loot screen: structured Loot Badges + Slay-the-Spire Gambit Cards.

signal reward_finished

var _run_state: RunState = null
var _body_vb: VBoxContainer
var _loot_flow: HFlowContainer
var _prompt_lbl: Label
var _scroll: TouchScrollContainer
var _cards_vbox: VBoxContainer
var _skip_btn: Button
var _picked_gambit: bool = false
var _inspect_modal: ResponsiveModal
var _inspect_rtl: RichTextLabel


func _init() -> void:
	super._init("Victory Spoils", Vector2(780, 540), false)
	_body_vb = VBoxContainer.new()
	_body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_vb.add_theme_constant_override("separation", 8)
	get_body_holder().add_child(_body_vb)

	_loot_flow = HFlowContainer.new()
	_loot_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loot_flow.add_theme_constant_override("h_separation", 8)
	_loot_flow.add_theme_constant_override("v_separation", 6)
	_body_vb.add_child(_loot_flow)

	_prompt_lbl = UiTheme.make_wrap_label("Claim 1 Gambit Chip (Hover or tap ? for scaling rules):", 13, UiTheme.COL_MUTED)
	_body_vb.add_child(_prompt_lbl)

	_scroll = TouchScrollContainer.new()
	_body_vb.add_child(_scroll)

	_cards_vbox = VBoxContainer.new()
	_cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_vbox.add_theme_constant_override("separation", 8)
	_scroll.add_child(_cards_vbox)

	_skip_btn = Button.new()
	_skip_btn.name = "RewardSkipButton"
	_skip_btn.text = "Skip & Continue"
	_skip_btn.custom_minimum_size = Vector2(150, 38)
	_skip_btn.pressed.connect(func():
		visible = false
		reward_finished.emit()
	)
	_body_vb.add_child(_skip_btn)


func open_rewards(run_state: RunState, gold_gained: int, bonus_gear_id: String, bonus_relic_id: String, offers: Array[String], title_txt: String = "Victory Spoils") -> void:
	_run_state = run_state
	_picked_gambit = false
	set_modal_title(title_txt)

	for ch in _loot_flow.get_children():
		ch.queue_free()
	_loot_flow.add_child(RpgWidgets.build_stat_tile("gold", "GOLD", "+%d" % gold_gained, UiTheme.COL_GOLD, "Gold added to your pouch."))
	if bonus_gear_id != "":
		var g: Dictionary = ItemDB.get_gear(bonus_gear_id)
		_loot_flow.add_child(RpgWidgets.build_stat_tile("gear", "GEAR", str(g.get("name", bonus_gear_id)), UiTheme.COL_TARGET, str(g.get("desc", ""))))
	if bonus_relic_id != "":
		var r: Dictionary = ItemDB.get_relic(bonus_relic_id)
		_loot_flow.add_child(RpgWidgets.build_stat_tile("relic", "RELIC", str(r.get("name", bonus_relic_id)), UiTheme.COL_RELIC, str(r.get("desc", ""))))

	var ref_stats: Dictionary = {}
	if run_state != null and not run_state.party.is_empty():
		ref_stats = run_state.get_effective_stats(run_state.party[0])

	for ch in _cards_vbox.get_children():
		ch.queue_free()

	var narrow: bool = UiTheme.get_safe_vp_size(self).x < 480.0
	for gid in offers:
		var chip: Dictionary = GambitDB.get_chip(gid)
		if chip.is_empty():
			continue
		var cat: String = str(chip.get("category", ""))
		var col: Color = UiTheme.category_color(cat, str(chip.get("kind", "")))

		var take_btn := Button.new()
		take_btn.name = "TakeReward_" + gid
		take_btn.text = "Claim"
		take_btn.icon = UiTheme.get_kenney_icon("check")
		take_btn.expand_icon = true
		take_btn.custom_minimum_size = Vector2(96, 38)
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

		var card := RpgWidgets.build_gambit_card(
			gid, false, ref_stats, take_btn, "",
			func(): _show_inspect(cap_gid, ref_stats),
			narrow
		)
		_cards_vbox.add_child(card)

	visible = true


func _show_inspect(gid: String, stats: Dictionary) -> void:
	if _inspect_modal == null:
		_inspect_modal = RpgWidgets.create_inspect_modal(self)
		var sc := TouchScrollContainer.new()
		_inspect_modal.get_body_holder().add_child(sc)
		_inspect_rtl = UiTheme.make_rich_desc("", 14)
		sc.add_child(_inspect_rtl)
	_inspect_modal.set_modal_title(GambitDB.format_chip_label(gid, false) + " — Details")
	_inspect_rtl.text = "%s\n\n[color=%s]%s[/color]" % [
		GambitFormatter.format_chip_bbcode(gid, false, stats),
		GambitFormatter.HEX_MUTED,
		GambitFormatter.format_chip_tooltip(gid, false, stats)
	]
	_inspect_modal.visible = true
