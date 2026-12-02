class_name BattleSimulator
extends RefCounted

## Deterministic real-time ATB Gambit autobattler simulator.
## Works cleanly headless (tests/CI) and driven by _process(delta) in live 3D gameplay.

signal gambit_triggered(actor_uid: String, target_uid: String, row_index: int, rule_text: String, matched: bool)
signal action_executed(actor_uid: String, target_uid: String, action_id: String, extra_targets: Array)
signal damage_dealt(target_uid: String, amount: float, is_dot: bool, source_uid: String, color: Color)
signal heal_applied(target_uid: String, amount: float, source_uid: String)
signal shield_applied(target_uid: String, amount: float, source_uid: String)
signal status_changed(target_uid: String, status_name: String, value: float)
signal charge_started(actor_uid: String, action_id: String, duration: float, target_uid: String)
signal charge_interrupted(actor_uid: String, by_uid: String)
signal unit_died(unit_uid: String, team: String)
signal overtime_tick(level: int)
signal battle_ended(victory: bool, summary: Dictionary)

var units: Array[Dictionary] = []
var relics: Array[String] = []
var elapsed_sec: float = 0.0
var is_finished: bool = false
var victory: bool = false
var overtime_level: int = 0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dot_poison_accum: float = 0.0
var _dot_burn_accum: float = 0.0
var _overtime_accum: float = 0.0
var _turn_seq: int = 0

var telemetry: Dictionary = {
	"gambits_fired": 0,
	"waits_executed": 0,
	"interrupts_landed": 0,
	"unit_damage": {},
	"unit_healing": {},
	"gambit_counts": {},
	"duration_sec": 0.0,
}


func setup_from_run(run_state: RunState, encounter: Dictionary, seed_offset: int = 0) -> void:
	var p_units: Array[Dictionary] = []
	for u in run_state.party:
		if int(u["hp"]) <= 0:
			continue
		var eff: Dictionary = run_state.get_effective_stats(u)
		var rows: Array[Dictionary] = GambitEngine.resolve_hero_rows(u, run_state)
		p_units.append({
			"uid": str(u["uid"]),
			"hero_id": str(u["hero_id"]),
			"name": str(u["name"]),
			"role": str(u["role"]),
			"team": "player",
			"model_key": str(u["model_key"]),
			"weapon_key": str(u.get("weapon_key", "")),
			"shield_key": str(u.get("shield_key", "")),
			"accent_color": u["accent_color"],
			"scale": float(u.get("scale", 1.0)),
			"is_elite": false,
			"is_boss": false,
			"hp": float(u["hp"]),
			"max_hp": float(eff["max_hp"]),
			"atk": int(eff["atk"]),
			"mnd": int(eff["mnd"]),
			"def": int(eff["def"]),
			"spd": int(eff["spd"]),
			"grid_pos": u["grid_pos"],
			"resolved_rows": rows,
			"on_hit_poison": int(eff["on_hit_poison"]),
			"on_hit_burn": int(eff["on_hit_burn"]),
			"low_hp_bonus": float(eff["low_hp_bonus"]),
			"support_mult": float(eff["support_mult"]),
			"echo_every": int(eff["echo_every"]),
		})

	var e_units: Array[Dictionary] = []
	for e in encounter.get("enemies", []):
		e_units.append({
			"uid": str(e["uid"]),
			"enemy_id": str(e["enemy_id"]),
			"name": str(e["name"]),
			"role": str(e["role"]),
			"team": "enemy",
			"model_key": str(e["model_key"]),
			"weapon_key": str(e.get("weapon_key", "")),
			"shield_key": str(e.get("shield_key", "")),
			"accent_color": e["accent_color"],
			"scale": float(e.get("scale", 1.0)),
			"is_elite": bool(e.get("is_elite", false)),
			"is_boss": bool(e.get("is_boss", false)),
			"hp": float(e["hp"]),
			"max_hp": float(e["max_hp"]),
			"atk": int(e["atk"]),
			"mnd": int(e["mnd"]),
			"def": int(e["def"]),
			"spd": int(e["spd"]),
			"grid_pos": e["grid_pos"],
			"resolved_rows": GambitEngine.resolve_enemy_rows(e.get("rows", [])),
		})

	setup_units(p_units, e_units, run_state.relic_ids, run_state.seed_value + run_state.floor_index * 97 + seed_offset)


func setup_units(player_units: Array[Dictionary], enemy_units: Array[Dictionary], p_relics: Array[String], p_seed: int = 12345) -> void:
	units.clear()
	relics = p_relics.duplicate()
	_rng.seed = p_seed
	elapsed_sec = 0.0
	is_finished = false
	victory = false
	overtime_level = 0
	_dot_poison_accum = 0.0
	_dot_burn_accum = 0.0
	_overtime_accum = 0.0
	_turn_seq = 0
	telemetry = {
		"gambits_fired": 0,
		"waits_executed": 0,
		"interrupts_landed": 0,
		"unit_damage": {},
		"unit_healing": {},
		"gambit_counts": {},
		"duration_sec": 0.0,
	}

	var has_metronome: bool = relics.has("relic_clockwork_metronome")
	var has_banner: bool = relics.has("relic_vanguard_banner")

	for raw in player_units + enemy_units:
		var u: Dictionary = raw.duplicate(true)
		_init_runtime_fields(u, has_metronome, has_banner)
		units.append(u)


func _init_runtime_fields(u: Dictionary, has_metronome: bool, has_banner: bool) -> void:
	var row_count: int = u.get("resolved_rows", []).size()
	var cds: Array[int] = []
	for _i in range(row_count):
		cds.append(0)
	u["row_cooldowns"] = cds
	u["shield"] = 0.0
	u["atb"] = _rng.randf_range(5.0, 22.0)
	if str(u["team"]) == "player" and has_metronome:
		u["atb"] = minf(92.0, float(u["atb"]) + float(ItemDB.get_relic("relic_clockwork_metronome").get("start_atb", 25.0)))
	if str(u["team"]) == "player" and has_banner and int(u["grid_pos"].x) >= 2:
		u["shield"] = minf(float(u["max_hp"]) * BalanceConfig.MAX_SHIELD_HP_RATIO, float(ItemDB.get_relic("relic_vanguard_banner").get("frontline_shield", 22.0)))
	# Battle-start opener Gambit bonus ATB
	var rows: Array = u.get("resolved_rows", [])
	for r in rows:
		if str(r.get("condition", "")) == "c_battle_start":
			u["atb"] = minf(96.0, float(u["atb"]) + 32.0)
			break
	u["poison"] = 0
	u["burn"] = 0
	u["vulnerable_sec"] = 0.0
	u["chill_sec"] = 0.0
	u["haste_sec"] = 0.0
	u["might_sec"] = 0.0
	u["taunt_sec"] = 0.0
	u["stun_sec"] = 0.0
	u["charging_sec"] = 0.0
	u["charge_total_sec"] = 0.0
	u["pending_charge"] = {}
	u["action_count"] = 0
	u["battle_start_used"] = false


func step(dt: float) -> void:
	if is_finished or dt <= 0.0:
		return

	elapsed_sec += dt
	_tick_timers(dt)
	_tick_dots(dt)
	_tick_overtime(dt)
	if _check_battle_end():
		return

	# Advance ATB and resolve completed charges or full gauges
	for u in units:
		if float(u["hp"]) <= 0.0:
			continue
		if float(u["stun_sec"]) > 0.0:
			continue
		if float(u["charging_sec"]) > 0.0:
			u["charging_sec"] = maxf(0.0, float(u["charging_sec"]) - dt)
			if float(u["charging_sec"]) <= 0.0:
				var pending: Dictionary = u.get("pending_charge", {})
				u["pending_charge"] = {}
				if not pending.is_empty():
					_execute_resolved_gambit(u, pending, false)
					if _check_battle_end():
						return
			continue

		var spd_mult: float = 1.0
		if float(u["haste_sec"]) > 0.0:
			spd_mult *= BalanceConfig.HASTE_SPEED_MULT
		if float(u["chill_sec"]) > 0.0:
			spd_mult *= BalanceConfig.CHILL_SPEED_MULT
		var rate: float = BalanceConfig.BASE_ATB_PER_SEC * (float(u["spd"]) / 30.0) * spd_mult
		u["atb"] = float(u["atb"]) + rate * dt

	# Act in highest-ATB order among ready units
	var ready: Array[Dictionary] = []
	for u in units:
		if float(u["hp"]) > 0.0 and float(u["stun_sec"]) <= 0.0 and float(u["charging_sec"]) <= 0.0 and float(u["atb"]) >= BalanceConfig.ATB_MAX:
			ready.append(u)
	ready.sort_custom(func(a, b): return float(a["atb"]) > float(b["atb"]))

	for actor in ready:
		if float(actor["hp"]) <= 0.0 or is_finished:
			continue
		_take_turn(actor)
		if _check_battle_end():
			return


func run_to_completion(fixed_dt: float = 0.1, max_sec: float = BalanceConfig.SIM_MAX_DURATION_SEC) -> Dictionary:
	while not is_finished and elapsed_sec < max_sec:
		step(fixed_dt)
	if not is_finished:
		is_finished = true
		victory = _team_alive_hp("player") > _team_alive_hp("enemy")
		telemetry["duration_sec"] = elapsed_sec
		battle_ended.emit(victory, telemetry)
	return telemetry


func _tick_timers(dt: float) -> void:
	for u in units:
		if float(u["hp"]) <= 0.0:
			continue
		for key in ["vulnerable_sec", "chill_sec", "haste_sec", "might_sec", "taunt_sec", "stun_sec"]:
			if float(u[key]) > 0.0:
				u[key] = maxf(0.0, float(u[key]) - dt)


func _tick_dots(dt: float) -> void:
	var dot_mult: float = 1.0
	if relics.has("relic_alembic"):
		dot_mult += float(ItemDB.get_relic("relic_alembic").get("dot_mult", 0.35))

	_dot_poison_accum += dt
	while _dot_poison_accum >= BalanceConfig.POISON_TICK_SEC:
		_dot_poison_accum -= BalanceConfig.POISON_TICK_SEC
		for u in units:
			if float(u["hp"]) > 0.0 and int(u["poison"]) > 0:
				var dmg: float = float(u["poison"]) * BalanceConfig.POISON_DMG_PER_STACK * dot_mult
				_apply_damage(u, dmg, true, "", Color(0.55, 0.94, 0.25))

	_dot_burn_accum += dt
	while _dot_burn_accum >= BalanceConfig.BURN_TICK_SEC:
		_dot_burn_accum -= BalanceConfig.BURN_TICK_SEC
		for u in units:
			if float(u["hp"]) > 0.0 and int(u["burn"]) > 0:
				var dmg: float = float(u["burn"]) * BalanceConfig.BURN_DMG_PER_STACK * dot_mult
				_apply_damage(u, dmg, true, "", Color(1.0, 0.50, 0.16))


func _tick_overtime(dt: float) -> void:
	if elapsed_sec < BalanceConfig.BATTLE_OVERTIME_SEC:
		return
	_overtime_accum += dt
	while _overtime_accum >= BalanceConfig.OVERTIME_STEP_SEC:
		_overtime_accum -= BalanceConfig.OVERTIME_STEP_SEC
		overtime_level += 1
		for u in units:
			if float(u["hp"]) > 0.0:
				if float(u.get("shield", 0.0)) > 0.0:
					u["shield"] = float(u["shield"]) * 0.65
					status_changed.emit(str(u["uid"]), "shield", float(u["shield"]))
				var fatigue: float = float(u["max_hp"]) * BalanceConfig.OVERTIME_FATIGUE_HP_RATIO * float(overtime_level)
				_apply_damage(u, fatigue, true, "", Color(1.0, 0.35, 0.35))
		overtime_tick.emit(overtime_level)


func _take_turn(actor: Dictionary) -> void:
	var row_cds: Array[int] = actor["row_cooldowns"]
	for i in range(row_cds.size()):
		if row_cds[i] > 0:
			row_cds[i] -= 1

	var empty_relics: Array[String] = []
	var actor_relics: Array[String] = relics if str(actor["team"]) == "player" else empty_relics
	var eval: Dictionary = GambitEngine.evaluate_unit(actor, units, row_cds, actor_relics)
	if not bool(eval.get("matched", false)):
		actor["atb"] = maxf(0.0, float(actor["atb"]) - 65.0)
		telemetry["waits_executed"] = int(telemetry["waits_executed"]) + 1
		gambit_triggered.emit(str(actor["uid"]), "", -1, "Wait (No Gambit matched)", false)
		return

	var a_def: Dictionary = GambitDB.get_chip(str(eval["action_id"]))
	var atb_cost: float = float(a_def.get("atb_cost", 100.0))
	actor["atb"] = maxf(0.0, float(actor["atb"]) - atb_cost)

	var row_idx: int = int(eval["row_index"])
	var cd: int = int(a_def.get("cooldown", 0))
	if row_idx >= 0 and row_idx < row_cds.size() and cd > 0:
		row_cds[row_idx] = cd + 1  # Decrements at start of next turn

	if str(eval["condition_id"]) == "c_battle_start":
		actor["battle_start_used"] = true

	var charge_sec: float = float(a_def.get("charge_sec", 0.0))
	if charge_sec > 0.0:
		actor["charging_sec"] = charge_sec
		actor["charge_total_sec"] = charge_sec
		actor["pending_charge"] = eval
		charge_started.emit(str(actor["uid"]), str(eval["action_id"]), charge_sec, str(eval["target_uid"]))
		return

	_execute_resolved_gambit(actor, eval, false)


func _execute_resolved_gambit(actor: Dictionary, eval: Dictionary, is_echo: bool) -> void:
	if float(actor["hp"]) <= 0.0:
		return

	var target: Dictionary = get_unit(str(eval["target_uid"]))
	if target.is_empty() or float(target["hp"]) <= 0.0:
		var a_def_fb: Dictionary = GambitDB.get_chip(str(eval["action_id"]))
		target = GambitEngine.select_target(actor, str(eval["target_id"]), a_def_fb, units)
		if target.is_empty():
			return

	var action_id: String = str(eval["action_id"])
	var a_def: Dictionary = GambitDB.get_chip(action_id)
	var power_mult: float = float(eval.get("power_mult", 1.0)) * (0.55 if is_echo else 1.0)
	var overtime_mult: float = 1.0 + float(overtime_level) * BalanceConfig.OVERTIME_DMG_STEP
	var action_color: Color = a_def.get("color", Color.WHITE)

	if not is_echo:
		actor["action_count"] = int(actor["action_count"]) + 1
		telemetry["gambits_fired"] = int(telemetry["gambits_fired"]) + 1
		var rule_key: String = "%s: %s + %s -> %s" % [
			str(actor["name"]),
			str(GambitDB.get_chip(str(eval["target_id"])).get("short", "?")),
			str(GambitDB.get_chip(str(eval["condition_id"])).get("short", "?")),
			str(a_def.get("short", "?")),
		]
		telemetry["gambit_counts"][rule_key] = int(telemetry["gambit_counts"].get(rule_key, 0)) + 1
		gambit_triggered.emit(str(actor["uid"]), str(target["uid"]), int(eval["row_index"]), rule_key, true)

	var kind: String = str(a_def.get("kind", "damage"))
	var stat_key: String = str(a_def.get("stat", "atk"))
	var base_stat: float = float(actor.get(stat_key, 10))
	var might_mult: float = BalanceConfig.MIGHT_DMG_MULT if float(actor.get("might_sec", 0.0)) > 0.0 else 1.0
	var extra_hit_uids: Array[String] = []

	if kind in ["damage", "aoe_cleave", "execute", "interrupt", "lifesteal", "detonate"]:
		var hit_targets: Array[Dictionary] = [target]
		if kind == "aoe_cleave":
			var extra_count: int = int(a_def.get("extra_targets", 1))
			for other in _living_opponents(str(actor["team"]), str(target["uid"])):
				if hit_targets.size() >= 1 + extra_count:
					break
				hit_targets.append(other)
				extra_hit_uids.append(str(other["uid"]))

		action_executed.emit(str(actor["uid"]), str(target["uid"]), action_id, extra_hit_uids)

		for h_idx in range(hit_targets.size()):
			var victim: Dictionary = hit_targets[h_idx]
			var raw: float = base_stat * float(a_def.get("base_mult", 1.0)) * power_mult * might_mult * overtime_mult
			if h_idx > 0:
				raw *= 0.85

			if kind == "execute":
				var missing_ratio: float = clampf(1.0 - float(victim["hp"]) / maxf(1.0, float(victim["max_hp"])), 0.0, 1.0)
				raw *= (1.0 + float(a_def.get("missing_hp_bonus", 0.75)) * missing_ratio)

			if kind == "detonate":
				var stacks: int = int(victim["poison"]) + int(victim["burn"])
				if stacks > 0:
					raw += float(stacks) * float(a_def.get("detonate_per_stack", 7.0)) * power_mult
					victim["poison"] = 0
					victim["burn"] = 0
					status_changed.emit(str(victim["uid"]), "poison", 0.0)
					status_changed.emit(str(victim["uid"]), "burn", 0.0)

			var low_hp_gear: float = float(actor.get("low_hp_bonus", 0.0))
			if low_hp_gear > 0.0 and float(victim["hp"]) < float(victim["max_hp"]) * 0.50:
				raw *= (1.0 + low_hp_gear)

			if float(victim.get("vulnerable_sec", 0.0)) > 0.0:
				raw *= BalanceConfig.VULNERABLE_DMG_MULT

			# Interrupt logic (either Interrupt Bash or Target Charging condition bonus)
			var did_interrupt: bool = false
			if kind == "interrupt" or str(eval["condition_id"]) == "c_target_charging":
				if float(victim.get("charging_sec", 0.0)) > 0.0:
					victim["charging_sec"] = 0.0
					victim["pending_charge"] = {}
					victim["stun_sec"] = maxf(float(victim["stun_sec"]), 1.2)
					raw *= 1.25
					did_interrupt = true
					telemetry["interrupts_landed"] = int(telemetry["interrupts_landed"]) + 1
					charge_interrupted.emit(str(victim["uid"]), str(actor["uid"]))
				if kind == "interrupt":
					victim["atb"] = maxf(0.0, float(victim["atb"]) - float(a_def.get("atb_delay", 45.0)))
					if not did_interrupt:
						victim["stun_sec"] = maxf(float(victim["stun_sec"]), float(a_def.get("stun_sec", 1.0)))

			var mitigated: float = maxf(BalanceConfig.MIN_DAMAGE, raw * BalanceConfig.mitigation_factor(float(victim["def"])))
			var dealt: float = _apply_damage(victim, mitigated, false, str(actor["uid"]), action_color)

			if kind == "lifesteal" and dealt > 0.0:
				var leech_cap: float = float(actor["max_hp"]) * BalanceConfig.LEECH_MAX_HP_RATIO
				var heal_amt: float = minf(leech_cap, dealt * float(a_def.get("leech_ratio", 0.45)))
				_apply_heal(actor, heal_amt, str(actor["uid"]))

			# Action status effects + Gear procs
			var st_name: String = str(a_def.get("apply_status", ""))
			if st_name != "" and float(victim["hp"]) > 0.0:
				_apply_status(victim, st_name, int(a_def.get("status_stacks", 1)))
			if int(actor.get("on_hit_poison", 0)) > 0 and float(victim["hp"]) > 0.0:
				_apply_status(victim, "poison", int(actor["on_hit_poison"]))
			if int(actor.get("on_hit_burn", 0)) > 0 and float(victim["hp"]) > 0.0:
				_apply_status(victim, "burn", int(actor["on_hit_burn"]))

	elif kind == "heal":
		action_executed.emit(str(actor["uid"]), str(target["uid"]), action_id, [])
		var heal_mult: float = 1.0 + float(actor.get("support_mult", 0.0))
		var heal_amt: float = base_stat * float(a_def.get("base_mult", 1.2)) * power_mult * heal_mult
		_apply_heal(target, heal_amt, str(actor["uid"]))
		if bool(a_def.get("cleanse_debuff", false)):
			_cleanse_one_debuff(target)

	elif kind == "shield":
		action_executed.emit(str(actor["uid"]), str(target["uid"]), action_id, [])
		var sh_mult: float = 1.0 + float(actor.get("support_mult", 0.0))
		var sh_amt: float = (base_stat + float(target["def"]) * 0.65) * float(a_def.get("base_mult", 1.25)) * power_mult * sh_mult
		_apply_shield(target, sh_amt, str(actor["uid"]))
		if bool(a_def.get("taunt_on_self", false)) and str(target["uid"]) == str(actor["uid"]):
			actor["taunt_sec"] = BalanceConfig.TAUNT_DUR_SEC
			status_changed.emit(str(actor["uid"]), "taunt", BalanceConfig.TAUNT_DUR_SEC)

	elif kind == "buff":
		action_executed.emit(str(actor["uid"]), str(target["uid"]), action_id, [])
		var buffs: Array = a_def.get("apply_buffs", [])
		for b_name in buffs:
			_apply_status(target, str(b_name), 1)
			if bool(a_def.get("also_self", false)) and str(target["uid"]) != str(actor["uid"]):
				_apply_status(actor, str(b_name), 1)

	elif kind == "surge":
		action_executed.emit(str(actor["uid"]), str(target["uid"]), action_id, [])
		target["atb"] = minf(BalanceConfig.ATB_MAX, float(target["atb"]) + float(a_def.get("atb_boost", 45.0)))
		for b_name in a_def.get("apply_buffs", []):
			_apply_status(target, str(b_name), 1)

	# Echo Circuit gear proc
	var echo_n: int = int(actor.get("echo_every", 0))
	if not is_echo and echo_n > 0 and int(actor["action_count"]) % echo_n == 0 and float(actor["hp"]) > 0.0:
		_execute_resolved_gambit(actor, eval, true)


func _apply_damage(victim: Dictionary, raw_amount: float, is_dot: bool, source_uid: String, color: Color) -> float:
	if float(victim["hp"]) <= 0.0 or raw_amount <= 0.0:
		return 0.0
	var remaining: float = raw_amount
	var sh: float = float(victim.get("shield", 0.0))
	if sh > 0.0 and not is_dot:
		var absorbed: float = minf(sh, remaining)
		victim["shield"] = sh - absorbed
		remaining -= absorbed
		status_changed.emit(str(victim["uid"]), "shield", float(victim["shield"]))
	var hp_dmg: float = minf(float(victim["hp"]), remaining)
	victim["hp"] = maxf(0.0, float(victim["hp"]) - hp_dmg)
	if source_uid != "":
		telemetry["unit_damage"][source_uid] = float(telemetry["unit_damage"].get(source_uid, 0.0)) + raw_amount
	damage_dealt.emit(str(victim["uid"]), raw_amount, is_dot, source_uid, color)
	if float(victim["hp"]) <= 0.0:
		victim["charging_sec"] = 0.0
		victim["pending_charge"] = {}
		unit_died.emit(str(victim["uid"]), str(victim["team"]))
	return raw_amount


func _apply_heal(target: Dictionary, amount: float, source_uid: String) -> void:
	if float(target["hp"]) <= 0.0 or amount <= 0.0:
		return
	var sustain_mult: float = maxf(0.0, 1.0 - float(overtime_level) * BalanceConfig.OVERTIME_SUSTAIN_DECAY)
	var final_amt: float = amount * sustain_mult
	if final_amt <= 0.0:
		return
	var healed: float = minf(float(target["max_hp"]) - float(target["hp"]), final_amt)
	target["hp"] = minf(float(target["max_hp"]), float(target["hp"]) + final_amt)
	if source_uid != "":
		telemetry["unit_healing"][source_uid] = float(telemetry["unit_healing"].get(source_uid, 0.0)) + maxf(healed, final_amt * 0.25)
	heal_applied.emit(str(target["uid"]), final_amt, source_uid)


func _apply_shield(target: Dictionary, amount: float, source_uid: String) -> void:
	if float(target["hp"]) <= 0.0 or amount <= 0.0:
		return
	var sustain_mult: float = maxf(0.0, 1.0 - float(overtime_level) * BalanceConfig.OVERTIME_SUSTAIN_DECAY)
	var final_amt: float = amount * sustain_mult
	if final_amt <= 0.0:
		return
	var cap: float = float(target["max_hp"]) * BalanceConfig.MAX_SHIELD_HP_RATIO
	target["shield"] = minf(cap, float(target["shield"]) + final_amt)
	if source_uid != "":
		telemetry["unit_healing"][source_uid] = float(telemetry["unit_healing"].get(source_uid, 0.0)) + final_amt * 0.65
	shield_applied.emit(str(target["uid"]), final_amt, source_uid)


func _apply_status(target: Dictionary, status_name: String, stacks: int) -> void:
	match status_name:
		"poison":
			target["poison"] = mini(BalanceConfig.MAX_POISON_STACKS, int(target["poison"]) + stacks)
			status_changed.emit(str(target["uid"]), "poison", float(target["poison"]))
		"burn":
			target["burn"] = mini(BalanceConfig.MAX_BURN_STACKS, int(target["burn"]) + stacks)
			status_changed.emit(str(target["uid"]), "burn", float(target["burn"]))
		"vulnerable":
			target["vulnerable_sec"] = BalanceConfig.VULNERABLE_DUR_SEC
			status_changed.emit(str(target["uid"]), "vulnerable", BalanceConfig.VULNERABLE_DUR_SEC)
		"chill":
			target["chill_sec"] = BalanceConfig.CHILL_DUR_SEC
			status_changed.emit(str(target["uid"]), "chill", BalanceConfig.CHILL_DUR_SEC)
		"haste":
			target["haste_sec"] = BalanceConfig.HASTE_DUR_SEC
			status_changed.emit(str(target["uid"]), "haste", BalanceConfig.HASTE_DUR_SEC)
		"might":
			target["might_sec"] = BalanceConfig.MIGHT_DUR_SEC
			status_changed.emit(str(target["uid"]), "might", BalanceConfig.MIGHT_DUR_SEC)


func _cleanse_one_debuff(target: Dictionary) -> void:
	if int(target["poison"]) > 0:
		target["poison"] = 0
		status_changed.emit(str(target["uid"]), "poison", 0.0)
	elif int(target["burn"]) > 0:
		target["burn"] = 0
		status_changed.emit(str(target["uid"]), "burn", 0.0)
	elif float(target["vulnerable_sec"]) > 0.0:
		target["vulnerable_sec"] = 0.0
		status_changed.emit(str(target["uid"]), "vulnerable", 0.0)
	elif float(target["chill_sec"]) > 0.0:
		target["chill_sec"] = 0.0
		status_changed.emit(str(target["uid"]), "chill", 0.0)


func _living_opponents(actor_team: String, exclude_uid: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in units:
		if str(u["team"]) != actor_team and float(u["hp"]) > 0.0 and str(u["uid"]) != exclude_uid:
			out.append(u)
	return out


func get_unit(uid: String) -> Dictionary:
	for u in units:
		if str(u["uid"]) == uid:
			return u
	return {}


func _team_alive_hp(team: String) -> float:
	var total: float = 0.0
	for u in units:
		if str(u["team"]) == team and float(u["hp"]) > 0.0:
			total += float(u["hp"])
	return total


func _team_alive_count(team: String) -> int:
	var cnt: int = 0
	for u in units:
		if str(u["team"]) == team and float(u["hp"]) > 0.0:
			cnt += 1
	return cnt


func _check_battle_end() -> bool:
	if is_finished:
		return true
	var p_alive: int = _team_alive_count("player")
	var e_alive: int = _team_alive_count("enemy")
	if p_alive == 0 or e_alive == 0:
		is_finished = true
		victory = e_alive == 0 and p_alive > 0
		telemetry["duration_sec"] = elapsed_sec
		battle_ended.emit(victory, telemetry)
		return true
	return false
