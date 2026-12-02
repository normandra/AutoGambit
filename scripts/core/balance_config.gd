class_name BalanceConfig
extends RefCounted

## Single-source quantitative tuning & audit thresholds for AutoGambit.

const BASE_ATB_PER_SEC: float = 34.0
const ATB_MAX: float = 100.0
const DEF_SCALE: float = 8.0
const MIN_DAMAGE: float = 2.0
const MIN_CHARGE_SEC: float = 0.8

const POISON_TICK_SEC: float = 2.0
const POISON_DMG_PER_STACK: float = 3.5
const MAX_POISON_STACKS: int = 12

const BURN_TICK_SEC: float = 1.5
const BURN_DMG_PER_STACK: float = 4.5
const MAX_BURN_STACKS: int = 10

const VULNERABLE_DMG_MULT: float = 1.35
const VULNERABLE_DUR_SEC: float = 5.5
const CHILL_SPEED_MULT: float = 0.70
const CHILL_DUR_SEC: float = 5.0
const HASTE_SPEED_MULT: float = 1.30
const HASTE_DUR_SEC: float = 5.5
const MIGHT_DMG_MULT: float = 1.30
const MIGHT_DUR_SEC: float = 5.5
const TAUNT_DUR_SEC: float = 5.0

const MAX_SHIELD_HP_RATIO: float = 0.75
const LEECH_MAX_HP_RATIO: float = 0.18

const BATTLE_OVERTIME_SEC: float = 40.0
const OVERTIME_STEP_SEC: float = 4.0
const OVERTIME_DMG_STEP: float = 0.40
const OVERTIME_SUSTAIN_DECAY: float = 0.22
const OVERTIME_FATIGUE_HP_RATIO: float = 0.045
const SIM_MAX_DURATION_SEC: float = 90.0

const UPGRADE_POWER_MULT: float = 1.28
const MAX_PARTY_SIZE: int = 4
const BASE_GAMBIT_ROWS: int = 3
const MAX_GAMBIT_ROWS: int = 5
const MAX_GEAR_SLOTS: int = 2
const ENDLESS_ACT_HP_MULT: float = 1.45
const ENDLESS_ACT_ATK_MULT: float = 1.28

const STARTING_GOLD: int = 45
const FLOOR_BATTLE_GOLD: Array[int] = [34, 38, 42, 46, 50, 54, 58, 62, 68, 100]
const ELITE_GOLD_BONUS: int = 35
const CHEST_GOLD_BASE: int = 55
const SHOP_GAMBIT_PRICES: Dictionary = {
	"common": 45,
	"rare": 75,
	"epic": 115,
}
const SHOP_GEAR_PRICE: int = 65
const SHOP_RELIC_PRICE: int = 110
const SHOP_RECRUIT_PRICE: int = 95
const SALVAGE_REFUND_RATIO: float = 0.45
const CAMP_HEAL_RATIO: float = 0.40

# Quantitative Balance Audit thresholds
const AUDIT_CONDITIONAL_ADVANTAGE_MIN: float = 1.35
const AUDIT_F1_WIN_RATE_MIN: float = 0.90
const AUDIT_F1_TTK_MIN: float = 7.0
const AUDIT_F1_TTK_MAX: float = 35.0
const AUDIT_BOSS_WIN_RATE_MIN: float = 0.80
const AUDIT_BOSS_TTK_MIN: float = 15.0
const AUDIT_BOSS_TTK_MAX: float = 58.0
const AUDIT_STALEMATE_MAX_SEC: float = 75.0
const AUDIT_RUN_GOLD_MIN: int = 300
const AUDIT_RUN_GOLD_MAX: int = 650


static func mitigation_factor(def_val: float) -> float:
	return 100.0 / (100.0 + maxf(0.0, def_val) * DEF_SCALE)


static func get_battle_gold(floor_index: int, is_elite: bool) -> int:
	var idx: int = clampi(floor_index - 1, 0, FLOOR_BATTLE_GOLD.size() - 1)
	var base_gold: int = FLOOR_BATTLE_GOLD[idx]
	if is_elite:
		base_gold += ELITE_GOLD_BONUS
	return base_gold


static func get_shop_gambit_price(rarity: String) -> int:
	return int(SHOP_GAMBIT_PRICES.get(rarity, 60))


static func get_salvage_value(rarity: String, upgraded: bool) -> int:
	var base_price: int = get_shop_gambit_price(rarity)
	if upgraded:
		base_price = int(round(float(base_price) * 1.45))
	return maxi(12, int(round(float(base_price) * SALVAGE_REFUND_RATIO)))
