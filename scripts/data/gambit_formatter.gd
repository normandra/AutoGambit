class_name GambitFormatter
extends RefCounted

## Slay-the-Spire style uniform Gambit formatter with stat-colored numbers,
## live scaling calculations, and hover/inspect nuance clarifications.

const HEX_ATK := "#ff785a"
const HEX_MND := "#5cc8ff"
const HEX_DEF := "#70d6ff"
const HEX_HEAL := "#5ce68a"
const HEX_SHIELD := "#6be0ff"
const HEX_MULT := "#ffd166"
const HEX_POISON := "#8ef25e"
const HEX_BURN := "#ff9447"
const HEX_KEYWORD := "#ffd166"
const HEX_MUTED := "#b4bfd4"
const HEX_KW := "#c792ea"
const HEX_TARGET := "#7fdbff"
const HEX_COND := "#ffcb6b"
const HEX_ACT_ATK := "#ff757f"
const HEX_ACT_SUP := "#67e89b"
const HEX_COMMENT := "#8b96ad"

const DEFAULT_REF_STATS: Dictionary = {"atk": 18, "mnd": 18, "def": 6, "spd": 30, "support_mult": 0.0}

const KEYWORD_DEFS: Dictionary = {
	"Poison": "Poison: Deals 3.5 damage per stack every 2.0s (max 12 stacks).",
	"Burn": "Burn: Deals 4.5 damage per stack every 1.5s (max 10 stacks).",
	"Vulnerable": "Vulnerable: Target takes +35% damage for 5.5s.",
	"Chill": "Chill: Reduces Target ATB speed by 30% for 5.0s.",
	"Taunt": "Taunt: Forces non-snipe enemy single-target attacks onto this unit for 5.0s.",
	"Might": "Might: Increases action damage by +30% for 5.5s.",
	"Haste": "Haste: Increases ATB speed by +30% for 5.5s.",
	"Charging": "Charging: Telegraphed attack wind-up; Interrupt cancels it and stuns for 1.2s.",
	"Shield": "Shield: Absorbs direct hit damage (capped at 75% Max HP).",
	"ATB": "ATB: Action gauge (0-100%); triggers next Gambit at 100%.",
}


static func compute_action_value(action_id: String, upgraded: bool = false, unit_stats: Dictionary = {}, row_mult: float = 1.0) -> Dictionary:
	var def: Dictionary = GambitDB.get_chip(action_id)
	if def.is_empty():
		return {"val": 0, "det": 0, "stat": "atk", "hex": HEX_ATK, "formula": ""}

	var st: Dictionary = unit_stats if not unit_stats.is_empty() else DEFAULT_REF_STATS
	var atk: float = float(st.get("atk", 18))
	var mnd: float = float(st.get("mnd", 18))
	var def_v: float = float(st.get("def", 6))
	var sup_mult: float = 1.0 + float(st.get("support_mult", 0.0))

	var stat_key: String = str(def.get("stat", "atk"))
	var kind: String = str(def.get("kind", "damage"))
	var base_mult: float = float(def.get("base_mult", 1.0))
	var upg_mult: float = BalanceConfig.UPGRADE_POWER_MULT if upgraded else 1.0
	var total_mult: float = upg_mult * row_mult

	var raw: float = 0.0
	var formula: String = ""
	var stat_label: String = "ATK" if stat_key == "atk" else "MND"
	var stat_val: float = atk if stat_key == "atk" else mnd

	if kind == "shield":
		raw = (mnd + def_v * 0.65) * base_mult * total_mult * sup_mult
		formula = "Scaling: (MND %d + 0.65×DEF %d) × %.2f" % [int(mnd), int(def_v), base_mult]
	elif kind == "heal":
		raw = mnd * base_mult * total_mult * sup_mult
		formula = "Scaling: MND %d × %.2f" % [int(mnd), base_mult]
	else:
		raw = stat_val * base_mult * total_mult
		formula = "Scaling: %s %d × %.2f" % [stat_label, int(stat_val), base_mult]

	if total_mult > 1.001:
		formula += " × %.2f (Bonus)" % total_mult
	if kind in ["heal", "shield"] and sup_mult > 1.001:
		formula += " × %.2f (Gear)" % sup_mult

	var val_int: int = maxi(1, int(round(raw)))
	var det_val: float = float(def.get("detonate_per_stack", 0.0)) * total_mult

	var hex: String = HEX_ATK
	if kind == "heal":
		hex = HEX_HEAL
	elif kind == "shield":
		hex = HEX_SHIELD
	elif stat_key == "mnd":
		hex = HEX_MND

	return {
		"val": val_int,
		"det": det_val,
		"stat": stat_key,
		"stat_label": stat_label,
		"hex": hex,
		"formula": formula,
	}


static func format_chip_bbcode(gambit_id: String, upgraded: bool = false, unit_stats: Dictionary = {}, row_mult: float = 1.0) -> String:
	var chip: Dictionary = GambitDB.get_chip(gambit_id)
	if chip.is_empty():
		return "[color=%s]Empty slot[/color]" % HEX_MUTED

	var cat: String = str(chip.get("category", ""))
	if cat == "target":
		var p_pct: int = int(round((float(chip.get("power_mult", 1.0)) - 1.0) * 100.0))
		var p_tag: String = "[color=%s]+%d%% Power[/color]" % [HEX_MULT, p_pct] if p_pct > 0 else "[color=%s]+0%% Power[/color]" % HEX_MUTED
		var body: String = _highlight_keywords(str(chip.get("desc", "")).replace("(+%d%% Power)" % p_pct, "").replace("(+0% Power)", "").strip_edges())
		return "%s %s" % [body, p_tag]

	if cat == "condition":
		var mult: float = float(chip.get("power_mult", 1.0)) * (BalanceConfig.UPGRADE_POWER_MULT if upgraded else 1.0)
		var m_tag: String = "[color=%s]%.2fx Power[/color]" % [HEX_MULT, mult]
		var raw_desc: String = str(chip.get("desc", ""))
		var paren_idx: int = raw_desc.rfind("(")
		if paren_idx > 0:
			raw_desc = raw_desc.left(paren_idx).strip_edges()
		return "%s %s" % [_highlight_keywords(raw_desc), m_tag]

	# Action chip
	var calc: Dictionary = compute_action_value(gambit_id, upgraded, unit_stats, row_mult)
	var template: String = str(chip.get("desc", ""))
	var colored_val: String = "[color=%s][b]%d[/b][/color]" % [str(calc["hex"]), int(calc["val"])]
	var colored_det: String = "[color=%s][b]%.1f[/b][/color]" % [HEX_MND, float(calc["det"])]
	var out: String = template.replace("{VAL}", colored_val).replace("{DET}", colored_det)
	return _highlight_keywords(out)


static func format_chip_tooltip(gambit_id: String, upgraded: bool = false, unit_stats: Dictionary = {}, row_mult: float = 1.0) -> String:
	var chip: Dictionary = GambitDB.get_chip(gambit_id)
	if chip.is_empty():
		return "Empty Gambit slot. Tap to assign a chip."

	var lines: Array[String] = []
	var cat: String = str(chip.get("category", ""))
	var title: String = "%s (%s • %s)" % [GambitDB.format_chip_label(gambit_id, upgraded), cat.capitalize(), str(chip.get("rarity", "common")).capitalize()]
	lines.append(title)

	if cat == "action":
		var calc: Dictionary = compute_action_value(gambit_id, upgraded, unit_stats, row_mult)
		var kind: String = str(chip.get("kind", "damage"))
		var ref_note: String = "using selected unit stats" if not unit_stats.is_empty() else "using baseline 18 ATK / 18 MND"
		if kind in ["buff", "surge"]:
			lines.append("Support effect (does not scale with ATK/MND).")
		else:
			lines.append("%s = %d (%s)" % [str(calc["formula"]), int(calc["val"]), ref_note])

		if upgraded:
			lines.append("Upgraded (+): ×%.2f power." % BalanceConfig.UPGRADE_POWER_MULT)

		# Nuance clarifications
		if kind == "aoe_cleave":
			lines.append("Nuance: Primary target takes 100%; additional targets take 85% damage.")
		elif kind == "lifesteal":
			lines.append("Nuance: Healing per hit is capped at 18% of caster Max HP.")
		elif kind == "shield":
			lines.append("Nuance: Total Shield is capped at 75% Max HP. Taunt triggers only when cast on Self.")
		elif kind == "detonate":
			lines.append("Nuance: Consumes all Poison & Burn stacks for %.1f burst damage each (scales with MND & Gambit multipliers)." % float(calc["det"]))
		elif kind == "execute":
			lines.append("Nuance: Bonus scales linearly from +0% at full HP up to +85% near 0 HP.")
		elif kind == "interrupt":
			lines.append("Nuance: Cancels Charging actions, stuns for 1.2s, and deals +25% bonus damage if Target was Charging.")
		if bool(chip.get("ignores_taunt", false)):
			lines.append("Nuance: Ignores enemy Taunt.")
		if int(chip.get("cooldown", 0)) > 0:
			lines.append("Cooldown: %d turn(s) after execution." % int(chip["cooldown"]))
		if float(chip.get("atb_cost", 100.0)) < 100.0:
			lines.append("ATB Cost: %.0f%% (retains %.0f%% ATB after acting)." % [float(chip["atb_cost"]), 100.0 - float(chip["atb_cost"])])
	elif cat == "target":
		lines.append("Power Modifier: %.2fx applied to paired Action." % float(chip.get("power_mult", 1.0)))
		if str(chip.get("team", "")) == "enemy" and gambit_id in ["t_nearest_enemy", "t_lowest_hp_enemy", "t_highest_atk_enemy", "t_farthest_enemy"]:
			lines.append("Nuance: Respects enemy Taunt unless paired with Piercing Snipe.")
		elif gambit_id in ["t_boss_elite", "t_status_enemy", "t_charging_enemy"]:
			lines.append("Nuance: If no enemy qualifies, this row is skipped cleanly and the next priority row runs.")
	elif cat == "condition":
		var m: float = float(chip.get("power_mult", 1.0)) * (BalanceConfig.UPGRADE_POWER_MULT if upgraded else 1.0)
		lines.append("Power Modifier: %.2fx applied to paired Action." % m)
		if upgraded:
			lines.append("Upgraded (+): ×%.2f power." % BalanceConfig.UPGRADE_POWER_MULT)

	var raw_desc: String = str(chip.get("desc", ""))
	for kw in KEYWORD_DEFS.keys():
		if raw_desc.contains(kw) or (gambit_id == "c_target_charging" and kw == "Charging"):
			lines.append(str(KEYWORD_DEFS[kw]))

	return "\n".join(lines)


static func get_chip_badge_text(gambit_id: String, upgraded: bool = false) -> String:
	var chip: Dictionary = GambitDB.get_chip(gambit_id)
	if chip.is_empty():
		return ""
	var cat: String = str(chip.get("category", ""))
	if cat == "action":
		var parts: Array[String] = []
		var stat_k: String = str(chip.get("stat", "atk")).to_upper()
		var kind: String = str(chip.get("kind", "damage"))
		if not (kind in ["buff", "surge"]):
			parts.append(stat_k)
		var cd: int = int(chip.get("cooldown", 0))
		if cd > 0:
			parts.append("CD:%d" % cd)
		elif float(chip.get("atb_cost", 100.0)) < 100.0:
			parts.append("+%d%%ATB" % int(100.0 - float(chip["atb_cost"])))
		return " • ".join(parts)
	elif cat == "condition":
		var m: float = float(chip.get("power_mult", 1.0)) * (BalanceConfig.UPGRADE_POWER_MULT if upgraded else 1.0)
		return "%.2fx" % m
	else:
		var pct: int = int(round((float(chip.get("power_mult", 1.0)) - 1.0) * 100.0))
		return "+%d%%" % pct


static func format_row_bbcode(t_id: String, c_id: String, a_id: String, upgraded_slots: int, unit_stats: Dictionary, relics: Array[String] = [], row_idx: int = 0) -> String:
	if t_id == "" or c_id == "" or a_id == "":
		return "[color=%s]Incomplete row — fill Target, Condition, and Action.[/color]" % HEX_MUTED
	var t_def: Dictionary = GambitDB.get_chip(t_id)
	var c_def: Dictionary = GambitDB.get_chip(c_id)
	var a_def: Dictionary = GambitDB.get_chip(a_id)
	if not GambitEngine.is_scope_compatible(t_def, a_def):
		return "[color=#ff785a][b]Mismatch:[/b] %s cannot target %s.[/color]" % [str(a_def.get("name", "?")), str(t_def.get("name", "?"))]

	var mult: float = float(t_def.get("power_mult", 1.0)) * float(c_def.get("power_mult", 1.0))
	if upgraded_slots > 0:
		mult *= pow(BalanceConfig.UPGRADE_POWER_MULT, float(upgraded_slots))
	if row_idx == 0 and relics.has("relic_tactician_compass"):
		mult *= (1.0 + float(ItemDB.get_relic("relic_tactician_compass").get("first_row_mult", 0.22)))
	if c_id != "c_always" and relics.has("relic_synergy_prism"):
		mult *= (1.0 + float(ItemDB.get_relic("relic_synergy_prism").get("non_always_mult", 0.20)))

	var act_bb: String = format_chip_bbcode(a_id, false, unit_stats, mult)
	return "[color=%s]%s[/color] : [color=%s]%s[/color]  —  %s" % [
		HEX_MND, GambitDB.get_ff_label(t_id, false),
		HEX_MULT, GambitDB.get_ff_label(c_id, false),
		act_bb
	]


static func format_row_effect_bbcode(
	t_id: String,
	c_id: String,
	a_id: String,
	upgraded_slots: int,
	unit_stats: Dictionary,
	relics: Array[String] = [],
	row_idx: int = 0,
	enabled: bool = true
) -> String:
	if not enabled:
		return "[color=#9aa6be]Disabled (toggled OFF)[/color]"
	if t_id == "" or c_id == "" or a_id == "":
		return "[color=#9aa6be]Select Target, Condition, and Action.[/color]"
	var t_def: Dictionary = GambitDB.get_chip(t_id)
	var c_def: Dictionary = GambitDB.get_chip(c_id)
	var a_def: Dictionary = GambitDB.get_chip(a_id)
	if not GambitEngine.is_scope_compatible(t_def, a_def):
		return "[color=%s][b]Incompatible:[/b] %s cannot target %s.[/color]" % [
			HEX_ACT_ATK,
			GambitDB.get_ff_label(a_id, false),
			GambitDB.get_ff_label(t_id, false),
		]

	var mult: float = float(t_def.get("power_mult", 1.0)) * float(c_def.get("power_mult", 1.0))
	if upgraded_slots > 0:
		mult *= pow(BalanceConfig.UPGRADE_POWER_MULT, float(upgraded_slots))
	if row_idx == 0 and relics.has("relic_tactician_compass"):
		mult *= (1.0 + float(ItemDB.get_relic("relic_tactician_compass").get("first_row_mult", 0.22)))
	if c_id != "c_always" and relics.has("relic_synergy_prism"):
		mult *= (1.0 + float(ItemDB.get_relic("relic_synergy_prism").get("non_always_mult", 0.20)))

	return format_chip_bbcode(a_id, false, unit_stats, mult)


static func format_row_effect_comment_bbcode(
	t_id: String,
	c_id: String,
	a_id: String,
	upgraded_slots: int,
	unit_stats: Dictionary,
	relics: Array[String] = [],
	row_idx: int = 0,
	enabled: bool = true
) -> String:
	return format_row_effect_bbcode(t_id, c_id, a_id, upgraded_slots, unit_stats, relics, row_idx, enabled)


static func format_pythonic_row_bbcode(
	row_idx: int,
	t_id: String,
	c_id: String,
	a_id: String,
	upgraded_slots: int,
	unit_stats: Dictionary,
	relics: Array[String] = [],
	enabled: bool = true
) -> String:
	var t_tok: String = GambitDB.get_ff_label(t_id, false) if t_id != "" else "—"
	var c_tok: String = GambitDB.get_ff_label(c_id, false) if c_id != "" else "—"
	var a_tok: String = GambitDB.get_ff_label(a_id, false) if a_id != "" else "—"
	var effect: String = format_row_effect_bbcode(t_id, c_id, a_id, upgraded_slots, unit_stats, relics, row_idx, enabled)
	if not enabled:
		return "[color=#8b96ad][OFF] %s : %s  ->  %s[/color]  (%s)" % [t_tok, c_tok, a_tok, effect]
	var act_hex: String = HEX_ACT_SUP if GambitDB.is_support_row(t_id, a_id) else HEX_ACT_ATK
	return "[color=%s]%s[/color] : [color=%s]%s[/color]  [color=#ffffff]->[/color]  [color=%s][b]%s[/b][/color]   [color=#b4bfd4](%s)[/color]" % [
		HEX_TARGET, t_tok,
		HEX_COND, c_tok,
		act_hex, a_tok,
		effect
	]


static func _highlight_keywords(txt: String) -> String:
	var out: String = txt
	out = out.replace("Poison", "[color=%s][b]Poison[/b][/color]" % HEX_POISON)
	out = out.replace("Burn", "[color=%s][b]Burn[/b][/color]" % HEX_BURN)
	out = out.replace("Vulnerable", "[color=%s][b]Vulnerable[/b][/color]" % HEX_KEYWORD)
	out = out.replace("Chill", "[color=%s][b]Chill[/b][/color]" % HEX_MND)
	out = out.replace("Taunt", "[color=%s][b]Taunt[/b][/color]" % HEX_KEYWORD)
	out = out.replace("Might", "[color=%s][b]Might[/b][/color]" % HEX_ATK)
	out = out.replace("Haste", "[color=%s][b]Haste[/b][/color]" % HEX_HEAL)
	out = out.replace("Charging", "[color=%s][b]Charging[/b][/color]" % HEX_ATK)
	out = out.replace("Interrupts", "[color=%s][b]Interrupts[/b][/color]" % HEX_KEYWORD)
	out = out.replace("Shield", "[color=%s][b]Shield[/b][/color]" % HEX_SHIELD)
	return out
