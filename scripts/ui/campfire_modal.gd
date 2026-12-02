class_name CampfireModal
extends ResponsiveModal

## Campfire Sanctuary: Rest (+40% HP), Upgrade a Gambit Chip (+28% power), or Recruit an Ally.

signal campfire_finished

var _run_state: RunState = null
var _mode: String = "menu"  # "menu" or "upgrade"
var _scroll: TouchScrollContainer
var _vbox: VBoxContainer


func _init() -> void:
	super._init("Campfire Sanctuary", Vector2(700, 500), false)
	_scroll = TouchScrollContainer.new()
	get_body_holder().add_child(_scroll)

	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 10)
	_scroll.add_child(_vbox)


func open_campfire(run_state: RunState) -> void:
	_run_state = run_state
	_mode = "menu"
	visible = true
	_rebuild()


func _rebuild() -> void:
	for ch in _vbox.get_children():
		ch.queue_free()
	if _run_state == null:
		return

	if _mode == "menu":
		_vbox.add_child(UiTheme.make_wrap_label("Warm firelight illuminates the stone hall. Choose one sanctuary action:", 14, UiTheme.COL_MUTED))

		var rest_btn := Button.new()
		rest_btn.name = "CampRestButton"
		rest_btn.text = "Rest by Fire (Restore 40% Max Health to Party)"
		rest_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rest_btn.custom_minimum_size = Vector2(0, 46)
		UiTheme.style_accent_button(rest_btn, UiTheme.COL_SUPPORT)
		rest_btn.pressed.connect(func():
			if not _scroll.was_recent_drag():
				_run_state.heal_party(BalanceConfig.CAMP_HEAL_RATIO)
				visible = false
				campfire_finished.emit()
		)
		_vbox.add_child(rest_btn)

		var has_upgradeable: bool = false
		for ch in _run_state.gambit_bag:
			if not bool(ch["upgraded"]):
				has_upgradeable = true
				break

		var upg_btn := Button.new()
		upg_btn.name = "CampUpgradeButton"
		upg_btn.text = "Hone a Gambit Chip (+28% Power Upgrade)"
		upg_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		upg_btn.custom_minimum_size = Vector2(0, 46)
		upg_btn.disabled = not has_upgradeable
		UiTheme.style_accent_button(upg_btn, UiTheme.COL_COND)
		upg_btn.pressed.connect(func():
			if not _scroll.was_recent_drag():
				_mode = "upgrade"
				_rebuild()
		)
		_vbox.add_child(upg_btn)

		if _run_state.party.size() < BalanceConfig.MAX_PARTY_SIZE:
			var owned: Array[String] = []
			for u in _run_state.party:
				owned.append(str(u["hero_id"]))
			var recruits: Array[String] = UnitDB.get_recruitable_hero_ids(owned)
			if not recruits.is_empty():
				var hid: String = recruits[_run_state.rng.randi() % recruits.size()]
				var h: Dictionary = UnitDB.get_hero(hid)
				var rec_card := PanelContainer.new()
				rec_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rec_card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(UiTheme.COL_TARGET, 10, 8))
				_vbox.add_child(rec_card)

				var r_hb := BoxContainer.new()
				r_hb.vertical = UiTheme.get_safe_vp_size(self).x < 460.0
				r_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				r_hb.add_theme_constant_override("separation", 10)
				rec_card.add_child(r_hb)

				var p_tex: Texture2D = UiTheme._load_tex(str(h.get("portrait", "")))
				if p_tex != null:
					var p_box := Control.new()
					p_box.custom_minimum_size = Vector2(46, 46)
					p_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					var p_tr := TextureRect.new()
					p_tr.texture = p_tex
					p_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					p_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					p_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					p_box.add_child(p_tr)
					r_hb.add_child(p_box)

				var rec_btn := Button.new()
				rec_btn.name = "CampRecruitButton"
				rec_btn.text = "Recruit %s (%s) — Free!" % [str(h["name"]), str(h["role"])]
				rec_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rec_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				rec_btn.custom_minimum_size = Vector2(0, 44)
				UiTheme.style_accent_button(rec_btn, UiTheme.COL_TARGET, UiTheme.BORDER_GOLD)
				var cap_hid: String = hid
				rec_btn.pressed.connect(func():
					if not _scroll.was_recent_drag():
						_run_state.recruit_unit(cap_hid, true)
						visible = false
						campfire_finished.emit()
				)
				r_hb.add_child(rec_btn)
	else:
		var back_btn := Button.new()
		back_btn.text = "Back"
		back_btn.custom_minimum_size = Vector2(88, 34)
		back_btn.pressed.connect(func():
			_mode = "menu"
			_rebuild()
		)
		_vbox.add_child(back_btn)

		_vbox.add_child(UiTheme.make_wrap_label("Select any un-upgraded Gambit Chip to upgrade to + Rank (+28% Power):", 14, UiTheme.COL_GOLD))
		for chip in _run_state.gambit_bag:
			if bool(chip["upgraded"]):
				continue
			var inst_id: int = int(chip["inst_id"])
			var gid: String = str(chip["gambit_id"])
			var def: Dictionary = GambitDB.get_chip(gid)
			var owner: Dictionary = _run_state.find_chip_owner(inst_id)
			var owner_txt: String = "On %s" % str(owner["unit_name"]) if not owner.is_empty() else "In Bag"

			var btn := Button.new()
			btn.name = "UpgradeChip_%d" % inst_id
			btn.text = "%s -> %s+ [%s]" % [str(def.get("name", gid)), str(def.get("name", gid)), owner_txt]
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 40)
			var col: Color = UiTheme.category_color(str(chip["category"]), str(def.get("kind", "")))
			UiTheme.style_accent_button(btn, col)
			var cap_id: int = inst_id
			btn.pressed.connect(func():
				if not _scroll.was_recent_drag():
					_run_state.upgrade_chip(cap_id)
					visible = false
					campfire_finished.emit()
			)
			_vbox.add_child(btn)
