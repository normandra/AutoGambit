class_name ShopModal
extends ResponsiveModal

## Dungeon Outfitter Shop: Buy Gambits, Gear, Relics, Recruits, plus Salvage Tab for Gold refunds.

signal shop_closed
signal purchase_made

var _run_state: RunState = null
var _tab: String = "buy"  # "buy" or "salvage"
var _stock: Array[Dictionary] = []

var _gold_lbl: Label
var _top_hb: BoxContainer
var _buy_tab_btn: Button
var _salvage_tab_btn: Button
var _scroll: TouchScrollContainer
var _list_vbox: VBoxContainer
var _leave_btn: Button


func _init() -> void:
	super._init("Dungeon Outfitter", Vector2(820, 580), false)
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	get_body_holder().add_child(root_vb)

	_top_hb = BoxContainer.new()
	_top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(_top_hb)

	_gold_lbl = UiTheme.make_wrap_label("Gold: 0G", 15, UiTheme.COL_GOLD)
	_top_hb.add_child(_gold_lbl)

	var tabs_hb := HBoxContainer.new()
	tabs_hb.add_theme_constant_override("separation", 6)
	_top_hb.add_child(tabs_hb)

	_buy_tab_btn = Button.new()
	_buy_tab_btn.name = "ShopBuyTab"
	_buy_tab_btn.text = "Buy Stock"
	_buy_tab_btn.custom_minimum_size = Vector2(100, 34)
	_buy_tab_btn.pressed.connect(func():
		_tab = "buy"
		_refresh_shop()
	)
	tabs_hb.add_child(_buy_tab_btn)

	_salvage_tab_btn = Button.new()
	_salvage_tab_btn.name = "ShopSalvageTab"
	_salvage_tab_btn.text = "Salvage Chips"
	_salvage_tab_btn.custom_minimum_size = Vector2(116, 34)
	_salvage_tab_btn.pressed.connect(func():
		_tab = "salvage"
		_refresh_shop()
	)
	tabs_hb.add_child(_salvage_tab_btn)

	_scroll = TouchScrollContainer.new()
	root_vb.add_child(_scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 8)
	_scroll.add_child(_list_vbox)

	_leave_btn = Button.new()
	_leave_btn.name = "LeaveShopButton"
	_leave_btn.text = "Leave Shop & Return to Map"
	_leave_btn.custom_minimum_size = Vector2(180, 38)
	UiTheme.style_accent_button(_leave_btn, Color(0.24, 0.30, 0.42))
	_leave_btn.pressed.connect(func():
		visible = false
		shop_closed.emit()
	)
	root_vb.add_child(_leave_btn)


func open_shop(run_state: RunState) -> void:
	_run_state = run_state
	_tab = "buy"
	_generate_stock()
	visible = true
	_refresh_shop()


func set_shop_tab(tab_name: String) -> void:
	_tab = tab_name
	_refresh_shop()


func on_responsive_relayout(vp_size: Vector2, _modal_size: Vector2) -> void:
	if _top_hb != null:
		_top_hb.vertical = vp_size.x < 500.0
	if visible and _run_state != null:
		_refresh_shop()


func get_stock() -> Array[Dictionary]:
	return _stock


func _generate_stock() -> void:
	_stock.clear()
	if _run_state == null:
		return
	var rng: RandomNumberGenerator = _run_state.rng

	# 4 Gambit chips across categories
	for cat in ["target", "condition", "action", "action"]:
		var pool: Array[String] = GambitDB.get_obtainable_ids(cat)
		var gid: String = pool[rng.randi() % pool.size()]
		var def: Dictionary = GambitDB.get_chip(gid)
		_stock.append({
			"kind": "gambit",
			"id": gid,
			"name": str(def.get("name", gid)),
			"desc": str(def.get("desc", "")),
			"category": cat,
			"rarity": str(def.get("rarity", "common")),
			"price": BalanceConfig.get_shop_gambit_price(str(def.get("rarity", "common"))),
			"sold": false,
		})

	# 2 Gear items
	var gear_pool: Array[String] = ItemDB.get_all_gear_ids()
	for _i in range(2):
		var gid: String = gear_pool[rng.randi() % gear_pool.size()]
		var g: Dictionary = ItemDB.get_gear(gid)
		_stock.append({
			"kind": "gear",
			"id": gid,
			"name": str(g.get("name", gid)),
			"desc": str(g.get("desc", "")),
			"price": BalanceConfig.SHOP_GEAR_PRICE,
			"sold": false,
		})

	# 1 Party Relic not yet owned
	var avail_relics: Array[String] = []
	for rid in ItemDB.get_all_relic_ids():
		if not _run_state.has_relic(rid):
			avail_relics.append(rid)
	if not avail_relics.is_empty():
		var rid: String = avail_relics[rng.randi() % avail_relics.size()]
		var r: Dictionary = ItemDB.get_relic(rid)
		_stock.append({
			"kind": "relic",
			"id": rid,
			"name": str(r.get("name", rid)),
			"desc": str(r.get("desc", "")),
			"price": BalanceConfig.SHOP_RELIC_PRICE,
			"sold": false,
		})

	# 1 Hero recruit if party < MAX_PARTY_SIZE
	if _run_state.party.size() < BalanceConfig.MAX_PARTY_SIZE:
		var owned: Array[String] = []
		for u in _run_state.party:
			owned.append(str(u["hero_id"]))
		var recruits: Array[String] = UnitDB.get_recruitable_hero_ids(owned)
		if not recruits.is_empty():
			var hid: String = recruits[rng.randi() % recruits.size()]
			var h: Dictionary = UnitDB.get_hero(hid)
			_stock.append({
				"kind": "recruit",
				"id": hid,
				"name": "Recruit: %s (%s)" % [str(h["name"]), str(h["role"])],
				"desc": "%s Joins with 3 starter Gambits!" % str(h["bio"]),
				"price": BalanceConfig.SHOP_RECRUIT_PRICE,
				"sold": false,
			})


func buy_stock_index(idx: int) -> bool:
	if _run_state == null or idx < 0 or idx >= _stock.size():
		return false
	var item: Dictionary = _stock[idx]
	if bool(item["sold"]):
		return false
	var price: int = int(item["price"])
	if _run_state.gold < price:
		return false
	match str(item["kind"]):
		"gambit":
			_run_state.add_gambit_chip(str(item["id"]), false)
		"gear":
			_run_state.gear_bag.append(str(item["id"]))
		"relic":
			_run_state.add_relic(str(item["id"]))
		"recruit":
			if _run_state.party.size() >= BalanceConfig.MAX_PARTY_SIZE:
				return false
			_run_state.recruit_unit(str(item["id"]), false)
	_run_state.gold -= price
	item["sold"] = true
	purchase_made.emit()
	_refresh_shop()
	return true


func _refresh_shop() -> void:
	if _run_state == null:
		return
	_gold_lbl.text = "Available Gold: %dG" % _run_state.gold
	UiTheme.style_accent_button(_buy_tab_btn, UiTheme.COL_SUPPORT if _tab == "buy" else Color(0.20, 0.24, 0.34))
	UiTheme.style_accent_button(_salvage_tab_btn, UiTheme.COL_COND if _tab == "salvage" else Color(0.20, 0.24, 0.34))

	for ch in _list_vbox.get_children():
		ch.queue_free()

	var narrow: bool = UiTheme.get_safe_vp_size(self).x < 520.0
	if _tab == "buy":
		for i in range(_stock.size()):
			var item: Dictionary = _stock[i]
			var is_sold: bool = bool(item["sold"])
			var price: int = int(item["price"])
			var kind: String = str(item["kind"])
			var border_col: Color = UiTheme.COL_RELIC if kind == "relic" else (UiTheme.COL_SUPPORT if kind == "recruit" else (UiTheme.COL_GOLD if kind == "gear" else UiTheme.category_color(str(item.get("category", "")))))

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, border_col, 8, 2))
			_list_vbox.add_child(card)

			var hb := BoxContainer.new()
			hb.vertical = narrow
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label("[%s] %s" % [kind.to_upper(), str(item["name"])], 14, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(item["desc"]), 12, UiTheme.COL_TEXT))
			hb.add_child(vb)

			var buy_btn := Button.new()
			buy_btn.name = "BuyStock_%d" % i
			buy_btn.text = "Sold" if is_sold else "Buy %dG" % price
			buy_btn.disabled = is_sold or _run_state.gold < price
			buy_btn.custom_minimum_size = Vector2(96, 36)
			UiTheme.style_accent_button(buy_btn, border_col)
			var cap_i: int = i
			buy_btn.pressed.connect(func():
				if not _scroll.was_recent_drag():
					buy_stock_index(cap_i)
			)
			hb.add_child(buy_btn)
	else:
		_list_vbox.add_child(UiTheme.make_wrap_label("Salvage spare Gambit chips for Gold (equipped chips show owner before selling):", 13, UiTheme.COL_MUTED))
		for chip in _run_state.gambit_bag:
			var inst_id: int = int(chip["inst_id"])
			var gid: String = str(chip["gambit_id"])
			var def: Dictionary = GambitDB.get_chip(gid)
			var refund: int = BalanceConfig.get_salvage_value(str(def.get("rarity", "common")), bool(chip["upgraded"]))
			var owner: Dictionary = _run_state.find_chip_owner(inst_id)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_DARK, UiTheme.BORDER_SLATE, 8, 1))
			_list_vbox.add_child(card)

			var hb := BoxContainer.new()
			hb.vertical = narrow
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)

			var tag: String = "Equipped (%s)" % str(owner["unit_name"]) if not owner.is_empty() else "In Bag"
			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label("%s [%s]" % [GambitDB.format_chip_label(gid, bool(chip["upgraded"])), tag], 13, UiTheme.COL_TEXT))
			vb.add_child(UiTheme.make_wrap_label(str(def.get("desc", "")), 12, UiTheme.COL_MUTED))
			hb.add_child(vb)

			var sell_btn := Button.new()
			sell_btn.name = "Salvage_%d" % inst_id
			sell_btn.text = "Sell +%dG" % refund
			sell_btn.custom_minimum_size = Vector2(102, 34)
			UiTheme.style_accent_button(sell_btn, UiTheme.COL_COND)
			var cap_inst: int = inst_id
			sell_btn.pressed.connect(func():
				if not _scroll.was_recent_drag():
					_run_state.salvage_chip(cap_inst)
					purchase_made.emit()
					_refresh_shop()
			)
			hb.add_child(sell_btn)
