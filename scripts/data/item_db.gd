class_name ItemDB
extends RefCounted

## Unit Gear (up to 2 equipped per hero) & Run-Wide Party Relics.

const GEAR: Dictionary = {
	"gear_logic_crystal": {
		"id": "gear_logic_crystal",
		"name": "Logic Crystal",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/icon_gambit.svg",
		"extra_gambit_rows": 1,
		"stats": {"mnd": 2},
		"desc": "Adds +1 Gambit Priority Row to this unit and +2 Mind.",
	},
	"gear_iron_blade": {
		"id": "gear_iron_blade",
		"name": "Tempered Blade",
		"rarity": "common",
		"icon": "res://assets/ui/icons/act_sword.svg",
		"stats": {"atk": 5},
		"desc": "+5 Attack for stronger physical strikes and cleaves.",
	},
	"gear_runed_focus": {
		"id": "gear_runed_focus",
		"name": "Runed Focus",
		"rarity": "common",
		"icon": "res://assets/ui/icons/act_lightning.svg",
		"stats": {"mnd": 5},
		"desc": "+5 Mind to amplify heals, shields, and magic actions.",
	},
	"gear_chrono_boots": {
		"id": "gear_chrono_boots",
		"name": "Chrono Boots",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/cond_start.svg",
		"stats": {"spd": 6},
		"desc": "+6 Speed so ATB fills notably faster every cycle.",
	},
	"gear_tower_buckler": {
		"id": "gear_tower_buckler",
		"name": "Tower Buckler",
		"rarity": "common",
		"icon": "res://assets/ui/icons/act_shield.svg",
		"stats": {"def": 4, "max_hp": 24},
		"desc": "+4 Defense and +24 Max Health.",
	},
	"gear_venom_vial": {
		"id": "gear_venom_vial",
		"name": "Venom Vial",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/act_venom.svg",
		"stats": {"atk": 2, "mnd": 2},
		"on_hit_poison": 1,
		"desc": "+2 Attack, +2 Mind, and offensive Gambits apply +1 extra Poison stack.",
	},
	"gear_ember_ring": {
		"id": "gear_ember_ring",
		"name": "Ember Signet",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/act_fire.svg",
		"stats": {"mnd": 3},
		"on_hit_burn": 1,
		"desc": "+3 Mind and offensive Gambits apply +1 extra Burn stack.",
	},
	"gear_exec_edge": {
		"id": "gear_exec_edge",
		"name": "Executioner Edge",
		"rarity": "epic",
		"icon": "res://assets/ui/icons/act_execute.svg",
		"stats": {"atk": 4},
		"low_hp_bonus": 0.25,
		"desc": "+4 Attack and +25% bonus damage against enemies below 50% Health.",
	},
	"gear_aegis_pendant": {
		"id": "gear_aegis_pendant",
		"name": "Aegis Pendant",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/act_heal.svg",
		"stats": {"mnd": 3, "max_hp": 18},
		"support_mult": 0.25,
		"desc": "+3 Mind, +18 Max Health, and +25% Shield and Heal effectiveness.",
	},
	"gear_echo_circuit": {
		"id": "gear_echo_circuit",
		"name": "Echo Circuit",
		"rarity": "epic",
		"icon": "res://assets/ui/icons/cond_cadence.svg",
		"stats": {"spd": 3},
		"echo_every": 4,
		"desc": "+3 Speed and repeats this unit's triggered Gambit at 55% power every 4th action.",
	},
}

const RELICS: Dictionary = {
	"relic_tactician_compass": {
		"id": "relic_tactician_compass",
		"name": "Tactician's Compass",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/icon_relic.svg",
		"first_row_mult": 0.22,
		"desc": "Each hero's #1 Priority Gambit deals +22% stronger damage, healing, and shields.",
	},
	"relic_clockwork_metronome": {
		"id": "relic_clockwork_metronome",
		"name": "Clockwork Metronome",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/cond_start.svg",
		"start_atb": 25.0,
		"desc": "All heroes begin every battle with +25% ATB charge.",
	},
	"relic_alembic": {
		"id": "relic_alembic",
		"name": "Alchemist's Alembic",
		"rarity": "rare",
		"icon": "res://assets/ui/icons/act_venom.svg",
		"dot_mult": 0.35,
		"desc": "Poison and Burn ticks deal +35% damage across the dungeon.",
	},
	"relic_vanguard_banner": {
		"id": "relic_vanguard_banner",
		"name": "Vanguard Banner",
		"rarity": "common",
		"icon": "res://assets/ui/icons/act_shield.svg",
		"frontline_shield": 22.0,
		"desc": "Heroes stationed in the front column start every battle with 22 Shield.",
	},
	"relic_gambit_overclock": {
		"id": "relic_gambit_overclock",
		"name": "Gambit Overclock",
		"rarity": "epic",
		"icon": "res://assets/ui/icons/icon_gambit.svg",
		"extra_party_rows": 1,
		"desc": "Unlocks +1 Gambit Priority Row for ALL current and future party heroes.",
	},
	"relic_scavenger_pouch": {
		"id": "relic_scavenger_pouch",
		"name": "Scavenger Pouch",
		"rarity": "common",
		"icon": "res://assets/ui/icons/icon_gold.svg",
		"gold_bonus_pct": 0.30,
		"desc": "Gain +30% extra Gold from every combat victory.",
	},
	"relic_mending_lantern": {
		"id": "relic_mending_lantern",
		"name": "Mending Lantern",
		"rarity": "common",
		"icon": "res://assets/ui/icons/act_heal.svg",
		"post_battle_heal_pct": 0.16,
		"desc": "Restores 16% Max Health to all living heroes after each battle.",
	},
	"relic_synergy_prism": {
		"id": "relic_synergy_prism",
		"name": "Synergy Prism",
		"rarity": "epic",
		"icon": "res://assets/ui/icons/cond_status.svg",
		"non_always_mult": 0.20,
		"desc": "Any Gambit with a specific Condition (not Always) gains +20% effectiveness.",
	},
}


static func get_gear(gear_id: String) -> Dictionary:
	return GEAR.get(gear_id, {})


static func get_relic(relic_id: String) -> Dictionary:
	return RELICS.get(relic_id, {})


static func get_all_gear_ids() -> Array[String]:
	var out: Array[String] = []
	for k in GEAR.keys():
		out.append(str(k))
	return out


static func get_all_relic_ids() -> Array[String]:
	var out: Array[String] = []
	for k in RELICS.keys():
		out.append(str(k))
	return out
