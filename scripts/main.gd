class_name MainController
extends Node

## Root AutoGambit Coordinator: wires 3D Kenney Diorama, RunState,
## BattleSimulator, SfxBank, and Responsive Mobile/Desktop UI Screens.

enum GameScreen {
	TITLE,
	STARTER_DRAFT,
	MAP,
	BATTLE_PREP,
	BATTLE_LIVE,
	REWARD,
	SHOP,
	EVENT,
	CAMPFIRE,
	SUMMARY,
}

var current_screen: int = GameScreen.TITLE
var run_state: RunState = RunState.new()
var sim: BattleSimulator = null
var sfx: SfxBank = null
var arena: BattleArena3D = null

var ui_layer: CanvasLayer
var top_hud: TopHudBar
var title_overlay: TitleOverlay
var starter_modal: StarterDraftModal
var map_view: MapView
var battle_hud: BattleHud
var gambit_modal: GambitEditorModal
var reward_modal: RewardModal
var shop_modal: ShopModal
var event_modal: EventModal
var campfire_modal: CampfireModal
var summary_modal: RunSummaryModal

var _current_encounter: Dictionary = {}
var _current_node: Dictionary = {}
var _selected_prep_hero_uid: String = ""
var _battle_speed: float = 1.0
var _battle_paused: bool = false
var _review_mode: bool = false

var _active_touches: Dictionary = {}
var _touch_press_pos: Vector2 = Vector2.ZERO
var _touch_dragged: bool = false
var _touch_was_pinch: bool = false
var _last_touch_msec: int = 0
var _mouse_left_down: bool = false
var _mouse_pan_down: bool = false
var _mouse_press_pos: Vector2 = Vector2.ZERO
var _mouse_last_pos: Vector2 = Vector2.ZERO
var _mouse_dragged: bool = false


func _ready() -> void:
	_detect_review_mode()

	sfx = SfxBank.new()
	sfx.name = "SfxBank"
	add_child(sfx)

	arena = BattleArena3D.new()
	arena.name = "BattleArena3D"
	add_child(arena)
	arena.player_tile_tapped.connect(_on_arena_tile_tapped)
	arena.unit_tapped.connect(_on_arena_unit_tapped)

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	_build_ui_screens()

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()

	show_title()


func _detect_review_mode() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--review":
			_review_mode = true
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var search_str: String = str(JavaScriptBridge.eval("window.location.search", true))
		if search_str.contains("review=1"):
			_review_mode = true


func _build_ui_screens() -> void:
	map_view = MapView.new()
	map_view.name = "MapView"
	map_view.visible = false
	map_view.node_selected.connect(_on_map_node_selected)
	map_view.edit_gambits_requested.connect(func(): open_gambit_editor())
	ui_layer.add_child(map_view)

	battle_hud = BattleHud.new()
	battle_hud.name = "BattleHud"
	battle_hud.visible = false
	battle_hud.start_fight_requested.connect(_on_start_fight_requested)
	battle_hud.edit_gambits_requested.connect(func(): open_gambit_editor())
	battle_hud.speed_toggled.connect(func(spd: float): _battle_speed = spd)
	battle_hud.pause_toggled.connect(func(p: bool): _battle_paused = p)
	battle_hud.camera_zoom_requested.connect(func(mult: float): arena.zoom_by_factor(mult))
	battle_hud.camera_reset_requested.connect(func(): arena.reset_camera())
	ui_layer.add_child(battle_hud)

	# Keep TopHudBar above MapView and BattleHud for rendering & pointer input, below modals
	top_hud = TopHudBar.new()
	top_hud.name = "TopHudBar"
	top_hud.visible = false
	top_hud.open_gambits_requested.connect(func(): open_gambit_editor())
	top_hud.toggle_audio_requested.connect(func():
		sfx.set_muted(not sfx.muted)
		_refresh_top_hud()
	)
	top_hud.bar_height_changed.connect(func(_h: float): _sync_offsets())
	ui_layer.add_child(top_hud)

	title_overlay = TitleOverlay.new()
	title_overlay.name = "TitleOverlay"
	title_overlay.start_run_requested.connect(_on_start_run_requested)
	ui_layer.add_child(title_overlay)

	starter_modal = StarterDraftModal.new()
	starter_modal.name = "StarterDraftModal"
	starter_modal.visible = false
	starter_modal.kit_selected.connect(_on_starter_kit_selected)
	ui_layer.add_child(starter_modal)

	gambit_modal = GambitEditorModal.new()
	gambit_modal.name = "GambitEditorModal"
	gambit_modal.visible = false
	gambit_modal.loadout_changed.connect(func():
		sfx.play("card_equip")
		_refresh_top_hud()
		if current_screen == GameScreen.BATTLE_PREP:
			_refresh_prep_visuals()
	)
	ui_layer.add_child(gambit_modal)

	reward_modal = RewardModal.new()
	reward_modal.name = "RewardModal"
	reward_modal.visible = false
	reward_modal.reward_finished.connect(_on_node_completed_to_map)
	ui_layer.add_child(reward_modal)

	shop_modal = ShopModal.new()
	shop_modal.name = "ShopModal"
	shop_modal.visible = false
	shop_modal.purchase_made.connect(func():
		sfx.play("coin")
		_refresh_top_hud()
	)
	shop_modal.shop_closed.connect(_on_node_completed_to_map)
	ui_layer.add_child(shop_modal)

	event_modal = EventModal.new()
	event_modal.name = "EventModal"
	event_modal.visible = false
	event_modal.event_completed.connect(func():
		sfx.play("card_equip")
		_refresh_top_hud()
		_on_node_completed_to_map()
	)
	ui_layer.add_child(event_modal)

	campfire_modal = CampfireModal.new()
	campfire_modal.name = "CampfireModal"
	campfire_modal.visible = false
	campfire_modal.campfire_finished.connect(func():
		sfx.play("heal")
		_refresh_top_hud()
		_on_node_completed_to_map()
	)
	ui_layer.add_child(campfire_modal)

	summary_modal = RunSummaryModal.new()
	summary_modal.name = "RunSummaryModal"
	summary_modal.visible = false
	summary_modal.new_run_requested.connect(func(): _on_start_run_requested(0))
	summary_modal.endless_act_requested.connect(_on_enter_endless_act)
	ui_layer.add_child(summary_modal)


func _on_viewport_resized() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	# Never mutate root content_scale_factor when running inside an embedded SubViewport test harness
	if get_viewport() == get_tree().root:
		var tree_root := get_tree().root
		var win_sz: Vector2i = DisplayServer.window_get_size()
		if win_sz.x <= 10 or win_sz.y <= 10:
			win_sz = tree_root.size
		var dpr: float = maxf(1.0, float(DisplayServer.screen_get_scale()))
		var css_w: float = float(win_sz.x) / dpr
		var css_h: float = float(win_sz.y) / dpr
		if css_w < 640.0 and css_h > css_w:
			var target_scale: float = clampf(1280.0 / maxf(440.0, css_w * 1.15), 1.5, 2.75)
			if absf(tree_root.content_scale_factor - target_scale) > 0.05:
				tree_root.content_scale_factor = target_scale
		elif css_h < 520.0 and css_w > css_h:
			if absf(tree_root.content_scale_factor - 1.35) > 0.05:
				tree_root.content_scale_factor = 1.35
		else:
			if absf(tree_root.content_scale_factor - 1.0) > 0.05:
				tree_root.content_scale_factor = 1.0
	var sz: Vector2 = vp.get_visible_rect().size
	if arena != null:
		arena.update_camera_for_viewport(sz)
	_sync_offsets()
	call_deferred("_sync_offsets")


func _sync_offsets() -> void:
	if top_hud == null:
		return
	var bar_h: float = top_hud.get_bar_height() if top_hud.visible else 8.0
	if map_view != null:
		map_view.set_top_offset(bar_h)
	if battle_hud != null:
		battle_hud.set_top_offset(bar_h)


func _clear_camera_gestures() -> void:
	_active_touches.clear()
	_touch_dragged = false
	_touch_was_pinch = false
	_mouse_left_down = false
	_mouse_pan_down = false
	_mouse_dragged = false


func _hide_all_screens() -> void:
	_clear_camera_gestures()
	title_overlay.visible = false
	starter_modal.visible = false
	map_view.visible = false
	battle_hud.visible = false
	gambit_modal.visible = false
	reward_modal.visible = false
	shop_modal.visible = false
	event_modal.visible = false
	campfire_modal.visible = false
	summary_modal.visible = false


func show_title() -> void:
	current_screen = GameScreen.TITLE
	_hide_all_screens()
	top_hud.visible = false
	title_overlay.visible = true
	if arena != null:
		arena.reset_camera(true)
	arena.populate_diorama_showcase()


func _on_start_run_requested(seed_val: int) -> void:
	sfx.play("gambit_click")
	run_state.create_new_run(seed_val)
	current_screen = GameScreen.STARTER_DRAFT
	_hide_all_screens()
	top_hud.visible = true
	_refresh_top_hud()
	starter_modal.visible = true
	arena.populate_diorama_showcase()


func _on_starter_kit_selected(kit_id: String) -> void:
	sfx.play("card_equip")
	run_state.apply_starter_kit(kit_id)
	starter_modal.visible = false
	show_map()


func show_map() -> void:
	current_screen = GameScreen.MAP
	_hide_all_screens()
	top_hud.visible = true
	map_view.visible = true
	map_view.render_map(run_state)
	_refresh_top_hud()
	_sync_offsets()
	call_deferred("_sync_offsets")


func open_gambit_editor(focus_uid: String = "", tab_name: String = "gambits") -> void:
	if current_screen == GameScreen.BATTLE_LIVE or current_screen == GameScreen.TITLE:
		return
	sfx.play("gambit_click")
	gambit_modal.open_for_run(run_state, focus_uid, tab_name)


func _on_map_node_selected(node_id: String) -> void:
	var selectable: Array[String] = run_state.get_selectable_node_ids()
	if not selectable.has(node_id):
		return
	var node: Dictionary = run_state.get_node_by_id(node_id)
	if node.is_empty():
		return
	sfx.play("gambit_click")
	_current_node = node
	run_state.current_node_id = node_id
	run_state.floor_index = int(node["floor"])

	var n_type: String = str(node["type"])
	match n_type:
		"battle", "elite", "boss":
			_enter_battle_prep(n_type)
		"shop":
			current_screen = GameScreen.SHOP
			_hide_all_screens()
			top_hud.visible = true
			_refresh_top_hud()
			shop_modal.open_shop(run_state)
		"event":
			current_screen = GameScreen.EVENT
			_hide_all_screens()
			top_hud.visible = true
			_refresh_top_hud()
			var ev: Dictionary = EventDB.get_random_event(run_state.rng, run_state.used_event_ids)
			run_state.used_event_ids.append(str(ev["id"]))
			event_modal.open_event(run_state, ev)
		"campfire":
			current_screen = GameScreen.CAMPFIRE
			_hide_all_screens()
			top_hud.visible = true
			_refresh_top_hud()
			campfire_modal.open_campfire(run_state)
		"chest":
			_open_chest_reward()


func _open_chest_reward() -> void:
	current_screen = GameScreen.REWARD
	_hide_all_screens()
	top_hud.visible = true
	var gold_gain: int = BalanceConfig.CHEST_GOLD_BASE + run_state.floor_index * 4
	run_state.gold += gold_gain

	var bonus_relic: String = ""
	var avail_relics: Array[String] = []
	for rid in ItemDB.get_all_relic_ids():
		if not run_state.has_relic(rid):
			avail_relics.append(rid)
	if not avail_relics.is_empty():
		bonus_relic = avail_relics[run_state.rng.randi() % avail_relics.size()]
		run_state.add_relic(bonus_relic)

	var gp: Array[String] = ItemDB.get_all_gear_ids()
	var bonus_gear: String = gp[run_state.rng.randi() % gp.size()]
	run_state.gear_bag.append(bonus_gear)

	var offers: Array[String] = _roll_gambit_offers(true)
	sfx.play("coin")
	_refresh_top_hud()
	reward_modal.open_rewards(run_state, gold_gain, bonus_gear, bonus_relic, offers, "Treasure Vault")


func _enter_battle_prep(node_type: String) -> void:
	current_screen = GameScreen.BATTLE_PREP
	_hide_all_screens()
	top_hud.visible = true
	battle_hud.visible = true
	if arena != null:
		arena.reset_camera(true)
	_current_encounter = EncounterDB.build_encounter(run_state.floor_index, node_type, run_state.act_number, run_state.rng)
	_selected_prep_hero_uid = str(run_state.party[0]["uid"]) if not run_state.party.is_empty() else ""
	_refresh_prep_visuals()
	_refresh_top_hud()
	_sync_offsets()
	call_deferred("_sync_offsets")


func _refresh_prep_visuals() -> void:
	var combined: Array[Dictionary] = []
	for u in run_state.party:
		if int(u["hp"]) <= 0:
			continue
		var eff: Dictionary = run_state.get_effective_stats(u)
		var copy: Dictionary = u.duplicate(true)
		copy["team"] = "player"
		copy["max_hp"] = eff["max_hp"]
		combined.append(copy)
	for e in _current_encounter.get("enemies", []):
		var ec: Dictionary = e.duplicate(true)
		ec["team"] = "enemy"
		combined.append(ec)

	arena.spawn_units(combined)
	arena.set_prep_mode(true, _selected_prep_hero_uid)
	battle_hud.begin_prep(str(_current_encounter.get("title", "Battle")), combined)
	battle_hud.sync_prep_positions(run_state.party, arena)


func _on_arena_unit_tapped(uid: String, team: String) -> void:
	if gambit_modal.visible:
		return
	if team == "player" and current_screen == GameScreen.BATTLE_PREP:
		_selected_prep_hero_uid = uid
		arena.set_prep_mode(true, _selected_prep_hero_uid)
		sfx.play("gambit_click")
	elif team == "enemy" and (current_screen == GameScreen.BATTLE_PREP or current_screen == GameScreen.BATTLE_LIVE):
		sfx.play("gambit_click")
		if current_screen == GameScreen.BATTLE_LIVE and sim != null:
			battle_hud.show_unit_inspector(sim.get_unit(uid))
		else:
			for e in _current_encounter.get("enemies", []):
				if str(e["uid"]) == uid:
					battle_hud.show_unit_inspector(e)
					break


func _on_arena_tile_tapped(grid_pos: Vector2i) -> void:
	if current_screen != GameScreen.BATTLE_PREP or _selected_prep_hero_uid == "" or gambit_modal.visible:
		return
	if run_state.move_hero_tile(_selected_prep_hero_uid, grid_pos):
		sfx.play("gambit_click")
		arena.update_hero_positions(run_state.party)
		battle_hud.sync_prep_positions(run_state.party, arena)


func _on_start_fight_requested() -> void:
	if current_screen != GameScreen.BATTLE_PREP:
		return
	current_screen = GameScreen.BATTLE_LIVE
	_battle_speed = 1.0
	_battle_paused = false
	arena.set_prep_mode(false, "")
	_refresh_top_hud()

	sim = BattleSimulator.new()
	sim.setup_from_run(run_state, _current_encounter)
	_connect_sim_signals(sim)
	arena.spawn_units(sim.units)
	battle_hud.begin_live(str(_current_encounter.get("title", "Battle")), sim.units)
	battle_hud.sync_from_sim(sim, arena)


func _connect_sim_signals(b_sim: BattleSimulator) -> void:
	b_sim.gambit_triggered.connect(func(_actor_uid: String, _target_uid: String, _row_idx: int, rule_txt: String, _matched: bool):
		battle_hud.add_feed_line(rule_txt)
	)
	b_sim.action_executed.connect(func(actor_uid: String, target_uid: String, action_id: String, extra: Array):
		arena.spawn_action_vfx(actor_uid, target_uid, action_id, extra)
		var a_def: Dictionary = GambitDB.get_chip(action_id)
		var deliv: String = str(a_def.get("delivery", "melee"))
		var kind: String = str(a_def.get("kind", "damage"))
		if kind == "heal":
			sfx.play("heal")
		elif kind in ["shield", "buff", "surge"]:
			sfx.play("shield")
		elif deliv == "ranged":
			sfx.play("magic" if str(a_def.get("stat", "atk")) == "mnd" else "bow")
		else:
			sfx.play("sword")
	)
	b_sim.damage_dealt.connect(func(target_uid: String, amount: float, is_dot: bool, _src: String, col: Color):
		var vis: UnitVisual3D = arena.get_visual(target_uid)
		if vis != null:
			if not is_dot:
				vis.play_hit_flash()
			battle_hud.spawn_world_popup(vis.get_center_world_pos() + Vector3(0, 0.35, 0), arena.camera, "-%d" % int(round(amount)), col)
	)
	b_sim.heal_applied.connect(func(target_uid: String, amount: float, _src: String):
		var vis: UnitVisual3D = arena.get_visual(target_uid)
		if vis != null:
			battle_hud.spawn_world_popup(vis.get_center_world_pos() + Vector3(0, 0.45, 0), arena.camera, "+%d" % int(round(amount)), Color(0.45, 0.98, 0.56))
	)
	b_sim.shield_applied.connect(func(target_uid: String, amount: float, _src: String):
		var vis: UnitVisual3D = arena.get_visual(target_uid)
		if vis != null:
			vis.set_shield_visible(true)
			battle_hud.spawn_world_popup(vis.get_center_world_pos() + Vector3(0, 0.45, 0), arena.camera, "+%d SH" % int(round(amount)), Color(0.42, 0.85, 1.0))
	)
	b_sim.status_changed.connect(func(target_uid: String, st_name: String, val: float):
		if st_name == "shield":
			var vis: UnitVisual3D = arena.get_visual(target_uid)
			if vis != null:
				vis.set_shield_visible(val > 1.0)
	)
	b_sim.charge_started.connect(func(actor_uid: String, action_id: String, dur: float, _t_uid: String):
		var vis: UnitVisual3D = arena.get_visual(actor_uid)
		if vis != null:
			vis.set_charging(true)
		battle_hud.add_feed_line("WARNING: %s charging %s (%.1fs)!" % [str(b_sim.get_unit(actor_uid).get("name", "Enemy")), str(GambitDB.get_chip(action_id).get("short", action_id)), dur])
	)
	b_sim.charge_interrupted.connect(func(actor_uid: String, by_uid: String):
		var vis: UnitVisual3D = arena.get_visual(actor_uid)
		if vis != null:
			vis.set_charging(false)
			battle_hud.spawn_world_popup(vis.get_center_world_pos() + Vector3(0, 0.65, 0), arena.camera, "INTERRUPTED!", Color(1.0, 0.88, 0.25))
		arena.spawn_interrupt_vfx(actor_uid)
		sfx.play("interrupt")
		battle_hud.add_feed_line("%s INTERRUPTED enemy Charge!" % str(b_sim.get_unit(by_uid).get("name", "Hero")))
	)
	b_sim.unit_died.connect(func(uid: String, _team: String):
		var vis: UnitVisual3D = arena.get_visual(uid)
		if vis != null:
			vis.play_death()
		sfx.play("hit")
	)
	b_sim.battle_ended.connect(_on_battle_ended)


func _process(delta: float) -> void:
	if current_screen == GameScreen.BATTLE_PREP and battle_hud.visible:
		battle_hud.sync_prep_positions(run_state.party, arena)
	elif current_screen == GameScreen.BATTLE_LIVE and sim != null:
		if not _battle_paused and not sim.is_finished:
			sim.step(delta * _battle_speed)
		for u in sim.units:
			var vis: UnitVisual3D = arena.get_visual(str(u["uid"]))
			if vis != null:
				vis.set_charging(float(u.get("charging_sec", 0.0)) > 0.0)
				vis.set_shield_visible(float(u.get("shield", 0.0)) > 1.0)
		battle_hud.sync_from_sim(sim, arena)


func _on_battle_ended(won: bool, summary: Dictionary) -> void:
	# Persist surviving HP back to RunState
	for u in run_state.party:
		var sim_u: Dictionary = sim.get_unit(str(u["uid"]))
		if not sim_u.is_empty():
			var hp_left: int = int(round(float(sim_u["hp"])))
			u["hp"] = maxi(1, hp_left) if won and hp_left <= 0 else hp_left

	var n_type: String = str(_current_encounter.get("node_type", "battle"))
	var is_elite: bool = n_type == "elite"
	var is_boss: bool = n_type == "boss"

	if not won:
		sfx.play("defeat")
		current_screen = GameScreen.SUMMARY
		battle_hud.visible = false
		summary_modal.open_summary(run_state, false)
		return

	sfx.play("victory")
	run_state.record_battle_telemetry(summary, is_elite, is_boss)
	if run_state.has_relic("relic_mending_lantern"):
		run_state.heal_party(float(ItemDB.get_relic("relic_mending_lantern").get("post_battle_heal_pct", 0.16)))

	if is_boss:
		current_screen = GameScreen.SUMMARY
		battle_hud.visible = false
		summary_modal.open_summary(run_state, true)
		return

	var base_gold: int = BalanceConfig.get_battle_gold(run_state.floor_index, is_elite)
	if run_state.has_relic("relic_scavenger_pouch"):
		base_gold = int(round(float(base_gold) * (1.0 + float(ItemDB.get_relic("relic_scavenger_pouch").get("gold_bonus_pct", 0.30)))))
	run_state.gold += base_gold

	var bonus_gear: String = ""
	var bonus_relic: String = ""
	if is_elite or run_state.rng.randf() < 0.35:
		var gp: Array[String] = ItemDB.get_all_gear_ids()
		bonus_gear = gp[run_state.rng.randi() % gp.size()]
		run_state.gear_bag.append(bonus_gear)
	if is_elite:
		var avail_r: Array[String] = []
		for rid in ItemDB.get_all_relic_ids():
			if not run_state.has_relic(rid):
				avail_r.append(rid)
		if not avail_r.is_empty():
			bonus_relic = avail_r[run_state.rng.randi() % avail_r.size()]
			run_state.add_relic(bonus_relic)

	var offers: Array[String] = _roll_gambit_offers(is_elite)
	current_screen = GameScreen.REWARD
	battle_hud.visible = false
	_refresh_top_hud()
	reward_modal.open_rewards(run_state, base_gold, bonus_gear, bonus_relic, offers)


func _roll_gambit_offers(high_rarity: bool) -> Array[String]:
	var rng: RandomNumberGenerator = run_state.rng
	var offers: Array[String] = []
	var cats: Array[String] = ["action", "condition", "target"]
	for cat in cats:
		var rarity_want: String = ""
		if high_rarity:
			rarity_want = "epic" if (cat == "action" and rng.randf() < 0.45) else "rare"
		var pool: Array[String] = GambitDB.get_obtainable_ids(cat, rarity_want)
		if pool.is_empty():
			pool = GambitDB.get_obtainable_ids(cat)
		offers.append(pool[rng.randi() % pool.size()])
	return offers


func _on_node_completed_to_map() -> void:
	if run_state.current_node_id != "" and not run_state.cleared_node_ids.has(run_state.current_node_id):
		run_state.cleared_node_ids.append(run_state.current_node_id)
	show_map()


func _on_enter_endless_act() -> void:
	run_state.advance_to_next_act()
	show_map()


func _refresh_top_hud() -> void:
	var can_edit: bool = current_screen in [GameScreen.MAP, GameScreen.BATTLE_PREP, GameScreen.REWARD, GameScreen.SHOP, GameScreen.EVENT, GameScreen.CAMPFIRE]
	top_hud.refresh(run_state, can_edit, sfx.muted)


func _unhandled_input(event: InputEvent) -> void:
	if _review_mode and event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_F6 and current_screen == GameScreen.BATTLE_LIVE and sim != null and not sim.is_finished:
			for u in sim.units:
				if str(u["team"]) == "enemy":
					u["hp"] = 0.0
			sim.step(0.05)
			return
		elif kc == KEY_F7:
			run_state.gold += 120
			run_state.add_gambit_chip("a_detonate", true)
			run_state.add_gambit_chip("a_interrupt_bash", false)
			_refresh_top_hud()
			return
		elif kc == KEY_F8:
			run_state.floor_index = 10
			_enter_battle_prep("boss")
			return
		elif kc == KEY_F9:
			current_screen = GameScreen.SUMMARY
			_hide_all_screens()
			summary_modal.open_summary(run_state, true)
			return

	if current_screen != GameScreen.BATTLE_PREP and current_screen != GameScreen.BATTLE_LIVE:
		return
	if gambit_modal.visible or battle_hud.is_inspector_open():
		return

	if event is InputEventScreenTouch:
		_last_touch_msec = Time.get_ticks_msec()
		var st := event as InputEventScreenTouch
		if st.pressed:
			_active_touches[st.index] = st.position
			if _active_touches.size() == 1:
				_touch_press_pos = st.position
				_touch_dragged = false
				_touch_was_pinch = false
			else:
				_touch_was_pinch = true
				_touch_dragged = true
		else:
			var release_pos: Vector2 = st.position
			_active_touches.erase(st.index)
			if _active_touches.is_empty() and not _touch_dragged and not _touch_was_pinch:
				arena.handle_screen_tap(release_pos)

	elif event is InputEventScreenDrag:
		_last_touch_msec = Time.get_ticks_msec()
		var sd := event as InputEventScreenDrag
		if not _active_touches.has(sd.index):
			_active_touches[sd.index] = sd.position
		if _active_touches.size() == 1:
			var prev: Vector2 = _active_touches[sd.index]
			_active_touches[sd.index] = sd.position
			if not _touch_dragged and sd.position.distance_to(_touch_press_pos) >= 12.0:
				_touch_dragged = true
			if _touch_dragged:
				arena.pan_by_screen_delta(sd.position - prev)
		elif _active_touches.size() >= 2:
			_touch_was_pinch = true
			_touch_dragged = true
			var keys: Array = _active_touches.keys()
			var k0 = keys[0]
			var k1 = keys[1]
			var old_p0: Vector2 = _active_touches[k0]
			var old_p1: Vector2 = _active_touches[k1]
			var old_mid: Vector2 = (old_p0 + old_p1) * 0.5
			var old_dist: float = old_p0.distance_to(old_p1)
			_active_touches[sd.index] = sd.position
			var new_p0: Vector2 = _active_touches[k0]
			var new_p1: Vector2 = _active_touches[k1]
			var new_mid: Vector2 = (new_p0 + new_p1) * 0.5
			var new_dist: float = new_p0.distance_to(new_p1)
			if old_dist > 8.0 and new_dist > 8.0:
				arena.zoom_by_factor(clampf(old_dist / new_dist, 0.75, 1.35))
			arena.pan_by_screen_delta(new_mid - old_mid)

	elif event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		arena.zoom_by_factor(1.0 / clampf(mg.factor, 0.65, 1.5))

	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		arena.pan_by_screen_delta(-pg.delta * 20.0)

	elif event is InputEventMouseButton:
		if not _active_touches.is_empty() or (Time.get_ticks_msec() - _last_touch_msec) < 350:
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			arena.zoom_by_factor(0.88)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			arena.zoom_by_factor(1.13)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_mouse_left_down = true
				_mouse_press_pos = mb.position
				_mouse_last_pos = mb.position
				_mouse_dragged = false
			else:
				if _mouse_left_down and not _mouse_dragged:
					arena.handle_screen_tap(mb.position)
				_mouse_left_down = false
				_mouse_dragged = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mouse_pan_down = mb.pressed
			if mb.pressed:
				_mouse_last_pos = mb.position

	elif event is InputEventMouseMotion:
		if not _active_touches.is_empty() or (Time.get_ticks_msec() - _last_touch_msec) < 350:
			return
		var mm := event as InputEventMouseMotion
		if _mouse_pan_down:
			arena.pan_by_screen_delta(mm.position - _mouse_last_pos)
			_mouse_last_pos = mm.position
		elif _mouse_left_down:
			if not _mouse_dragged and mm.position.distance_to(_mouse_press_pos) >= 12.0:
				_mouse_dragged = true
			if _mouse_dragged:
				arena.pan_by_screen_delta(mm.position - _mouse_last_pos)
			_mouse_last_pos = mm.position

	elif event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			var kcode: Key = kev.keycode
			if kcode == KEY_EQUAL or kcode == KEY_KP_ADD:
				arena.zoom_by_factor(0.86)
			elif kcode == KEY_MINUS or kcode == KEY_KP_SUBTRACT:
				arena.zoom_by_factor(1.16)
			elif kcode == KEY_R or kcode == KEY_0 or kcode == KEY_KP_0:
				arena.reset_camera()
