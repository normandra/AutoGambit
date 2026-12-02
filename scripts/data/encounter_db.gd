class_name EncounterDB
extends RefCounted

## Generates floor-appropriate enemy formations for Battles, Elites, and Bosses.

const FLOOR1_POOLS: Array[Array] = [
	[
		{"enemy_id": "goblin_raider", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "goblin_raider", "grid_pos": Vector2i(1, 2)},
	],
	[
		{"enemy_id": "goblin_raider", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 0)},
	],
]

const EARLY_POOLS: Array[Array] = [
	[
		{"enemy_id": "orc_grunt", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "goblin_raider", "grid_pos": Vector2i(1, 0)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 2)},
	],
	[
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 0)},
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 1)},
	],
	[
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 0)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 2)},
	],
]

const MID_POOLS: Array[Array] = [
	[
		{"enemy_id": "orc_grunt", "grid_pos": Vector2i(0, 0)},
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 1)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 0)},
	],
	[
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "orc_grunt", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 0)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 2)},
	],
]

const LATE_POOLS: Array[Array] = [
	[
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 0)},
		{"enemy_id": "orc_grunt", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(1, 1)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 0)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 2)},
	],
	[
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 0)},
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 1)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 2)},
	],
]

const ELITE_POOLS: Array[Array] = [
	[
		{"enemy_id": "orc_warchief", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "goblin_raider", "grid_pos": Vector2i(1, 0)},
		{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 2)},
	],
	[
		{"enemy_id": "vampire_lord", "grid_pos": Vector2i(0, 1)},
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 2)},
		{"enemy_id": "bone_archer", "grid_pos": Vector2i(2, 0)},
	],
	[
		{"enemy_id": "bone_necromancer", "grid_pos": Vector2i(2, 1)},
		{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 0)},
		{"enemy_id": "crypt_ghoul", "grid_pos": Vector2i(0, 2)},
	],
]

const BOSS_ENCOUNTER: Array = [
	{"enemy_id": "iron_sovereign", "grid_pos": Vector2i(0, 1)},
	{"enemy_id": "shield_skeleton", "grid_pos": Vector2i(0, 2)},
	{"enemy_id": "hex_acolyte", "grid_pos": Vector2i(2, 0)},
]


static func build_encounter(floor_index: int, node_type: String, act_number: int, rng: RandomNumberGenerator) -> Dictionary:
	var template: Array = []
	var title: String = "Dungeon Skirmish"
	if node_type == "boss":
		template = BOSS_ENCOUNTER
		title = "Act %d Boss: The Iron Sovereign" % act_number
	elif node_type == "elite":
		template = ELITE_POOLS[rng.randi() % ELITE_POOLS.size()]
		title = "Elite Ambush"
	elif floor_index <= 1:
		template = FLOOR1_POOLS[rng.randi() % FLOOR1_POOLS.size()]
		title = "Gatehouse Guard"
	elif floor_index <= 4:
		template = EARLY_POOLS[rng.randi() % EARLY_POOLS.size()]
		title = "Crypt Patrol"
	elif floor_index <= 7:
		template = MID_POOLS[rng.randi() % MID_POOLS.size()]
		title = "Vault Defenders"
	else:
		template = LATE_POOLS[rng.randi() % LATE_POOLS.size()]
		title = "Citadel Vanguard"

	var act_hp_scale: float = pow(BalanceConfig.ENDLESS_ACT_HP_MULT, maxf(0.0, float(act_number - 1)))
	var act_atk_scale: float = pow(BalanceConfig.ENDLESS_ACT_ATK_MULT, maxf(0.0, float(act_number - 1)))
	var floor_hp_scale: float = (1.0 + 0.08 * float(maxi(0, floor_index - 1))) * act_hp_scale
	var floor_atk_scale: float = (1.0 + 0.05 * float(maxi(0, floor_index - 1))) * act_atk_scale

	var enemies: Array[Dictionary] = []
	for i in range(template.size()):
		var entry: Dictionary = template[i]
		var eid: String = str(entry["enemy_id"])
		var base: Dictionary = UnitDB.get_enemy(eid)
		if base.is_empty():
			continue
		var scaled_hp: int = int(round(float(base["hp"]) * floor_hp_scale))
		var scaled_atk: int = int(round(float(base["atk"]) * floor_atk_scale))
		var scaled_mnd: int = int(round(float(base["mnd"]) * floor_atk_scale))
		enemies.append({
			"uid": "enemy_%d_%d" % [floor_index, i],
			"enemy_id": eid,
			"name": str(base["name"]),
			"role": str(base["role"]),
			"model_key": str(base["model_key"]),
			"weapon_key": str(base.get("weapon_key", "")),
			"shield_key": str(base.get("shield_key", "")),
			"accent_color": base["accent_color"],
			"scale": float(base.get("scale", 1.0)),
			"is_elite": bool(base.get("is_elite", false)),
			"is_boss": bool(base.get("is_boss", false)),
			"hp": scaled_hp,
			"max_hp": scaled_hp,
			"atk": scaled_atk,
			"mnd": scaled_mnd,
			"def": int(base["def"]),
			"spd": int(base["spd"]),
			"grid_pos": entry["grid_pos"],
			"rows": base["rows"].duplicate(true),
		})

	return {
		"title": title,
		"node_type": node_type,
		"floor_index": floor_index,
		"enemies": enemies,
	}
