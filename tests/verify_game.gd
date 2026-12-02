extends SceneTree

## Tier 1 Automated Functional & State-Machine Verification Gate (verify_game).

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append("FAIL: " + msg)
		printerr("  [FAIL] " + msg)
	else:
		print("  [PASS] " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Tier 1: AutoGambit Functional Verification ===")

	# 1. Verify Main Scene Boot & Kenney 3D GLB Asset Loading
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	_assert(main_packed != null, "Main scene loads cleanly")
	var main_inst := main_packed.instantiate() as MainController
	root.add_child(main_inst)
	await process_frame
	await process_frame
	_assert(main_inst != null and main_inst.arena != null and main_inst.sfx != null, "MainController, BattleArena3D, and SfxBank instantiated cleanly")

	var missing_glbs: Array[String] = []
	for p in KenneyModelLibrary.get_all_manifest_paths():
		var ps: PackedScene = KenneyModelLibrary.load_packed(p)
		if ps == null:
			missing_glbs.append(p)
	_assert(missing_glbs.is_empty(), "All %d Kenney 3D GLB models load as PackedScene (missing=%s)" % [KenneyModelLibrary.get_all_manifest_paths().size(), str(missing_glbs)])

	var missing_ui: Array[String] = []
	for p in UiTheme.get_all_ui_asset_paths():
		var tex: Resource = load(p)
		if not (tex is Texture2D):
			missing_ui.append(p)
	_assert(missing_ui.is_empty(), "All %d stylized SVG, backdrop & Kenney 2D UI textures load as Texture2D (missing=%s)" % [UiTheme.get_all_ui_asset_paths().size(), str(missing_ui)])

	var missing_portraits: Array[String] = []
	for p in UnitDB.get_all_portrait_paths():
		var tex: Resource = load(p)
		if not (tex is Texture2D):
			missing_portraits.append(p)
	_assert(missing_portraits.size() == 0 and UnitDB.get_all_portrait_paths().size() == 7, "All 7 Hero Portrait PNGs load cleanly (missing=%s)" % str(missing_portraits))

	var missing_fonts: Array[String] = []
	for fp in UiTheme.get_all_font_paths():
		var f: Resource = load(fp)
		if not (f is Font):
			missing_fonts.append(fp)
	_assert(missing_fonts.is_empty(), "All %d bundled OFL fantasy fonts load cleanly (missing=%s)" % [UiTheme.get_all_font_paths().size(), str(missing_fonts)])

	# Verify uniform Slay-the-Spire Gambit formatting, FF12 natural phrasing & scaling tooltips
	var sample_stats: Dictionary = {"atk": 20, "mnd": 18, "def": 6, "spd": 32, "support_mult": 0.0}
	var fmt_ok: bool = true
	for cat in ["target", "condition", "action"]:
		for gid in GambitDB.get_obtainable_ids(cat):
			var bb: String = GambitFormatter.format_chip_bbcode(gid, false, sample_stats)
			var tip: String = GambitFormatter.format_chip_tooltip(gid, false, sample_stats)
			var ff: String = GambitDB.get_ff_label(gid, false)
			if bb.is_empty() or tip.is_empty() or ff.is_empty() or bb.contains("{VAL}") or bb.contains("{DET}"):
				fmt_ok = false
			if ff.contains("_") or ff.contains("()"):
				fmt_ok = false
			if cat == "action":
				var kind: String = str(GambitDB.get_chip(gid).get("kind", ""))
				if not (kind in ["buff", "surge"]) and not bb.contains("[color="):
					fmt_ok = false
				if not (kind in ["buff", "surge"]) and not tip.contains("Scaling:"):
					fmt_ok = false
	var eff_valid: String = GambitFormatter.format_row_effect_bbcode("t_nearest_enemy", "c_always", "a_strike", 0, sample_stats, [], 0, true)
	var eff_off: String = GambitFormatter.format_row_effect_bbcode("t_self", "c_self_no_shield", "a_brace", 0, sample_stats, [], 1, false)
	var eff_inc: String = GambitFormatter.format_row_effect_bbcode("t_self", "", "a_brace", 0, sample_stats, [], 1, true)
	var eff_mis: String = GambitFormatter.format_row_effect_bbcode("t_self", "c_always", "a_strike", 0, sample_stats, [], 1, true)
	if not eff_valid.contains("damage") or not eff_off.contains("Disabled") or not eff_inc.contains("Select") or not eff_mis.contains("Incompatible"):
		fmt_ok = false
	_assert(fmt_ok, "GambitDB.get_ff_label & GambitFormatter render natural FF12 labels and STS effects with zero code syntax")

	# Verify clean non-generic Title screen copy
	var sub_txt: String = main_inst.title_overlay._sub_lbl.text.to_lower()
	_assert(not sub_txt.contains("ff12") and not sub_txt.contains("roguelike") and not sub_txt.contains("autobattler"), "Title screen subtitle contains zero generic genre buzzwords")

	# 2. Verify Database Counts
	var counts: Dictionary = GambitDB.get_counts()
	_assert(int(counts["target"]) >= 10, "Target Gambits count (%d >= 10)" % int(counts["target"]))
	_assert(int(counts["condition"]) >= 12, "Condition Gambits count (%d >= 12)" % int(counts["condition"]))
	_assert(int(counts["action"]) >= 16, "Obtainable Action Gambits count (%d >= 16)" % int(counts["action"]))
	_assert(UnitDB.HEROES.size() >= 7, "Playable Heroes count (%d >= 7)" % UnitDB.HEROES.size())
	_assert(UnitDB.ENEMIES.size() >= 10, "Enemies + Act Boss count (%d >= 10)" % UnitDB.ENEMIES.size())
	_assert(ItemDB.GEAR.size() >= 10, "Unit Gear count (%d >= 10)" % ItemDB.GEAR.size())
	_assert(ItemDB.RELICS.size() >= 8, "Party Relics count (%d >= 8)" % ItemDB.RELICS.size())
	_assert(EventDB.EVENTS.size() >= 8, "Dungeon Events count (%d >= 8)" % EventDB.EVENTS.size())

	# 3. Verify Strict NO INNATE SKILLS Invariant
	var no_gambit_hero: Dictionary = {
		"uid": "h_empty", "name": "Empty Hero", "team": "player",
		"hp": 120.0, "max_hp": 120.0, "atk": 30, "mnd": 20, "def": 5, "spd": 35,
		"grid_pos": Vector2i(2, 1), "resolved_rows": [],
	}
	var dummy_foe: Dictionary = {
		"uid": "e_dummy", "name": "Dummy", "team": "enemy",
		"hp": 100.0, "max_hp": 100.0, "atk": 12, "mnd": 10, "def": 2, "spd": 28,
		"grid_pos": Vector2i(0, 1),
		"resolved_rows": [{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_strike", "upgraded_slots": 0}],
	}
	var sim_empty := BattleSimulator.new()
	sim_empty.setup_units([no_gambit_hero], [dummy_foe], [], 42)
	var sum_empty: Dictionary = sim_empty.run_to_completion(0.1, 40.0)
	_assert(not sim_empty.victory, "Unit with zero Action Gambits loses (no hidden innate attack)")
	_assert(float(sum_empty["unit_damage"].get("h_empty", 0.0)) == 0.0, "Unit with zero Action Gambits deals exactly 0.0 damage")
	_assert(int(sum_empty["waits_executed"]) > 0, "Unit with zero matching Gambits executes Wait (%d waits)" % int(sum_empty["waits_executed"]))

	# 4. Verify Priority Ordering, Charge-Interrupt & Detonate Combo
	var combo_hero: Dictionary = {
		"uid": "h_combo", "name": "Tactician", "team": "player",
		"hp": 220.0, "max_hp": 220.0, "atk": 22, "mnd": 24, "def": 6, "spd": 36,
		"grid_pos": Vector2i(2, 1),
		"resolved_rows": [
			{"target": "t_charging_enemy", "condition": "c_target_charging", "action": "a_interrupt_bash", "upgraded_slots": 0},
			{"target": "t_status_enemy", "condition": "c_target_has_status", "action": "a_detonate", "upgraded_slots": 0},
			{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_venom_dart", "upgraded_slots": 0},
		],
	}
	var charger_foe: Dictionary = {
		"uid": "e_boss_test", "name": "Charger", "team": "enemy", "is_boss": true,
		"hp": 200.0, "max_hp": 200.0, "atk": 18, "mnd": 12, "def": 4, "spd": 30,
		"grid_pos": Vector2i(0, 1),
		"resolved_rows": [
			{"target": "t_nearest_enemy", "condition": "c_every_3rd", "action": "a_sovereign_slam", "upgraded_slots": 0},
			{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_strike", "upgraded_slots": 0},
		],
	}
	var sim_combo := BattleSimulator.new()
	sim_combo.setup_units([combo_hero], [charger_foe], [], 77)
	var sum_combo: Dictionary = sim_combo.run_to_completion(0.05, 50.0)
	_assert(sim_combo.victory, "Interrupt + Venom/Detonate conditional hero wins test encounter")
	_assert(int(sum_combo["interrupts_landed"]) >= 1, "Target Charging + Interrupt Bash cancels Boss Charge (%d landed)" % int(sum_combo["interrupts_landed"]))
	var saw_detonate: bool = false
	for k in sum_combo["gambit_counts"].keys():
		if str(k).contains("Detonate"):
			saw_detonate = true
	_assert(saw_detonate, "Target Afflicted -> Detonate combo triggered after Venom Dart")

	# 5. Verify Map DAG Reachability (Floor 1 -> Floor 10 Boss)
	var run := RunState.new()
	run.create_new_run(2026)
	_assert(run.map_floors.size() == 10, "Map generates exactly 10 floors")
	var reachable: Dictionary = {}
	var queue: Array[String] = []
	for n in run.map_floors[0]:
		var nid: String = str(n["id"])
		reachable[nid] = true
		queue.append(nid)
	while not queue.is_empty():
		var cur_id: String = queue.pop_front()
		var node: Dictionary = run.get_node_by_id(cur_id)
		for nxt in node.get("next", []):
			var nxt_id: String = str(nxt)
			if not reachable.has(nxt_id):
				reachable[nxt_id] = true
				queue.append(nxt_id)
	var boss_id: String = str(run.map_floors[9][0]["id"])
	_assert(reachable.has(boss_id), "Floor 10 Boss node (%s) is reachable from Floor 1" % boss_id)

	# 6. Exercise Complete Run State Flow (Starter Kit, Gambits, Shop, Salvage, Event, Campfire, Boss)
	var bag_before: int = run.gambit_bag.size()
	run.apply_starter_kit("venom")
	_assert(run.gambit_bag.size() > bag_before, "Starter kit adds Gambit chips to bag")

	var u0_uid: String = str(run.party[0]["uid"])
	var row0_before: int = int(run.party[0]["gambit_rows"][0]["action"])
	var row1_before: int = int(run.party[0]["gambit_rows"][1]["action"])
	_assert(run.reorder_gambit_row(u0_uid, 0, 1), "Reorder Gambit row succeeds")
	_assert(int(run.party[0]["gambit_rows"][1]["action"]) == row0_before and int(run.party[0]["gambit_rows"][0]["action"]) == row1_before, "Reorder accurately swaps priority rows")

	var row2_act: int = int(run.party[0]["gambit_rows"][2]["action"])
	_assert(run.move_gambit_row(u0_uid, 2, 0), "FF12 direct move_gambit_row(2 -> 0) succeeds")
	_assert(int(run.party[0]["gambit_rows"][0]["action"]) == row2_act and int(run.party[0]["gambit_rows"][1]["action"]) == row1_before, "Direct priority insert shifts intermediate rows accurately")

	_assert(run.toggle_gambit_row_enabled(u0_uid, 0), "FF12 toggle_gambit_row_enabled toggles row 0 OFF")
	var dis_hero: Dictionary = run.party[0].duplicate(true)
	dis_hero["team"] = "player"
	dis_hero["hp"] = 120.0
	dis_hero["resolved_rows"] = GambitEngine.resolve_hero_rows(run.party[0], run)
	var eval_res: Dictionary = GambitEngine.evaluate_unit(dis_hero, [dis_hero, dummy_foe], [0, 0, 0], [])
	_assert(bool(eval_res.get("matched", false)) and int(eval_res.get("row_index", -1)) != 0, "GambitEngine cleanly skips toggled-OFF Gambit row")
	run.toggle_gambit_row_enabled(u0_uid, 0)

	# Upgrade + Gear Logic Crystal (+1 Gambit Row)
	var any_chip_id: int = int(run.gambit_bag[0]["inst_id"])
	_assert(run.upgrade_chip(any_chip_id), "Chip upgrade to + rank succeeds")
	run.gear_bag.append("gear_logic_crystal")
	_assert(run.equip_gear(u0_uid, 0, "gear_logic_crystal"), "Equipping Logic Crystal succeeds")
	_assert(run.party[0]["gambit_rows"].size() == 4, "Logic Crystal expands hero Gambit rows from 3 to 4")

	# Reposition formation
	_assert(run.move_hero_tile(u0_uid, Vector2i(1, 2)), "Prep formation reposition succeeds")
	_assert(run.party[0]["grid_pos"] == Vector2i(1, 2), "Hero grid_pos updated accurately")

	# Shop buy & Salvage
	run.gold = 300
	main_inst.run_state = run
	main_inst.shop_modal.open_shop(run)
	var gold_pre_buy: int = run.gold
	_assert(main_inst.shop_modal.buy_stock_index(0), "Shop purchase succeeds")
	_assert(run.gold < gold_pre_buy, "Shop deducts gold accurately")
	var last_chip: int = int(run.gambit_bag[run.gambit_bag.size() - 1]["inst_id"])
	var refund: int = run.salvage_chip(last_chip)
	_assert(refund > 0, "Salvaging Gambit chip refunds gold (+%dG)" % refund)

	# Event resolution
	var ev: Dictionary = EventDB.get_random_event(run.rng, [])
	main_inst.event_modal.open_event(run, ev)
	main_inst.event_modal.resolve_choice(ev["choices"][0])
	_assert(main_inst.event_modal.visible, "Event resolves choice and shows outcome screen")

	# Campfire recruit & heal
	var party_before: int = run.party.size()
	var rec: Dictionary = run.recruit_unit("hero_kael", true)
	_assert(not rec.is_empty() and run.party.size() == party_before + 1, "Hero recruitment adds Kael to party")

	# Floor 1 Battle full flow via MainController
	main_inst._on_start_run_requested(101)
	main_inst._on_starter_kit_selected("breaker")
	var f1_nodes: Array[String] = main_inst.run_state.get_selectable_node_ids()
	_assert(not f1_nodes.is_empty(), "Map offers selectable Floor 1 battle nodes")
	main_inst._on_map_node_selected(f1_nodes[0])
	_assert(main_inst.current_screen == MainController.GameScreen.BATTLE_PREP, "Entering Floor 1 opens Battle Prep")
	main_inst._on_start_fight_requested()
	_assert(main_inst.current_screen == MainController.GameScreen.BATTLE_LIVE, "Clicking FIGHT starts live Gambit simulation")
	main_inst.sim.run_to_completion(0.1, 45.0)
	_assert(main_inst.sim.victory, "Starter party wins Floor 1 live battle")
	_assert(main_inst.current_screen == MainController.GameScreen.REWARD, "Floor 1 victory opens Reward Modal")

	# Mobile Touch Scrolling over child Button inside TouchScrollContainer
	get_root().size = Vector2i(390, 844)
	main_inst.show_map()
	await process_frame
	await process_frame
	var map_scroll: TouchScrollContainer = main_inst.map_view._scroll
	map_scroll.scroll_vertical = 0
	var btn_nodes: Array = map_scroll.find_children("", "Button", true, false)
	var target_btn: Button = null
	for bn in btn_nodes:
		if bn is Button and (bn as Button).visible and map_scroll.get_global_rect().intersects((bn as Button).get_global_rect()):
			target_btn = bn as Button
			break
	if target_btn != null:
		var touch_pt: Vector2 = target_btn.get_global_rect().get_center()
		var st_down := InputEventScreenTouch.new()
		st_down.index = 0
		st_down.pressed = true
		st_down.position = touch_pt
		map_scroll._input(st_down)

		var sd1 := InputEventScreenDrag.new()
		sd1.index = 0
		sd1.position = touch_pt + Vector2(0, -24)
		map_scroll._input(sd1)

		var sd2 := InputEventScreenDrag.new()
		sd2.index = 0
		sd2.position = touch_pt + Vector2(0, -96)
		map_scroll._input(sd2)

		var st_up := InputEventScreenTouch.new()
		st_up.index = 0
		st_up.pressed = false
		st_up.position = touch_pt + Vector2(0, -96)
		map_scroll._input(st_up)
	_assert(map_scroll.scroll_vertical > 0, "TouchScrollContainer scrolls vertically when touching over a child Button (y=%d)" % map_scroll.scroll_vertical)
	_assert(map_scroll.was_recent_drag(), "TouchScrollContainer marks recent drag to suppress accidental button click")

	# Portrait & Desktop Zero-Cutoff Battle Camera Framing
	main_inst._on_map_node_selected(f1_nodes[0])
	for vp_sz in [Vector2(390.0, 844.0), Vector2(1280.0, 720.0)]:
		get_root().size = Vector2i(int(vp_sz.x), int(vp_sz.y))
		await process_frame
		var actual_sz: Vector2 = main_inst.get_viewport().get_visible_rect().size
		main_inst.arena.update_camera_for_viewport(actual_sz)
		main_inst.arena.reset_camera(true)
		await process_frame
		var all_in_frame: bool = true
		var bad_detail: String = ""
		for tm in ["player", "enemy"]:
			for gx in range(3):
				for gz in range(3):
					var wpt: Vector3 = main_inst.arena.grid_to_world(tm, Vector2i(gx, gz)) + Vector3(0.0, 0.65, 0.0)
					if main_inst.arena.camera.is_position_behind(wpt):
						all_in_frame = false
						bad_detail = "%s (%d,%d) behind camera" % [tm, gx, gz]
					else:
						var sp: Vector2 = main_inst.arena.camera.unproject_position(wpt)
						if sp.x < 8.0 or sp.x > actual_sz.x - 8.0 or sp.y < 8.0 or sp.y > actual_sz.y - 8.0:
							all_in_frame = false
							bad_detail = "%s (%d,%d) at %.1f,%.1f (vp %.0fx%.0f)" % [tm, gx, gz, sp.x, sp.y, actual_sz.x, actual_sz.y]
		_assert(all_in_frame, "All 6x3 tiles fit cleanly in window %.0fx%.0f / vp %.0fx%.0f (%s)" % [vp_sz.x, vp_sz.y, actual_sz.x, actual_sz.y, bad_detail])

	# Camera Zoom, Pan & Reset Clamping
	main_inst.arena.zoom_by_factor(0.70)
	main_inst.arena.pan_by_screen_delta(Vector2(120.0, -40.0))
	main_inst.arena._process(1.0)
	var cstate: Dictionary = main_inst.arena.get_camera_state()
	_assert(float(cstate["zoom_target"]) < 0.80, "Camera zoom_by_factor(0.70) zooms in")
	_assert(absf((cstate["pan_target"] as Vector2).x) > 0.05, "Camera pan_by_screen_delta shifts horizontal pan target")
	main_inst.arena.zoom_by_factor(0.10)
	_assert(float(main_inst.arena.get_camera_state()["zoom_target"]) >= BattleArena3D.ZOOM_MIN, "Camera zoom clamps at ZOOM_MIN")
	main_inst.arena.zoom_by_factor(10.0)
	_assert(float(main_inst.arena.get_camera_state()["zoom_target"]) <= BattleArena3D.ZOOM_MAX, "Camera zoom clamps at ZOOM_MAX")
	main_inst.arena.reset_camera(true)
	var reset_state: Dictionary = main_inst.arena.get_camera_state()
	_assert(is_equal_approx(float(reset_state["zoom"]), 1.0) and (reset_state["pan"] as Vector2).length() < 0.01, "Camera reset_camera(true) restores 1.0x centered Fit framing")

	main_inst.queue_free()
	await process_frame

	if _failures.is_empty():
		print("=== VERIFY_GAME PASSED (0 failures) ===")
		quit(0)
	else:
		printerr("=== VERIFY_GAME FAILED (%d failures) ===" % _failures.size())
		quit(1)
