class_name EventModal
extends ResponsiveModal

## Interactive Slay-the-Spire Event Modal.

signal event_completed

var _run_state: RunState = null
var _event_data: Dictionary = {}
var _body_lbl: Label
var _choices_vbox: VBoxContainer
var _scroll: TouchScrollContainer


func _init() -> void:
	super._init("Dungeon Event", Vector2(680, 480), false)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	get_body_holder().add_child(vb)

	_scroll = TouchScrollContainer.new()
	vb.add_child(_scroll)

	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	_scroll.add_child(inner)

	_body_lbl = UiTheme.make_wrap_label("", 15, UiTheme.COL_TEXT)
	inner.add_child(_body_lbl)

	_choices_vbox = VBoxContainer.new()
	_choices_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_vbox.add_theme_constant_override("separation", 8)
	inner.add_child(_choices_vbox)


func open_event(run_state: RunState, ev_data: Dictionary) -> void:
	_run_state = run_state
	_event_data = ev_data
	set_modal_title(str(ev_data.get("title", "Dungeon Event")))
	_body_lbl.text = str(ev_data.get("body", ""))
	_rebuild_choices()
	visible = true


func _rebuild_choices() -> void:
	for ch in _choices_vbox.get_children():
		ch.queue_free()

	var choices: Array = _event_data.get("choices", [])
	for i in range(choices.size()):
		var c: Dictionary = choices[i]
		var eff: String = str(c.get("effect", ""))
		var disabled: bool = false
		if eff == "buy_relic_35" and _run_state.gold < 35:
			disabled = true
		elif eff == "epic_action_30" and _run_state.gold < 30:
			disabled = true
		elif eff == "recruit_discount":
			var cost: int = 0 if _run_state.party.size() < 3 else 65
			if _run_state.party.size() >= BalanceConfig.MAX_PARTY_SIZE or _run_state.gold < cost:
				disabled = true

		var btn := Button.new()
		btn.name = "EventChoice_%d" % i
		btn.text = str(c.get("label", "Choose"))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.disabled = disabled
		UiTheme.style_accent_button(btn, UiTheme.COL_TARGET)
		var cap_choice: Dictionary = c
		btn.pressed.connect(func():
			if not _scroll.was_recent_drag():
				resolve_choice(cap_choice)
		)
		_choices_vbox.add_child(btn)


func resolve_choice(choice: Dictionary) -> void:
	if _run_state == null:
		return
	var eff: String = str(choice.get("effect", ""))
	var rng: RandomNumberGenerator = _run_state.rng
	match eff:
		"add_row_leader":
			if not _run_state.party.is_empty():
				_run_state.add_gambit_row(str(_run_state.party[0]["uid"]))
		"grant_rare_pair":
			var r_conds: Array[String] = GambitDB.get_obtainable_ids("condition", "rare")
			var r_acts: Array[String] = GambitDB.get_obtainable_ids("action", "rare")
			_run_state.add_gambit_chip(r_conds[rng.randi() % r_conds.size()], false)
			_run_state.add_gambit_chip(r_acts[rng.randi() % r_acts.size()], false)
		"gold_45":
			_run_state.gold += 45
		"recruit_discount":
			var cost: int = 0 if _run_state.party.size() < 3 else 65
			var owned: Array[String] = []
			for u in _run_state.party:
				owned.append(str(u["hero_id"]))
			var pool: Array[String] = UnitDB.get_recruitable_hero_ids(owned)
			if not pool.is_empty() and _run_state.gold >= cost:
				_run_state.gold -= cost
				_run_state.recruit_unit(pool[rng.randi() % pool.size()], false)
		"upgrade_random":
			_upgrade_one_chip(rng)
		"upgrade_two":
			_upgrade_one_chip(rng)
			_upgrade_one_chip(rng)
		"heal_35":
			_run_state.heal_party(0.35)
		"heal_45":
			_run_state.heal_party(0.45)
		"counter_pack":
			for u in _run_state.party:
				u["hp"] = maxi(1, int(round(float(u["hp"]) * 0.82)))
			_run_state.add_gambit_chip("t_charging_enemy", false)
			_run_state.add_gambit_chip("c_target_charging", false)
			_run_state.add_gambit_chip("a_interrupt_bash", false)
		"grant_gear":
			var gp: Array[String] = ItemDB.get_all_gear_ids()
			_run_state.gear_bag.append(gp[rng.randi() % gp.size()])
		"affliction_pack":
			_run_state.add_gambit_chip("a_venom_dart", false)
			_run_state.add_gambit_chip("a_firebolt", false)
		"vitality_boost":
			for u in _run_state.party:
				u["max_hp"] = int(u["max_hp"]) + 10
			_run_state.heal_party(0.50)
		"buy_relic_35":
			_run_state.gold = maxi(0, _run_state.gold - 35)
			var avail: Array[String] = []
			for rid in ItemDB.get_all_relic_ids():
				if not _run_state.has_relic(rid):
					avail.append(rid)
			if not avail.is_empty():
				_run_state.add_relic(avail[rng.randi() % avail.size()])
		"heal_and_gold":
			_run_state.heal_party(0.40)
			_run_state.gold += 25
		"gear_and_gold":
			var gp2: Array[String] = ItemDB.get_all_gear_ids()
			_run_state.gear_bag.append(gp2[rng.randi() % gp2.size()])
			_run_state.gold += 20
		"bounty_pack":
			_run_state.gold += 60
			_run_state.add_gambit_chip("t_boss_elite", false)
		"scrap_pack":
			_run_state.gold += 20
			var c_acts: Array[String] = GambitDB.get_obtainable_ids("action", "common")
			_run_state.add_gambit_chip(c_acts[rng.randi() % c_acts.size()], false)
		"epic_action_30":
			_run_state.gold = maxi(0, _run_state.gold - 30)
			var e_acts: Array[String] = GambitDB.get_obtainable_ids("action", "epic")
			_run_state.add_gambit_chip(e_acts[rng.randi() % e_acts.size()], false)

	_body_lbl.text = str(choice.get("outcome", "Done!"))
	for ch in _choices_vbox.get_children():
		ch.queue_free()
	var cont := Button.new()
	cont.name = "EventContinueButton"
	cont.text = "Continue to Map"
	cont.custom_minimum_size = Vector2(160, 40)
	UiTheme.style_accent_button(cont, UiTheme.COL_SUPPORT)
	cont.pressed.connect(func():
		visible = false
		event_completed.emit()
	)
	_choices_vbox.add_child(cont)


func _upgrade_one_chip(rng: RandomNumberGenerator) -> void:
	var cands: Array[int] = []
	for ch in _run_state.gambit_bag:
		if not bool(ch["upgraded"]):
			cands.append(int(ch["inst_id"]))
	if not cands.is_empty():
		_run_state.upgrade_chip(cands[rng.randi() % cands.size()])
