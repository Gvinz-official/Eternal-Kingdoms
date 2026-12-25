class_name UpgradeData
extends Resource
## A permanent upgrade bought between battles with gold and faction marks.
## It improves one stat of one unit (or, with no unit, the faction's battle
## economy) by a fixed step per level. Upgrades never change the stored unit
## resources: a battle gets upgraded copies (see [method upgraded_unit]).

enum Stat {
	HEALTH,             ## unit health, +x per level
	DAMAGE,             ## unit damage, +x per level
	ATTACK_SPEED,       ## attacks per second, +x per level
	CARD_COOLDOWN,      ## card recharge time, -x per level
	PRODUCTION_SPEED,   ## resource production rate, +x per level
	STARTING_RESOURCE,  ## base: battle starts with +x resource per level
	SKY_DROP_AMOUNT,    ## base: each sky drop gives +x resource per level
	SKY_DROP_RATE,      ## base: sky drops fall x faster per level (fraction)
	DECK_SLOTS,         ## base: +x card slots in the battle deck per level
	LAST_DEFENSE_POWER, ## base: the last defence takes +x of a boss's max health per level
}

## Stats of the base: they improve the whole faction instead of one unit.
const BASE_STATS: Array[Stat] = [Stat.STARTING_RESOURCE, Stat.SKY_DROP_AMOUNT, Stat.SKY_DROP_RATE,
	Stat.DECK_SLOTS, Stat.LAST_DEFENSE_POWER]

## The strongest a recharge time can be cut, whatever the levels.
const MAX_COOLDOWN_CUT := 0.6

@export var upgrade_id: StringName
## Localization key of the name.
@export var display_name: String
## Unit improved by this upgrade; empty for faction-wide upgrades.
@export var unit: UnitData
@export var stat: Stat = Stat.DAMAGE
## Bonus per level: a fraction (0.15 = 15 %) for unit stats, SKY_DROP_RATE and
## LAST_DEFENSE_POWER; a flat amount for STARTING_RESOURCE, SKY_DROP_AMOUNT and
## DECK_SLOTS.
@export var bonus_per_level: float = 0.15
## Gold price of each level; its size is the number of levels.
@export var gold_costs: PackedInt32Array = PackedInt32Array([40, 90, 160])
## Faction marks price of each level (same size as gold_costs).
@export var mark_costs: PackedInt32Array = PackedInt32Array([0, 0, 1])


func get_max_level() -> int:
	return gold_costs.size()


func get_gold_cost(current_level: int) -> int:
	return gold_costs[current_level] if current_level < gold_costs.size() else 0


func get_mark_cost(current_level: int) -> int:
	return mark_costs[current_level] if current_level < mark_costs.size() else 0


func is_faction_wide() -> bool:
	return unit == null


## True for upgrades of the base (see [constant BASE_STATS]).
func is_base_upgrade() -> bool:
	return stat in BASE_STATS


## Effect of a level as text, e.g. "Damage +30%".
func describe(level: int) -> String:
	var value := bonus_per_level * level
	match stat:
		Stat.STARTING_RESOURCE, Stat.SKY_DROP_AMOUNT, Stat.DECK_SLOTS:
			return tr("UPGRADE_EFFECT_" + Stat.keys()[stat]) % int(value)
		Stat.CARD_COOLDOWN:
			return tr("UPGRADE_EFFECT_CARD_COOLDOWN") % roundi(minf(value, MAX_COOLDOWN_CUT) * 100.0)
		_:
			return tr("UPGRADE_EFFECT_" + Stat.keys()[stat]) % roundi(value * 100.0)


## Applies this upgrade at a level to an already duplicated unit.
func apply_to_unit(copy: UnitData, level: int) -> void:
	var value := bonus_per_level * level
	match stat:
		Stat.HEALTH:
			copy.health *= 1.0 + value
		Stat.DAMAGE:
			copy.damage *= 1.0 + value
		Stat.ATTACK_SPEED:
			copy.attack_speed *= 1.0 + value
		Stat.CARD_COOLDOWN:
			copy.cooldown *= 1.0 - minf(value, MAX_COOLDOWN_CUT)
		Stat.PRODUCTION_SPEED:
			copy.production_interval /= 1.0 + value
			copy.first_production_delay /= 1.0 + value


## Applies this upgrade at a level to an already duplicated economy.
func apply_to_economy(copy: EconomyConfig, level: int) -> void:
	var value := bonus_per_level * level
	match stat:
		Stat.STARTING_RESOURCE:
			copy.starting_amount = mini(copy.starting_amount + int(value), copy.max_amount)
		Stat.SKY_DROP_AMOUNT:
			copy.sky_drop_amount += int(value)
		Stat.SKY_DROP_RATE:
			copy.sky_drop_interval_min /= 1.0 + value
			copy.sky_drop_interval_max /= 1.0 + value
			copy.first_sky_drop_delay /= 1.0 + value


## The base bonuses (deck slots, last defence power) of the bought levels.
static func base_bonuses(upgrades: Array[UpgradeData], levels: Dictionary) -> BaseBonuses:
	var bonuses := BaseBonuses.new()
	for upgrade in upgrades:
		if upgrade == null:
			continue
		var level := clampi(int(levels.get(String(upgrade.upgrade_id), 0)), 0, upgrade.get_max_level())
		match upgrade.stat:
			Stat.DECK_SLOTS:
				bonuses.extra_deck_slots += int(upgrade.bonus_per_level * level)
			Stat.LAST_DEFENSE_POWER:
				bonuses.last_defense_boss_damage += upgrade.bonus_per_level * level
	return bonuses


## The unit as a battle should use it: an upgraded copy, or the unit itself
## when no upgrade applies. [param levels] maps upgrade ids to bought levels.
static func upgraded_unit(base: UnitData, upgrades: Array[UpgradeData], levels: Dictionary) -> UnitData:
	var copy: UnitData = null
	for upgrade in upgrades:
		if upgrade == null or upgrade.unit != base:
			continue
		var level := clampi(int(levels.get(String(upgrade.upgrade_id), 0)), 0, upgrade.get_max_level())
		if level == 0:
			continue
		if copy == null:
			copy = base.duplicate() as UnitData
		upgrade.apply_to_unit(copy, level)
	return copy if copy != null else base


## The economy as a battle should use it (see [method upgraded_unit]).
static func upgraded_economy(base: EconomyConfig, upgrades: Array[UpgradeData], levels: Dictionary) -> EconomyConfig:
	var copy: EconomyConfig = null
	for upgrade in upgrades:
		if upgrade == null or not upgrade.is_faction_wide():
			continue
		var level := clampi(int(levels.get(String(upgrade.upgrade_id), 0)), 0, upgrade.get_max_level())
		if level == 0:
			continue
		if copy == null:
			copy = base.duplicate() as EconomyConfig
		upgrade.apply_to_economy(copy, level)
	return copy if copy != null else base


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var label := "UpgradeData '%s'" % upgrade_id
	if String(upgrade_id).is_empty():
		errors.append("UpgradeData: upgrade_id is empty")
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if gold_costs.is_empty():
		errors.append("%s: needs at least one level" % label)
	if mark_costs.size() != gold_costs.size():
		errors.append("%s: gold_costs and mark_costs differ in size" % label)
	for cost in gold_costs:
		if cost < 0:
			errors.append("%s: negative gold cost" % label)
	for cost in mark_costs:
		if cost < 0:
			errors.append("%s: negative mark cost" % label)
	if bonus_per_level <= 0.0:
		errors.append("%s: bonus_per_level must be positive" % label)
	if is_base_upgrade() != (unit == null):
		errors.append("%s: base stats are faction-wide, every other stat needs a unit" % label)
	if stat == Stat.DECK_SLOTS and not is_equal_approx(bonus_per_level, roundf(bonus_per_level)):
		errors.append("%s: DECK_SLOTS must add whole slots" % label)
	if stat == Stat.PRODUCTION_SPEED and unit != null and unit.production_amount <= 0:
		errors.append("%s: PRODUCTION_SPEED on a unit that produces nothing" % label)
	if stat in [Stat.DAMAGE, Stat.ATTACK_SPEED] and unit != null and unit.damage <= 0.0:
		errors.append("%s: %s on a unit that deals no damage" % [label, Stat.keys()[stat]])
	return errors
