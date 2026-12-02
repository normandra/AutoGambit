class_name RunState
extends RefCounted

## Holds complete roguelike run progression, party roster, Gambit chip bag, Gear & Relics.

var seed_value: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var act_number: int = 1
var floor_index: int = 0
var gold: int = BalanceConfig.STARTING_GOLD
var current_node_id: String = ""
var map_floors: Array[Array] = []
var cleared_node_ids: Array[String] = []
var used_event_ids: Array[String] = []

var party: Array[Dictionary] = []
var gambit_bag: Array[Dictionary] = []
var gear_bag: Array[String] = []
var relic_ids: Array[String] = []

var _next_chip_id: int = 1
var _next_unit_uid: int = 1

var stats: Dictionary = {
	"battles_won": 0,
	"elites_won": 0,
	"bosses_won": 0,
	"gambits_fired": 0,
	"interrupts_landed": 0,
	"unit_damage": {},
	"unit_healing": {},
	"gambit_counts": {},
}


func create_new_run(p_seed: int = 0) -> void:
	seed_value = p_seed if p_seed != 0 else int(Time.get_unix_time_from_system()) & 0x7FFFFFFF
	rng.seed = seed_value
	act_number = 1
	floor_index = 0
	gold = BalanceConfig.STARTING_GOLD
	current_node_id = ""
	cleared_node_ids.clear()
	used_event_ids.clear()
	party.clear()
	gambit_bag.clear()
	gear_bag.clear()
	relic_ids.clear()
	_next_chip_id = 1
	_next_unit_uid = 1
	stats = {
		"battles_won": 0,
		"elites_won": 0,
		"bosses_won": 0,
		"gambits_fired": 0,
		"interrupts_landed": 0,
		"unit_damage": {},
		"unit_healing": {},
		"gambit_counts": {},
	}

	# Recruit starting duo: Sir Aldric & Lyra
	recruit_unit("hero_aldric", true)
	recruit_unit("hero_lyra", true)

	# Provide small starter tactical flexibility in bag
	add_gambit_chip("t_nearest_enemy", false)
	add_gambit_chip("c_target_hp_full", false)
	add_gambit_chip("a_heavy_cleave", false)

	generate_act_map()


func generate_act_map() -> void:
	map_floors = MapGenerator.generate(rng)
	current_node_id = ""


func advance_to_next_act() -> void:
	act_number += 1
	floor_index = 0
	for u in party:
		u["hp"] = int(u["max_hp"])
	generate_act_map()


func add_gambit_chip(gambit_id: String, upgraded: bool = false) -> int:
	var info: Dictionary = GambitDB.get_chip(gambit_id)
	if info.is_empty():
		return 0
	var inst_id: int = _next_chip_id
	_next_chip_id += 1
	gambit_bag.append({
		"inst_id": inst_id,
		"gambit_id": gambit_id,
		"category": str(info.get("category", "")),
		"upgraded": upgraded,
	})
	return inst_id


func get_chip_instance(inst_id: int) -> Dictionary:
	for chip in gambit_bag:
		if int(chip["inst_id"]) == inst_id:
			return chip
	return {}


func find_chip_owner(inst_id: int) -> Dictionary:
	if inst_id <= 0:
		return {}
	for u in party:
		var rows: Array = u.get("gambit_rows", [])
		for r in range(rows.size()):
			var row: Dictionary = rows[r]
			for slot in ["target", "condition", "action"]:
				if int(row.get(slot, 0)) == inst_id:
					return {"unit_uid": str(u["uid"]), "unit_name": str(u["name"]), "row": r, "slot": slot}
	return {}


func recruit_unit(hero_id: String, free: bool = true) -> Dictionary:
	if party.size() >= BalanceConfig.MAX_PARTY_SIZE:
		return {}
	var base: Dictionary = UnitDB.get_hero(hero_id)
	if base.is_empty():
		return {}
	for existing in party:
		if str(existing["hero_id"]) == hero_id:
			return {}

	var uid: String = "hero_%d" % _next_unit_uid
	_next_unit_uid += 1

	var chosen_pos: Vector2i = base.get("default_pos", Vector2i(1, 1))
	if is_grid_occupied(chosen_pos):
		chosen_pos = _find_free_grid_pos()

	var unit: Dictionary = {
		"uid": uid,
		"hero_id": hero_id,
		"name": str(base["name"]),
		"role": str(base["role"]),
		"portrait": str(base.get("portrait", "")),
		"model_key": str(base["model_key"]),
		"weapon_key": str(base.get("weapon_key", "")),
		"shield_key": str(base.get("shield_key", "")),
		"accent_color": base["accent_color"],
		"scale": float(base.get("scale", 1.0)),
		"hp": int(base["hp"]),
		"max_hp": int(base["hp"]),
		"atk": int(base["atk"]),
		"mnd": int(base["mnd"]),
		"def": int(base["def"]),
		"spd": int(base["spd"]),
		"grid_pos": chosen_pos,
		"base_rows": BalanceConfig.BASE_GAMBIT_ROWS,
		"gambit_rows": [],
		"gear_ids": [],
	}

	var starter_rows: Array = base.get("starter_rows", [])
	for r_data in starter_rows:
		var t_id: int = add_gambit_chip(str(r_data["target"]), false)
		var c_id: int = add_gambit_chip(str(r_data["condition"]), false)
		var a_id: int = add_gambit_chip(str(r_data["action"]), false)
		unit["gambit_rows"].append({"target": t_id, "condition": c_id, "action": a_id, "enabled": true})

	party.append(unit)
	sync_unit_rows(unit)
	return unit


func _find_free_grid_pos() -> Vector2i:
	for x in [2, 1, 0]:
		for y in [1, 0, 2]:
			var pos := Vector2i(x, y)
			if not is_grid_occupied(pos):
				return pos
	return Vector2i(0, 0)


func is_grid_occupied(pos: Vector2i, ignore_uid: String = "") -> bool:
	for u in party:
		if str(u["uid"]) == ignore_uid:
			continue
		if u["grid_pos"] == pos:
			return true
	return false


func get_unit_by_uid(uid: String) -> Dictionary:
	for u in party:
		if str(u["uid"]) == uid:
			return u
	return {}


func get_effective_max_rows(unit: Dictionary) -> int:
	var rows: int = int(unit.get("base_rows", BalanceConfig.BASE_GAMBIT_ROWS))
	for rid in relic_ids:
		var r: Dictionary = ItemDB.get_relic(rid)
		rows += int(r.get("extra_party_rows", 0))
	for gid in unit.get("gear_ids", []):
		var g: Dictionary = ItemDB.get_gear(gid)
		rows += int(g.get("extra_gambit_rows", 0))
	return clampi(rows, BalanceConfig.BASE_GAMBIT_ROWS, BalanceConfig.MAX_GAMBIT_ROWS)


func sync_unit_rows(unit: Dictionary) -> void:
	var target_rows: int = get_effective_max_rows(unit)
	var rows: Array = unit.get("gambit_rows", [])
	while rows.size() < target_rows:
		rows.append({"target": 0, "condition": 0, "action": 0, "enabled": true})
	while rows.size() > target_rows:
		rows.pop_back()
	for r in rows:
		if not r.has("enabled"):
			r["enabled"] = true


func sync_all_party_rows() -> void:
	for u in party:
		sync_unit_rows(u)


func get_effective_stats(unit: Dictionary) -> Dictionary:
	var max_hp: int = int(unit["max_hp"])
	var atk: int = int(unit["atk"])
	var mnd: int = int(unit["mnd"])
	var def_val: int = int(unit["def"])
	var spd: int = int(unit["spd"])
	var on_hit_poison: int = 0
	var on_hit_burn: int = 0
	var low_hp_bonus: float = 0.0
	var support_mult: float = 0.0
	var echo_every: int = 0

	for gid in unit.get("gear_ids", []):
		var g: Dictionary = ItemDB.get_gear(gid)
		if g.is_empty():
			continue
		var st: Dictionary = g.get("stats", {})
		max_hp += int(st.get("max_hp", 0))
		atk += int(st.get("atk", 0))
		mnd += int(st.get("mnd", 0))
		def_val += int(st.get("def", 0))
		spd += int(st.get("spd", 0))
		on_hit_poison += int(g.get("on_hit_poison", 0))
		on_hit_burn += int(g.get("on_hit_burn", 0))
		low_hp_bonus += float(g.get("low_hp_bonus", 0.0))
		support_mult += float(g.get("support_mult", 0.0))
		var e: int = int(g.get("echo_every", 0))
		if e > 0:
			echo_every = e if echo_every == 0 else mini(echo_every, e)

	return {
		"max_hp": max_hp,
		"atk": atk,
		"mnd": mnd,
		"def": def_val,
		"spd": spd,
		"max_rows": get_effective_max_rows(unit),
		"on_hit_poison": on_hit_poison,
		"on_hit_burn": on_hit_burn,
		"low_hp_bonus": low_hp_bonus,
		"support_mult": support_mult,
		"echo_every": echo_every,
	}


func assign_chip_to_slot(unit_uid: String, row_idx: int, slot_type: String, chip_inst_id: int) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty():
		return false
	var rows: Array = unit.get("gambit_rows", [])
	if row_idx < 0 or row_idx >= rows.size():
		return false
	if chip_inst_id > 0:
		var chip: Dictionary = get_chip_instance(chip_inst_id)
		if chip.is_empty() or str(chip["category"]) != slot_type:
			return false
		# Unequip from previous location cleanly
		for other_u in party:
			var other_rows: Array = other_u.get("gambit_rows", [])
			for r in range(other_rows.size()):
				if int(other_rows[r].get(slot_type, 0)) == chip_inst_id:
					other_rows[r][slot_type] = 0
	rows[row_idx][slot_type] = chip_inst_id
	return true


func reorder_gambit_row(unit_uid: String, row_idx: int, delta: int) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty():
		return false
	var rows: Array = unit.get("gambit_rows", [])
	var target_idx: int = row_idx + delta
	if row_idx < 0 or row_idx >= rows.size() or target_idx < 0 or target_idx >= rows.size():
		return false
	var tmp: Dictionary = rows[row_idx]
	rows[row_idx] = rows[target_idx]
	rows[target_idx] = tmp
	return true


func move_gambit_row(unit_uid: String, from_idx: int, to_idx: int) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty():
		return false
	var rows: Array = unit.get("gambit_rows", [])
	if from_idx < 0 or from_idx >= rows.size() or to_idx < 0 or to_idx >= rows.size():
		return false
	if from_idx == to_idx:
		return true
	var moving: Dictionary = rows[from_idx]
	rows.remove_at(from_idx)
	rows.insert(to_idx, moving)
	return true


func toggle_gambit_row_enabled(unit_uid: String, row_idx: int) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty():
		return false
	var rows: Array = unit.get("gambit_rows", [])
	if row_idx < 0 or row_idx >= rows.size():
		return false
	rows[row_idx]["enabled"] = not bool(rows[row_idx].get("enabled", true))
	return true


func upgrade_chip(chip_inst_id: int) -> bool:
	for chip in gambit_bag:
		if int(chip["inst_id"]) == chip_inst_id:
			if bool(chip["upgraded"]):
				return false
			chip["upgraded"] = true
			return true
	return false


func salvage_chip(chip_inst_id: int) -> int:
	var owner: Dictionary = find_chip_owner(chip_inst_id)
	if not owner.is_empty():
		var u: Dictionary = get_unit_by_uid(str(owner["unit_uid"]))
		if not u.is_empty():
			u["gambit_rows"][int(owner["row"])][str(owner["slot"])] = 0
	for i in range(gambit_bag.size()):
		if int(gambit_bag[i]["inst_id"]) == chip_inst_id:
			var def: Dictionary = GambitDB.get_chip(str(gambit_bag[i]["gambit_id"]))
			var refund: int = BalanceConfig.get_salvage_value(str(def.get("rarity", "common")), bool(gambit_bag[i]["upgraded"]))
			gambit_bag.remove_at(i)
			gold += refund
			return refund
	return 0


func add_gambit_row(unit_uid: String) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty():
		return false
	if int(unit.get("base_rows", BalanceConfig.BASE_GAMBIT_ROWS)) >= BalanceConfig.MAX_GAMBIT_ROWS:
		return false
	unit["base_rows"] = int(unit.get("base_rows", BalanceConfig.BASE_GAMBIT_ROWS)) + 1
	sync_unit_rows(unit)
	return true


func equip_gear(unit_uid: String, slot_idx: int, gear_id: String) -> bool:
	var unit: Dictionary = get_unit_by_uid(unit_uid)
	if unit.is_empty() or slot_idx < 0 or slot_idx >= BalanceConfig.MAX_GEAR_SLOTS:
		return false
	var old_eff: Dictionary = get_effective_stats(unit)
	var equipped: Array = unit.get("gear_ids", [])

	if gear_id == "":
		if slot_idx < equipped.size():
			var removed: String = str(equipped[slot_idx])
			equipped.remove_at(slot_idx)
			gear_bag.append(removed)
	else:
		var bag_idx: int = gear_bag.find(gear_id)
		if bag_idx == -1:
			return false
		gear_bag.remove_at(bag_idx)
		if slot_idx < equipped.size():
			gear_bag.append(str(equipped[slot_idx]))
			equipped[slot_idx] = gear_id
		else:
			equipped.append(gear_id)

	var new_eff: Dictionary = get_effective_stats(unit)
	var hp_diff: int = int(new_eff["max_hp"]) - int(old_eff["max_hp"])
	if hp_diff > 0:
		unit["hp"] = mini(int(new_eff["max_hp"]), int(unit["hp"]) + hp_diff)
	else:
		unit["hp"] = mini(int(new_eff["max_hp"]), int(unit["hp"]))
	sync_unit_rows(unit)
	return true


func add_relic(relic_id: String) -> bool:
	if relic_ids.has(relic_id) or ItemDB.get_relic(relic_id).is_empty():
		return false
	relic_ids.append(relic_id)
	sync_all_party_rows()
	return true


func has_relic(relic_id: String) -> bool:
	return relic_ids.has(relic_id)


func heal_party(ratio: float) -> void:
	for u in party:
		var eff: Dictionary = get_effective_stats(u)
		var max_hp: int = int(eff["max_hp"])
		var cur_hp: int = int(u["hp"])
		if cur_hp <= 0:
			cur_hp = maxi(1, int(round(float(max_hp) * 0.25)))
		var amt: int = maxi(1, int(round(float(max_hp) * ratio)))
		u["hp"] = mini(max_hp, cur_hp + amt)


func apply_starter_kit(kit_id: String) -> void:
	match kit_id:
		"venom":
			var a := add_gambit_chip("a_venom_dart", false)
			var t := add_gambit_chip("t_status_enemy", false)
			var c := add_gambit_chip("c_target_has_status", false)
			add_gambit_chip("a_detonate", false)
			if party.size() >= 2:
				assign_chip_to_slot(str(party[1]["uid"]), 1, "action", a)
				assign_chip_to_slot(str(party[1]["uid"]), 2, "target", t)
				assign_chip_to_slot(str(party[1]["uid"]), 2, "condition", c)
			gold += 15
		"breaker":
			var t := add_gambit_chip("t_charging_enemy", false)
			var c := add_gambit_chip("c_target_charging", false)
			var a := add_gambit_chip("a_interrupt_bash", false)
			add_gambit_chip("a_sunder", false)
			if party.size() >= 1:
				assign_chip_to_slot(str(party[0]["uid"]), 2, "target", t)
				assign_chip_to_slot(str(party[0]["uid"]), 2, "condition", c)
				assign_chip_to_slot(str(party[0]["uid"]), 2, "action", a)
			gold += 15
		"arcane":
			var c := add_gambit_chip("c_enemies_gte_2", false)
			var a1 := add_gambit_chip("a_heavy_cleave", false)
			var a2 := add_gambit_chip("a_battle_cry", false)
			add_gambit_chip("c_battle_start", false)
			if party.size() >= 1:
				assign_chip_to_slot(str(party[0]["uid"]), 1, "condition", c)
				assign_chip_to_slot(str(party[0]["uid"]), 1, "action", a1)
			if party.size() >= 2:
				assign_chip_to_slot(str(party[1]["uid"]), 2, "action", a2)
			gold += 15


func get_node_by_id(node_id: String) -> Dictionary:
	for fl in map_floors:
		for n in fl:
			if str(n["id"]) == node_id:
				return n
	return {}


func get_selectable_node_ids() -> Array[String]:
	var out: Array[String] = []
	if map_floors.is_empty():
		return out
	if current_node_id == "":
		for n in map_floors[0]:
			out.append(str(n["id"]))
		return out
	var cur: Dictionary = get_node_by_id(current_node_id)
	for nxt in cur.get("next", []):
		out.append(str(nxt))
	return out


func move_hero_tile(unit_uid: String, target_pos: Vector2i) -> bool:
	var actor: Dictionary = get_unit_by_uid(unit_uid)
	if actor.is_empty():
		return false
	if target_pos.x < 0 or target_pos.x > 2 or target_pos.y < 0 or target_pos.y > 2:
		return false
	var old_pos: Vector2i = actor["grid_pos"]
	if old_pos == target_pos:
		return true
	for other in party:
		if str(other["uid"]) != unit_uid and other["grid_pos"] == target_pos:
			other["grid_pos"] = old_pos
			break
	actor["grid_pos"] = target_pos
	return true


func record_battle_telemetry(sim_summary: Dictionary, is_elite: bool, is_boss: bool) -> void:
	stats["battles_won"] = int(stats["battles_won"]) + 1
	if is_elite:
		stats["elites_won"] = int(stats["elites_won"]) + 1
	if is_boss:
		stats["bosses_won"] = int(stats["bosses_won"]) + 1
	stats["gambits_fired"] = int(stats["gambits_fired"]) + int(sim_summary.get("gambits_fired", 0))
	stats["interrupts_landed"] = int(stats["interrupts_landed"]) + int(sim_summary.get("interrupts_landed", 0))

	var dmg_map: Dictionary = sim_summary.get("unit_damage", {})
	for k in dmg_map.keys():
		stats["unit_damage"][k] = float(stats["unit_damage"].get(k, 0.0)) + float(dmg_map[k])

	var heal_map: Dictionary = sim_summary.get("unit_healing", {})
	for k in heal_map.keys():
		stats["unit_healing"][k] = float(stats["unit_healing"].get(k, 0.0)) + float(heal_map[k])

	var g_map: Dictionary = sim_summary.get("gambit_counts", {})
	for k in g_map.keys():
		stats["gambit_counts"][k] = int(stats["gambit_counts"].get(k, 0)) + int(g_map[k])
