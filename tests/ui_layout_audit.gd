extends SceneTree

## Tier 3 Automated 6-Viewport + Pre-Resize Cold-Boot Responsive UI Audit (ui_layout_audit).

const VIEWPORTS: Array[Vector2i] = [
	Vector2i(360, 640),
	Vector2i(465, 828),
	Vector2i(465, 1007),
	Vector2i(656, 875),
	Vector2i(1075, 496),
	Vector2i(1280, 720),
]

var _violations: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_audit")


func _run_audit() -> void:
	print("=== Tier 3: AutoGambit 6-Viewport + Cold-Boot Responsive UI Audit ===")
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	if main_packed == null:
		printerr("FAIL: Could not load res://scenes/main.tscn")
		quit(1)
		return

	# 1. Pre-Resize Cold-Boot Checks on Desktop (1280x720) & Mobile Portrait (465x828)
	for cold_sz in [Vector2i(1280, 720), Vector2i(465, 828)]:
		var svp := SubViewport.new()
		svp.size = cold_sz
		svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(svp)
		var inst := main_packed.instantiate() as MainController
		svp.add_child(inst)
		await process_frame
		await process_frame
		var ctx := "ColdBoot_%dx%d" % [cold_sz.x, cold_sz.y]
		_violations.append_array(UiLayoutGuard.audit_tree(inst.title_overlay, Vector2(cold_sz), ctx))
		_violations.append_array(UiLayoutGuard.check_cold_boot_center_clear(
			inst.title_overlay.get_top_chrome(),
			inst.title_overlay.get_bottom_chrome(),
			Vector2(cold_sz),
			ctx
		))
		svp.queue_free()
		await process_frame

	# 2. Full State Matrix Across All 6 Viewports
	var svp := SubViewport.new()
	svp.size = Vector2i(1280, 720)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(svp)
	var m := main_packed.instantiate() as MainController
	svp.add_child(m)
	await process_frame
	await process_frame

	m._on_start_run_requested(777)
	m._on_starter_kit_selected("venom")
	m.run_state.recruit_unit("hero_kael", true)
	m.run_state.recruit_unit("hero_orin", true)
	m.run_state.add_relic("relic_gambit_overclock")
	m.run_state.add_relic("relic_tactician_compass")
	m.run_state.gear_bag.append("gear_logic_crystal")
	m.run_state.gear_bag.append("gear_iron_blade")
	m.run_state.equip_gear(str(m.run_state.party[0]["uid"]), 0, "gear_logic_crystal")
	m.run_state.gold = 350

	for vp_sz in VIEWPORTS:
		svp.size = vp_sz
		var vpf := Vector2(vp_sz)
		var tag := "%dx%d" % [vp_sz.x, vp_sz.y]
		await process_frame
		await process_frame

		# State A: Title Screen
		m.show_title()
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Title")

		# State B: Starter Draft Modal
		m.current_screen = MainController.GameScreen.STARTER_DRAFT
		m._hide_all_screens()
		m.top_hud.visible = true
		m.starter_modal.visible = true
		m._refresh_top_hud()
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_StarterDraft")

		# State C: Map View
		m.show_map()
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Map")
		_violations.append_array(UiLayoutGuard.check_sibling_overlaps([[m.top_hud._panel, m.map_view._root_panel]], tag + "_MapOverlap"))

		# State D: Battle Prep
		m.run_state.floor_index = 10
		m._enter_battle_prep("boss")
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_BattlePrep")
		_violations.append_array(UiLayoutGuard.check_sibling_overlaps([
			[m.top_hud._panel, m.battle_hud._top_banner],
			[m.battle_hud._top_banner, m.battle_hud._bottom_dock],
		], tag + "_BattlePrepOverlap"))

		# State E: Battle Live (with Boss HP + Charge + Feed)
		m._on_start_fight_requested()
		m.sim.step(0.2)
		m.battle_hud.sync_from_sim(m.sim, m.arena)
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_BattleLive")
		_violations.append_array(UiLayoutGuard.check_sibling_overlaps([
			[m.top_hud._panel, m.battle_hud._top_banner],
			[m.battle_hud._top_banner, m.battle_hud._bottom_dock],
		], tag + "_BattleLiveOverlap"))

		# State F: Gambit Editor Modal (Gambits tab + 4 Heroes + 5 Rows + Picker)
		m.current_screen = MainController.GameScreen.BATTLE_PREP
		m.open_gambit_editor(str(m.run_state.party[0]["uid"]), "gambits")
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_GambitEditor_Gambits")
		if vp_sz.x < 820:
			m.gambit_modal.open_mobile_picker_for_slot(0, "action")
			await process_frame
			await process_frame
			_audit_visible_ui(m, vpf, tag + "_GambitEditor_MobilePicker")

		# State G: Gambit Editor Modal (Gear & Relics tab)
		m.gambit_modal.set_active_tab("gear")
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_GambitEditor_Gear")
		m.gambit_modal.visible = false

		# State H: Reward Modal
		m.reward_modal.open_rewards(m.run_state, 65, "gear_iron_blade", "relic_alembic", ["a_detonate", "c_target_charging", "t_boss_elite"])
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Reward")
		m.reward_modal.visible = false

		# State I: Shop Modal (Buy & Salvage)
		m.shop_modal.open_shop(m.run_state)
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_ShopBuy")
		m.shop_modal.set_shop_tab("salvage")
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_ShopSalvage")
		m.shop_modal.visible = false

		# State J: Event Modal
		m.event_modal.open_event(m.run_state, EventDB.EVENTS[0])
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Event")
		m.event_modal.visible = false

		# State K: Campfire Modal
		m.campfire_modal.open_campfire(m.run_state)
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Campfire")
		m.campfire_modal.visible = false

		# State L: Run Summary Modal
		m.summary_modal.open_summary(m.run_state, true)
		await process_frame
		await process_frame
		_audit_visible_ui(m, vpf, tag + "_Summary")
		m.summary_modal.visible = false

		print("  [CHECKED] Viewport %s (all 12 states)" % tag)

	# 3. Dynamic Resize-in-Place Regression Check (Desktop -> Narrow Portrait while BATTLE_PREP is active)
	svp.size = Vector2i(1280, 720)
	m.run_state.floor_index = 2
	m._enter_battle_prep("battle")
	await process_frame
	await process_frame
	svp.size = Vector2i(390, 844)
	await process_frame
	await process_frame
	_audit_visible_ui(m, Vector2(390, 844), "DynamicResize_1280to390_BattlePrep")
	_violations.append_array(UiLayoutGuard.check_sibling_overlaps([
		[m.top_hud._panel, m.battle_hud._top_banner],
		[m.battle_hud._top_banner, m.battle_hud._bottom_dock],
	], "DynamicResize_1280to390_Overlap"))
	print("  [CHECKED] Dynamic Resize-in-Place 1280x720 -> 390x844 in BattlePrep")

	svp.queue_free()
	await process_frame

	if _violations.is_empty():
		print("=== UI_LAYOUT_AUDIT PASSED (0 violations across 6 viewports + cold boot) ===")
		quit(0)
	else:
		printerr("=== UI_LAYOUT_AUDIT FAILED (%d violations) ===" % _violations.size())
		for i in range(mini(35, _violations.size())):
			printerr("  " + _violations[i])
		if _violations.size() > 35:
			printerr("  ... and %d more violations" % (_violations.size() - 35))
		quit(1)


func _audit_visible_ui(m: MainController, vp_size: Vector2, ctx: String) -> void:
	for ch in m.ui_layer.get_children():
		if ch is Control and ch.is_visible_in_tree():
			_violations.append_array(UiLayoutGuard.audit_tree(ch as Control, vp_size, ctx))
