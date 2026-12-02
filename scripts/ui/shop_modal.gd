class_name ShopModal
extends ResponsiveModal

## Outfitter Shop: Buy structured Gambit Cards, Gear, Relics, Recruits + Salvage Tab.

signal shop_closed
signal purchase_made

var _run_state: RunState = null
var _tab: String = "buy"
var _stock: Array[Dictionary] = []

var _gold_holder: HBoxContainer
var _top_hb: BoxContainer
var _buy_tab_btn: Button
var _salvage_tab_btn: Button
var _scroll: TouchScrollContainer
var _list_vbox: VBoxContainer
var _leave_btn: Button
var _inspect_modal: ResponsiveModal
var _inspect_rtl: RichTextLabel
var _last_narrow_mode: bool = false
var _has_mode: bool = false
var _in_refresh: bool = false


func _init() -> void:
	super._init("Catacomb Outfitter", Vector2(840, 590), false)
	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	get_body_holder().add_child(root_vb)

	_top_hb = BoxContainer.new()
	_top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(_top_hb)

	_gold_holder = HBoxContainer.new()
	_gold_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_hb.add_child(_gold_holder)

	var tabs_hb := HBoxContainer.new()
	tabs_hb.add_theme_constant_override("separation", 6)
	_top_hb.add_child(tabs_hb)

	_buy_tab_btn = Button.new()
	_buy_tab_btn.name = "ShopBuyTab"
	_buy_tab_btn.text = "Buy Stock"
	_buy_tab_btn.icon = UiTheme.get_kenney_icon("shop")
	_buy_tab_btn.expand_icon = true
	_buy_tab_btn.custom_minimum_size = Vector2(106, 34)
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
	_leave_btn.text = "Leave Outfitter"
	_leave_btn.custom_minimum_size = Vector2(160, 38)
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
	var narrow: bool = vp_size.x < 520.0
	if visible and _run_state != null and (not _has_mode or narrow != _last_narrow_mode):
		_has_mode = true
		_last_narrow_mode = narrow
		_refresh_shop()


func get_stock() -> Array[Dictionary]:
	return _stock


func _generate_stock() -> void:
	_stock.clear()
	if _run_state == null:
		return
	var rng: RandomNumberGenerator = _run_state.rng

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
				"desc": "%s Joins with 3 starter Gambits." % str(h["bio"]),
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
	if _run_state == null or _in_refresh:
		return
	_in_refresh = true
	for ch in _gold_holder.get_children():
		ch.queue_free()
	_gold_holder.add_child(RpgWidgets.build_hud_resource_badge("gold", "%d Gold" % _run_state.gold, UiTheme.COL_GOLD, "Available Gold"))

	UiTheme.style_accent_button(_buy_tab_btn, UiTheme.COL_SUPPORT if _tab == "buy" else Color(0.20, 0.24, 0.34))
	UiTheme.style_accent_button(_salvage_tab_btn, UiTheme.COL_COND if _tab == "salvage" else Color(0.20, 0.24, 0.34))

	for ch in _list_vbox.get_children():
		ch.queue_free()

	var ref_stats: Dictionary = {}
	if not _run_state.party.is_empty():
		ref_stats = _run_state.get_effective_stats(_run_state.party[0])

	var narrow: bool = UiTheme.get_safe_vp_size(self).x < 520.0
	if _tab == "buy":
		for i in range(_stock.size()):
			var item: Dictionary = _stock[i]
			var is_sold: bool = bool(item["sold"])
			var price: int = int(item["price"])
			var kind: String = str(item["kind"])
			var border_col: Color = UiTheme.COL_RELIC if kind == "relic" else (UiTheme.COL_SUPPORT if kind == "recruit" else (UiTheme.COL_GOLD if kind == "gear" else UiTheme.category_color(str(item.get("category", "")))))

			var buy_btn := Button.new()
			buy_btn.name = "BuyStock_%d" % i
			buy_btn.text = "Sold" if is_sold else "%dG" % price
			buy_btn.disabled = is_sold or _run_state.gold < price
			buy_btn.custom_minimum_size = Vector2(88, 36)
			UiTheme.style_accent_button(buy_btn, border_col)
			var cap_i: int = i
			buy_btn.pressed.connect(func():
				if not _scroll.was_recent_drag():
					buy_stock_index(cap_i)
			)

			if kind == "gambit":
				var cap_gid: String = str(item["id"])
				_list_vbox.add_child(RpgWidgets.build_gambit_card(
					cap_gid, false, ref_stats, buy_btn, "",
					func(): _show_inspect(cap_gid, false, ref_stats),
					narrow
				))
				continue

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", UiTheme.make_card_skin_style(border_col, 10, 8))
			_list_vbox.add_child(card)

			var hb := BoxContainer.new()
			hb.vertical = narrow
			hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_theme_constant_override("separation", 8)
			card.add_child(hb)

			if kind == "recruit":
				var p_tex: Texture2D = UiTheme._load_tex(UnitDB.get_hero_portrait_path(str(item["id"])))
				if p_tex != null:
					var p_box := Control.new()
					p_box.custom_minimum_size = Vector2(44, 44)
					p_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					var p_tr := TextureRect.new()
					p_tr.texture = p_tex
					p_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					p_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					p_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
					p_box.add_child(p_tr)
					var pf := UiTheme._load_tex(UiTheme.TEX_PORTRAIT_ACTIVE)
					if pf != null:
						var np := NinePatchRect.new()
						np.texture = pf
						np.patch_margin_left = 8
						np.patch_margin_right = 8
						np.patch_margin_top = 8
						np.patch_margin_bottom = 8
						np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
						p_box.add_child(np)
					hb.add_child(p_box)
			else:
				var icon_key: String = "relic" if kind == "relic" else "gear"
				var ic := TextureRect.new()
				ic.texture = UiTheme.get_kenney_icon(icon_key)
				ic.custom_minimum_size = Vector2(24, 24)
				ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				hb.add_child(ic)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_child(UiTheme.make_wrap_label("[%s] %s" % [kind.to_upper(), str(item["name"])], 14, UiTheme.COL_GOLD))
			vb.add_child(UiTheme.make_wrap_label(str(item["desc"]), 12, UiTheme.COL_TEXT))
			hb.add_child(vb)
			hb.add_child(buy_btn)
	else:
		_list_vbox.add_child(UiTheme.make_wrap_label("Salvage spare Gambit chips for Gold:", 13, UiTheme.COL_MUTED))
		for chip in _run_state.gambit_bag:
			var inst_id: int = int(chip["inst_id"])
			var gid: String = str(chip["gambit_id"])
			var upg: bool = bool(chip["upgraded"])
			var def: Dictionary = GambitDB.get_chip(gid)
			var refund: int = BalanceConfig.get_salvage_value(str(def.get("rarity", "common")), upg)
			var owner: Dictionary = _run_state.find_chip_owner(inst_id)
			var tag: String = "On %s" % str(owner["unit_name"]) if not owner.is_empty() else "In Bag"

			var sell_btn := Button.new()
			sell_btn.name = "Salvage_%d" % inst_id
			sell_btn.text = "+%dG" % refund
			sell_btn.custom_minimum_size = Vector2(88, 34)
			UiTheme.style_accent_button(sell_btn, UiTheme.COL_COND)
			var cap_inst: int = inst_id
			sell_btn.pressed.connect(func():
				if not _scroll.was_recent_drag():
					_run_state.salvage_chip(cap_inst)
					purchase_made.emit()
					_refresh_shop()
			)
			var cap_gid2: String = gid
			var cap_upg2: bool = upg
			_list_vbox.add_child(RpgWidgets.build_gambit_card(
				gid, upg, ref_stats, sell_btn, tag,
				func(): _show_inspect(cap_gid2, cap_upg2, ref_stats),
				narrow
			))
	_in_refresh = false


func _show_inspect(gid: String, upg: bool, stats: Dictionary) -> void:
	if _inspect_modal == null:
		_inspect_modal = RpgWidgets.create_inspect_modal(self)
		var sc := TouchScrollContainer.new()
		_inspect_modal.get_body_holder().add_child(sc)
		_inspect_rtl = UiTheme.make_rich_desc("", 14)
		sc.add_child(_inspect_rtl)
	_inspect_modal.set_modal_title(GambitDB.format_chip_label(gid, upg) + " — Details")
	_inspect_rtl.text = "%s\n\n[color=%s]%s[/color]" % [
		GambitFormatter.format_chip_bbcode(gid, upg, stats),
		GambitFormatter.HEX_MUTED,
		GambitFormatter.format_chip_tooltip(gid, upg, stats)
	]
	_inspect_modal.visible = true
