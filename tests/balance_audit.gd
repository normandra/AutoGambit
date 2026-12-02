extends SceneTree

## Tier 2 Quantitative Balance & Anti-Exploit Simulation Audit (balance_audit).

var _failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("  [FAIL] " + msg)
	else:
		print("  [PASS] " + msg)


func _initialize() -> void:
	call_deferred("_run_audit")


func _run_audit() -> void:
	print("=== Tier 2: AutoGambit Quantitative Balance Audit ===")

	# 1. Conditional 3-Row Gambit Advantage vs Naive 1-Row Always Build
	var naive_dps_sum: float = 0.0
	var prog_dps_sum: float = 0.0
	for s in range(6):
		var dummy := _make_dummy_target("e_target", 500.0, 4)
		var naive := {
			"uid": "h_naive", "name": "Naive", "team": "player",
			"hp": 300.0, "max_hp": 300.0, "atk": 20, "mnd": 20, "def": 5, "spd": 32,
			"grid_pos": Vector2i(2, 1),
			"resolved_rows": [
				{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_strike", "upgraded_slots": 0},
			],
		}
		var sim_n := BattleSimulator.new()
		sim_n.setup_units([naive], [dummy.duplicate(true)], [], 100 + s)
		var res_n: Dictionary = sim_n.run_to_completion(0.1, 25.0)
		naive_dps_sum += float(res_n["unit_damage"].get("h_naive", 0.0)) / maxf(1.0, float(res_n["duration_sec"]))

		var programmed := {
			"uid": "h_prog", "name": "Programmed", "team": "player",
			"hp": 300.0, "max_hp": 300.0, "atk": 20, "mnd": 20, "def": 5, "spd": 32,
			"grid_pos": Vector2i(2, 1),
			"resolved_rows": [
				{"target": "t_nearest_enemy", "condition": "c_target_hp_full", "action": "a_sunder", "upgraded_slots": 0},
				{"target": "t_status_enemy", "condition": "c_target_has_status", "action": "a_execute", "upgraded_slots": 0},
				{"target": "t_nearest_enemy", "condition": "c_every_3rd", "action": "a_snipe", "upgraded_slots": 0},
				{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_venom_dart", "upgraded_slots": 0},
			],
		}
		var sim_p := BattleSimulator.new()
		sim_p.setup_units([programmed], [dummy.duplicate(true)], [], 100 + s)
		var res_p: Dictionary = sim_p.run_to_completion(0.1, 25.0)
		prog_dps_sum += float(res_p["unit_damage"].get("h_prog", 0.0)) / maxf(1.0, float(res_p["duration_sec"]))

	var ratio: float = prog_dps_sum / maxf(0.1, naive_dps_sum)
	print("  [STAT] Programmed Conditional DPS vs Naive Always DPS ratio = %.2fx (min %.2fx)" % [ratio, BalanceConfig.AUDIT_CONDITIONAL_ADVANTAGE_MIN])
	_assert(ratio >= BalanceConfig.AUDIT_CONDITIONAL_ADVANTAGE_MIN, "Conditional Gambit customization outperforms naive Always build by >= %.2fx" % BalanceConfig.AUDIT_CONDITIONAL_ADVANTAGE_MIN)

	# 2. Floor 1 Starter Viability Across 12 Seeds
	var f1_wins: int = 0
	var f1_ttk_sum: float = 0.0
	var f1_trials: int = 12
	var kits: Array[String] = ["venom", "breaker", "arcane"]
	for i in range(f1_trials):
		var r := RunState.new()
		r.create_new_run(500 + i)
		r.apply_starter_kit(kits[i % kits.size()])
		r.floor_index = 1
		var enc := EncounterDB.build_encounter(1, "battle", 1, r.rng)
		var sim := BattleSimulator.new()
		sim.setup_from_run(r, enc, i)
		var sum := sim.run_to_completion(0.1, 45.0)
		if sim.victory:
			f1_wins += 1
			f1_ttk_sum += float(sum["duration_sec"])
	var f1_rate: float = float(f1_wins) / float(f1_trials)
	var f1_avg_ttk: float = f1_ttk_sum / maxf(1.0, float(f1_wins))
	print("  [STAT] Floor 1 Starter WinRate=%.0f%% AvgTTK=%.1fs" % [f1_rate * 100.0, f1_avg_ttk])
	_assert(f1_rate >= BalanceConfig.AUDIT_F1_WIN_RATE_MIN, "Floor 1 starter win rate %.0f%% >= 90%%" % (f1_rate * 100.0))
	_assert(f1_avg_ttk >= BalanceConfig.AUDIT_F1_TTK_MIN and f1_avg_ttk <= BalanceConfig.AUDIT_F1_TTK_MAX, "Floor 1 avg TTK %.1fs within [%.0fs, %.0fs]" % [f1_avg_ttk, BalanceConfig.AUDIT_F1_TTK_MIN, BalanceConfig.AUDIT_F1_TTK_MAX])

	# 3. Unupgraded Starters Must Fail Floor 10 Act Boss (Progression Matters)
	var unupg_boss_wins: int = 0
	for i in range(6):
		var r := RunState.new()
		r.create_new_run(800 + i)
		r.floor_index = 10
		var enc := EncounterDB.build_encounter(10, "boss", 1, r.rng)
		var sim := BattleSimulator.new()
		sim.setup_from_run(r, enc, i)
		sim.run_to_completion(0.1, 75.0)
		if sim.victory:
			unupg_boss_wins += 1
	_assert(unupg_boss_wins == 0, "Unupgraded Floor-1 starter duo fails Floor 10 Boss (wins=%d/6)" % unupg_boss_wins)

	# 4. Customized 4-Hero Endgame Party Beats Floor 10 Act Boss Within TTK Window
	var boss_wins: int = 0
	var boss_ttk_sum: float = 0.0
	var boss_trials: int = 10
	for i in range(boss_trials):
		var r := _build_endgame_party(1000 + i)
		r.floor_index = 10
		var enc := EncounterDB.build_encounter(10, "boss", 1, r.rng)
		var sim := BattleSimulator.new()
		sim.setup_from_run(r, enc, i)
		var sum := sim.run_to_completion(0.1, 75.0)
		if sim.victory:
			boss_wins += 1
			boss_ttk_sum += float(sum["duration_sec"])
	var boss_rate: float = float(boss_wins) / float(boss_trials)
	var boss_avg_ttk: float = boss_ttk_sum / maxf(1.0, float(boss_wins))
	print("  [STAT] Floor 10 Boss Endgame WinRate=%.0f%% AvgTTK=%.1fs" % [boss_rate * 100.0, boss_avg_ttk])
	_assert(boss_rate >= BalanceConfig.AUDIT_BOSS_WIN_RATE_MIN, "Endgame customized party beats Floor 10 Boss >= 80%% (got %.0f%%)" % (boss_rate * 100.0))
	_assert(boss_avg_ttk >= BalanceConfig.AUDIT_BOSS_TTK_MIN and boss_avg_ttk <= BalanceConfig.AUDIT_BOSS_TTK_MAX, "Floor 10 Boss avg TTK %.1fs within [%.0fs, %.0fs]" % [boss_avg_ttk, BalanceConfig.AUDIT_BOSS_TTK_MIN, BalanceConfig.AUDIT_BOSS_TTK_MAX])

	# 5. Anti-Exploit Stalemate, Shield Cap & Leech Cap Check
	var tank_a := {
		"uid": "t_a", "name": "Tank A", "team": "player",
		"hp": 220.0, "max_hp": 220.0, "atk": 10, "mnd": 28, "def": 14, "spd": 26,
		"grid_pos": Vector2i(2, 1),
		"resolved_rows": [
			{"target": "t_self", "condition": "c_self_no_shield", "action": "a_aegis_ward", "upgraded_slots": 0},
			{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_vampiric_slash", "upgraded_slots": 0},
		],
	}
	var tank_b := tank_a.duplicate(true)
	tank_b["uid"] = "t_b"
	tank_b["name"] = "Tank B"
	tank_b["team"] = "enemy"
	tank_b["grid_pos"] = Vector2i(0, 1)
	var sim_stale := BattleSimulator.new()
	var stale_obs := {"max_shield": 0.0, "max_leech": 0.0}
	sim_stale.shield_applied.connect(func(uid: String, _amt: float, _src: String):
		var u := sim_stale.get_unit(uid)
		stale_obs["max_shield"] = maxf(float(stale_obs["max_shield"]), float(u.get("shield", 0.0)))
	)
	sim_stale.heal_applied.connect(func(_uid: String, amt: float, _src: String):
		stale_obs["max_leech"] = maxf(float(stale_obs["max_leech"]), amt)
	)
	sim_stale.setup_units([tank_a], [tank_b], [], 99)
	var stale_res := sim_stale.run_to_completion(0.1, 88.0)
	var stale_dur: float = float(stale_res["duration_sec"])
	var max_shield_seen: float = float(stale_obs["max_shield"])
	var max_leech_seen: float = float(stale_obs["max_leech"])
	print("  [STAT] Tank Stalemate Dur=%.1fs MaxShield=%.1f MaxLeech=%.1f" % [stale_dur, max_shield_seen, max_leech_seen])
	_assert(stale_dur < BalanceConfig.AUDIT_STALEMATE_MAX_SEC, "Overtime resolves tank stalemate in %.1fs < %.0fs" % [stale_dur, BalanceConfig.AUDIT_STALEMATE_MAX_SEC])
	_assert(max_shield_seen > 10.0 and max_shield_seen <= 220.0 * BalanceConfig.MAX_SHIELD_HP_RATIO + 0.5, "Shield cap respected (%.1f <= %.1f)" % [max_shield_seen, 220.0 * BalanceConfig.MAX_SHIELD_HP_RATIO])
	_assert(max_leech_seen <= 220.0 * BalanceConfig.LEECH_MAX_HP_RATIO + 0.5, "Lifesteal per-hit cap respected (%.1f <= %.1f)" % [max_leech_seen, 220.0 * BalanceConfig.LEECH_MAX_HP_RATIO])

	# 6. Dual-Window Economy Corridor Check
	var shop1_gold: int = BalanceConfig.STARTING_GOLD + 15 + BalanceConfig.get_battle_gold(1, false)
	var min_gambit_price: int = BalanceConfig.get_shop_gambit_price("common")
	var est_run_gold: int = BalanceConfig.STARTING_GOLD + 15 + BalanceConfig.CHEST_GOLD_BASE
	for fl in range(1, 10):
		est_run_gold += BalanceConfig.get_battle_gold(fl, fl == 6)
	print("  [STAT] Economy: Post-F1 Gold=%dG (Min Shop=%dG), Est 9-Floor Cumulative=%dG" % [shop1_gold, min_gambit_price, est_run_gold])
	_assert(shop1_gold >= min_gambit_price, "Shop #1 affordability: %dG >= %dG" % [shop1_gold, min_gambit_price])
	_assert(est_run_gold >= BalanceConfig.AUDIT_RUN_GOLD_MIN and est_run_gold <= BalanceConfig.AUDIT_RUN_GOLD_MAX, "Cumulative Act 1 gold %dG inside [%dG, %dG]" % [est_run_gold, BalanceConfig.AUDIT_RUN_GOLD_MIN, BalanceConfig.AUDIT_RUN_GOLD_MAX])

	if _failures.is_empty():
		print("=== BALANCE_AUDIT PASSED (0 failures) ===")
		quit(0)
	else:
		printerr("=== BALANCE_AUDIT FAILED (%d failures) ===" % _failures.size())
		quit(1)


func _make_dummy_target(uid: String, hp: float, def_val: int) -> Dictionary:
	return {
		"uid": uid, "name": "Training Golem", "team": "enemy", "is_elite": true,
		"hp": hp, "max_hp": hp, "atk": 6, "mnd": 6, "def": def_val, "spd": 20,
		"grid_pos": Vector2i(0, 1),
		"resolved_rows": [{"target": "t_nearest_enemy", "condition": "c_always", "action": "a_strike", "upgraded_slots": 0}],
	}


func _build_endgame_party(seed_v: int) -> RunState:
	var r := RunState.new()
	r.create_new_run(seed_v)
	r.apply_starter_kit("breaker")
	r.recruit_unit("hero_kael", true)
	r.recruit_unit("hero_vex", true)
	r.add_relic("relic_tactician_compass")
	r.add_relic("relic_synergy_prism")
	r.add_relic("relic_vanguard_banner")

	r.gear_bag.append("gear_tower_buckler")
	r.gear_bag.append("gear_iron_blade")
	r.gear_bag.append("gear_runed_focus")
	r.gear_bag.append("gear_venom_vial")
	r.equip_gear(str(r.party[0]["uid"]), 0, "gear_tower_buckler")
	r.equip_gear(str(r.party[1]["uid"]), 0, "gear_runed_focus")
	r.equip_gear(str(r.party[2]["uid"]), 0, "gear_iron_blade")
	r.equip_gear(str(r.party[3]["uid"]), 0, "gear_venom_vial")

	# Put Aldric's Interrupt Bash on Priority Row #1 to counter Sovereign Slam
	r.reorder_gambit_row(str(r.party[0]["uid"]), 2, -1)
	r.reorder_gambit_row(str(r.party[0]["uid"]), 1, -1)

	for i in range(mini(4, r.gambit_bag.size())):
		r.upgrade_chip(int(r.gambit_bag[i]["inst_id"]))
	return r
