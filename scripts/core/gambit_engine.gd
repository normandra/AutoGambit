class_name GambitEngine
extends RefCounted

## Top-to-bottom FF12-style Gambit evaluator & plain-English translator.

static func resolve_hero_rows(unit: Dictionary, run_state: RunState) -> Array[Dictionary]:
	var resolved: Array[Dictionary] = []
	var rows: Array = unit.get("gambit_rows", [])
	for r in rows:
		var t_inst: int = int(r.get("target", 0))
		var c_inst: int = int(r.get("condition", 0))
		var a_inst: int = int(r.get("action", 0))
		var t_chip: Dictionary = run_state.get_chip_instance(t_inst)
		var c_chip: Dictionary = run_state.get_chip_instance(c_inst)
		var a_chip: Dictionary = run_state.get_chip_instance(a_inst)
		var upg_count: int = 0
		if not t_chip.is_empty() and bool(t_chip.get("upgraded", false)):
			upg_count += 1
		if not c_chip.is_empty() and bool(c_chip.get("upgraded", false)):
			upg_count += 1
		if not a_chip.is_empty() and bool(a_chip.get("upgraded", false)):
			upg_count += 1
		resolved.append({
			"target": str(t_chip.get("gambit_id", "")),
			"condition": str(c_chip.get("gambit_id", "")),
			"action": str(a_chip.get("gambit_id", "")),
			"upgraded_slots": upg_count,
			"enabled": bool(r.get("enabled", true)),
		})
	return resolved


static func resolve_enemy_rows(raw_rows: Array) -> Array[Dictionary]:
	var resolved: Array[Dictionary] = []
	for r in raw_rows:
		resolved.append({
			"target": str(r.get("target", "")),
			"condition": str(r.get("condition", "")),
			"action": str(r.get("action", "")),
			"upgraded_slots": 0,
		})
	return resolved


static func evaluate_unit(actor: Dictionary, all_units: Array[Dictionary], row_cooldowns: Array[int], relics: Array[String] = []) -> Dictionary:
	var rows: Array = actor.get("resolved_rows", [])
	for idx in range(rows.size()):
		if idx < row_cooldowns.size() and row_cooldowns[idx] > 0:
			continue
		var row: Dictionary = rows[idx]
		if not bool(row.get("enabled", true)):
			continue
		var t_id: String = str(row.get("target", ""))
		var c_id: String = str(row.get("condition", ""))
		var a_id: String = str(row.get("action", ""))
		if t_id == "" or c_id == "" or a_id == "":
			continue

		var t_def: Dictionary = GambitDB.get_chip(t_id)
		var c_def: Dictionary = GambitDB.get_chip(c_id)
		var a_def: Dictionary = GambitDB.get_chip(a_id)
		if t_def.is_empty() or c_def.is_empty() or a_def.is_empty():
			continue

		if not is_scope_compatible(t_def, a_def):
			continue

		var target: Dictionary = select_target(actor, t_id, a_def, all_units)
		if target.is_empty():
			continue

		if not check_condition(actor, target, c_id, all_units):
			continue

		var mult: float = float(t_def.get("power_mult", 1.0)) * float(c_def.get("power_mult", 1.0))
		var upg_slots: int = int(row.get("upgraded_slots", 0))
		if upg_slots > 0:
			mult *= pow(BalanceConfig.UPGRADE_POWER_MULT, float(upg_slots))
		if idx == 0 and relics.has("relic_tactician_compass"):
			mult *= (1.0 + float(ItemDB.get_relic("relic_tactician_compass").get("first_row_mult", 0.22)))
		if c_id != "c_always" and relics.has("relic_synergy_prism"):
			mult *= (1.0 + float(ItemDB.get_relic("relic_synergy_prism").get("non_always_mult", 0.20)))

		return {
			"matched": true,
			"row_index": idx,
			"target_id": t_id,
			"condition_id": c_id,
			"action_id": a_id,
			"target_uid": str(target["uid"]),
			"power_mult": mult,
		}

	return {"matched": false}


static func is_scope_compatible(t_def: Dictionary, a_def: Dictionary) -> bool:
	var t_team: String = str(t_def.get("team", ""))
	var a_scope: String = str(a_def.get("target_scope", ""))
	if a_scope == "enemy":
		return t_team == "enemy"
	if a_scope == "ally":
		return t_team == "ally" or t_team == "self"
	return true


static func select_target(actor: Dictionary, target_id: String, action_def: Dictionary, all_units: Array[Dictionary]) -> Dictionary:
	var actor_team: String = str(actor["team"])
	var t_def: Dictionary = GambitDB.get_chip(target_id)
	var want_team: String = str(t_def.get("team", "enemy"))
	if want_team == "self":
		return actor if float(actor["hp"]) > 0.0 else {}

	var candidates: Array[Dictionary] = []
	for u in all_units:
		if float(u["hp"]) <= 0.0:
			continue
		var is_ally: bool = str(u["team"]) == actor_team
		if want_team == "ally" and is_ally:
			candidates.append(u)
		elif want_team == "enemy" and not is_ally:
			candidates.append(u)

	if candidates.is_empty():
		return {}

	if want_team == "enemy":
		var ignores_taunt: bool = bool(action_def.get("ignores_taunt", false))
		var taunters: Array[Dictionary] = []
		if not ignores_taunt and target_id in ["t_nearest_enemy", "t_lowest_hp_enemy", "t_highest_atk_enemy", "t_farthest_enemy"]:
			for c in candidates:
				if float(c.get("taunt_sec", 0.0)) > 0.0:
					taunters.append(c)
		var pool: Array[Dictionary] = taunters if not taunters.is_empty() else candidates

		match target_id:
			"t_nearest_enemy":
				return _pick_nearest(actor, pool)
			"t_lowest_hp_enemy":
				pool.sort_custom(func(a, b): return float(a["hp"]) < float(b["hp"]))
				return pool[0]
			"t_highest_atk_enemy":
				pool.sort_custom(func(a, b): return maxi(int(a["atk"]), int(a["mnd"])) > maxi(int(b["atk"]), int(b["mnd"])))
				return pool[0]
			"t_farthest_enemy":
				return _pick_farthest(actor, pool)
			"t_boss_elite":
				for c in candidates:
					if bool(c.get("is_boss", false)) or bool(c.get("is_elite", false)):
						return c
				return {}
			"t_status_enemy":
				for c in candidates:
					if _has_negative_status(c):
						return c
				return {}
			"t_charging_enemy":
				for c in candidates:
					if float(c.get("charging_sec", 0.0)) > 0.0:
						return c
				return {}
		return candidates[0]

	# Ally targeting
	match target_id:
		"t_lowest_hp_ally":
			candidates.sort_custom(func(a, b): return (float(a["hp"]) / maxf(1.0, float(a["max_hp"]))) < (float(b["hp"]) / maxf(1.0, float(b["max_hp"]))))
			return candidates[0]
		"t_frontline_ally":
			candidates.sort_custom(func(a, b):
				if actor_team == "player":
					return int(a["grid_pos"].x) > int(b["grid_pos"].x)
				return int(a["grid_pos"].x) < int(b["grid_pos"].x)
			)
			return candidates[0]

	return candidates[0]


static func _pick_nearest(actor: Dictionary, pool: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = pool[0]
	var best_score: float = _formation_dist(actor, best)
	for i in range(1, pool.size()):
		var d: float = _formation_dist(actor, pool[i])
		if d < best_score:
			best_score = d
			best = pool[i]
	return best


static func _pick_farthest(actor: Dictionary, pool: Array[Dictionary]) -> Dictionary:
	var best: Dictionary = pool[0]
	var best_score: float = _formation_dist(actor, best)
	for i in range(1, pool.size()):
		var d: float = _formation_dist(actor, pool[i])
		if d > best_score:
			best_score = d
			best = pool[i]
	return best


static func _formation_dist(a: Dictionary, b: Dictionary) -> float:
	var ax: float = float(a["grid_pos"].x) if str(a["team"]) == "player" else float(a["grid_pos"].x) + 3.5
	var bx: float = float(b["grid_pos"].x) if str(b["team"]) == "player" else float(b["grid_pos"].x) + 3.5
	var dy: float = absf(float(a["grid_pos"].y) - float(b["grid_pos"].y))
	return absf(ax - bx) + dy * 0.25


static func _has_negative_status(u: Dictionary) -> bool:
	return int(u.get("poison", 0)) > 0 or int(u.get("burn", 0)) > 0 or float(u.get("vulnerable_sec", 0.0)) > 0.0 or float(u.get("chill_sec", 0.0)) > 0.0


static func check_condition(actor: Dictionary, target: Dictionary, cond_id: String, all_units: Array[Dictionary]) -> bool:
	match cond_id:
		"c_always":
			return true
		"c_target_hp_full":
			return float(target["hp"]) >= float(target["max_hp"]) * 0.98
		"c_target_hp_below_50":
			return float(target["hp"]) < float(target["max_hp"]) * 0.50
		"c_target_hp_below_30":
			return float(target["hp"]) < float(target["max_hp"]) * 0.30
		"c_self_no_shield":
			return float(actor.get("shield", 0.0)) <= 0.1
		"c_self_hp_below_55":
			return float(actor["hp"]) < float(actor["max_hp"]) * 0.55
		"c_target_has_status":
			return _has_negative_status(target)
		"c_target_charging":
			return float(target.get("charging_sec", 0.0)) > 0.0
		"c_battle_start":
			return not bool(actor.get("battle_start_used", false))
		"c_every_3rd":
			return (int(actor.get("action_count", 0)) + 1) % 3 == 0
		"c_enemies_gte_2":
			var opp_count: int = 0
			for u in all_units:
				if str(u["team"]) != str(actor["team"]) and float(u["hp"]) > 0.0:
					opp_count += 1
			return opp_count >= 2
		"c_allies_healthy":
			for u in all_units:
				if str(u["team"]) == str(actor["team"]) and float(u["hp"]) > 0.0:
					if float(u["hp"]) <= float(u["max_hp"]) * 0.65:
						return false
			return true
	return false


static func describe_ids(target_id: String, cond_id: String, action_id: String) -> String:
	var t_name: String = str(GambitDB.get_chip(target_id).get("name", "[No Target]"))
	var c_name: String = str(GambitDB.get_chip(cond_id).get("name", "[No Condition]"))
	var a_name: String = str(GambitDB.get_chip(action_id).get("name", "[No Action]"))
	if target_id == "" or cond_id == "" or action_id == "":
		return "Incomplete row (%s / %s -> %s) — ignored in battle." % [t_name, c_name, a_name]
	var t_def: Dictionary = GambitDB.get_chip(target_id)
	var a_def: Dictionary = GambitDB.get_chip(action_id)
	if not is_scope_compatible(t_def, a_def):
		return "Mismatch: %s cannot target %s!" % [a_name, t_name]
	return "If %s & %s -> cast %s" % [t_name, c_name, a_name]
