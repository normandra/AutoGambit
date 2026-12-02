class_name EventDB
extends RefCounted

## 8 Interactive Slay-the-Spire Style Dungeon Events yielding Gambits, Rows, Heroes, Gear, or Healing.

const EVENTS: Array[Dictionary] = [
	{
		"id": "ev_clockwork_shrine",
		"title": "The Clockwork Automaton",
		"body": "A dormant bronze knight hums beside an altar of glowing runes. Its logic core still pulses with precision programming.",
		"choices": [
			{
				"id": "extract_core",
				"label": "Extract Logic Core (+1 Gambit Row on Leader)",
				"outcome": "Your lead hero's Gambit board expands by +1 Priority Row!",
				"effect": "add_row_leader",
			},
			{
				"id": "salvage_chips",
				"label": "Salvage Combat Chips (Gain Rare Condition + Action)",
				"outcome": "You recover calibrated Tactical Gambit chips from its chassis.",
				"effect": "grant_rare_pair",
			},
			{
				"id": "sell_parts",
				"label": "Pry Brass Plating (+45 Gold)",
				"outcome": "You pocket gleaming gears worth 45 Gold.",
				"effect": "gold_45",
			},
		],
	},
	{
		"id": "ev_wandering_merc",
		"title": "Wandering Sellsword",
		"body": "A scarred mercenary sharpens a blade by a brazier. 'My old squad fought blind. Show me real tactics and I'm yours.'",
		"choices": [
			{
				"id": "hire_merc",
				"label": "Recruit Ally (Costs 65 Gold — Free if under 3 Heroes)",
				"outcome": "A new hero joins your party with starter Gambits!",
				"effect": "recruit_discount",
			},
			{
				"id": "spar_tactics",
				"label": "Trade Sparring Drills (Upgrade 1 Gambit Chip +)",
				"outcome": "One equipped Gambit chip is honed to + rank (+28% power)!",
				"effect": "upgrade_random",
			},
			{
				"id": "share_rations",
				"label": "Rest & Share Rations (Heal Party 35% HP)",
				"outcome": "Everyone catches their breath and patches up wounds.",
				"effect": "heal_35",
			},
		],
	},
	{
		"id": "ev_cursed_tome",
		"title": "Grimoire of Interrupts",
		"body": "Chains bind a crimson ledger that whispers enemy attack patterns before they strike.",
		"choices": [
			{
				"id": "study_patterns",
				"label": "Study Counter-Timing (-18% Team HP, Gain Charging Target + Interrupt Bash)",
				"outcome": "Painful backlash sears the party, yet you master Boss interruption!",
				"effect": "counter_pack",
			},
			{
				"id": "burn_tome",
				"label": "Burn the Ledger (Gain 1 Rare Gear Item)",
				"outcome": "From the ashes you pull an unblemished piece of tactical Gear.",
				"effect": "grant_gear",
			},
		],
	},
	{
		"id": "ev_alchemist_lab",
		"title": "Abandoned Alchemist's Lab",
		"body": "Glass alembics bubble over green flame. Several sealed vials wait on the rack.",
		"choices": [
			{
				"id": "take_vials",
				"label": "Pocket Venom & Fire Gambits (+Venom Dart & Ember Bolt)",
				"outcome": "You add potent Affliction Actions to your Gambit bag.",
				"effect": "affliction_pack",
			},
			{
				"id": "drink_tonic",
				"label": "Drink Mending Elixir (Heal 50% HP + +10 Max HP to Party)",
				"outcome": "Warm vitality surges through the entire squad!",
				"effect": "vitality_boost",
			},
		],
	},
	{
		"id": "ev_relic_pedestal",
		"title": "Pedestal of the Tactician",
		"body": "An ancient Relic floats above a stone plinth guarded by a pressure plate.",
		"choices": [
			{
				"id": "claim_relic",
				"label": "Swap Weight & Claim Relic (Lose 35 Gold -> Gain Party Relic)",
				"outcome": "You claim a powerful run-wide Party Relic!",
				"effect": "buy_relic_35",
			},
			{
				"id": "pray_shrine",
				"label": "Cleanse at Shrine (Heal Party 40% HP & +25 Gold)",
				"outcome": "Cool light mends wounds and leaves coins in the basin.",
				"effect": "heal_and_gold",
			},
		],
	},
	{
		"id": "ev_mirror_forge",
		"title": "The Runeforge Anvil",
		"body": "Blue sparks drift lazily from a self-stoking anvil etched with Gambit sockets.",
		"choices": [
			{
				"id": "temper_gambits",
				"label": "Reforge 2 Random Gambits to + Rank",
				"outcome": "Twin hammer blows empower two of your Gambit chips!",
				"effect": "upgrade_two",
			},
			{
				"id": "forge_gear",
				"label": "Hammer Out New Gear (+1 Gear Item & +20 Gold)",
				"outcome": "You craft fresh equipment for your units.",
				"effect": "gear_and_gold",
			},
		],
	},
	{
		"id": "ev_bounty_board",
		"title": "Skeleton Mercenary Contract",
		"body": "A tattered parchment offers a bounty on dungeon commanders — payable in advance.",
		"choices": [
			{
				"id": "take_bounty",
				"label": "Accept Contract (+60 Gold, Gain Boss/Elite Target Chip)",
				"outcome": "You pocket 60 Gold and learn how to focus priority Elites!",
				"effect": "bounty_pack",
			},
			{
				"id": "ignore_bounty",
				"label": "Salvage the Frame (+1 Common Action Gambit & +20 Gold)",
				"outcome": "You collect useful scraps along the corridor.",
				"effect": "scrap_pack",
			},
		],
	},
	{
		"id": "ev_whispering_well",
		"title": "Well of Echoes",
		"body": "Tossing silver into the dark water causes runes to shimmer on every hero's armor.",
		"choices": [
			{
				"id": "toss_coins",
				"label": "Toss 30 Gold (Gain Epic Action Gambit)",
				"outcome": "An Epic Action Gambit materializes out of the mist!",
				"effect": "epic_action_30",
			},
			{
				"id": "drink_water",
				"label": "Drink From the Basin (Heal 45% HP)",
				"outcome": "Clear spring water restores the party's stamina.",
				"effect": "heal_45",
			},
		],
	},
]


static func get_random_event(rng: RandomNumberGenerator, used_ids: Array[String]) -> Dictionary:
	var pool: Array[Dictionary] = []
	for ev in EVENTS:
		if not used_ids.has(str(ev["id"])):
			pool.append(ev)
	if pool.is_empty():
		pool = EVENTS.duplicate()
	return pool[rng.randi() % pool.size()].duplicate(true)
