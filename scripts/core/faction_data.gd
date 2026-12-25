class_name FactionData
extends Resource
## Description of one of the six great kingdoms.
##
## Economy, last-defence and boss settings are added to this resource in the
## development stages that introduce those systems.
## A faction can be played by the player ([member units]) and/or fielded by
## the AI as attackers ([member enemies]).

@export var faction_id: StringName
## Localization key of the faction name.
@export var display_name: String
## Localization key of the faction description.
@export_multiline var description: String
## Only playable factions can be chosen by the player.
@export var is_playable: bool = false

@export_group("Colours")
@export var primary_color: Color = Color.WHITE
@export var secondary_color: Color = Color.GRAY
@export var accent_color: Color = Color.GOLD

@export_group("Economy")
## Battle economy used when the player plays this faction.
@export var economy: EconomyConfig

@export_group("Last defence")
## Localization key of the faction's one-use lane defence.
@export var last_defense_name: String
## Sweep speed of the last defence along its lane, pixels per second.
@export var last_defense_speed: float = 480.0
@export var last_defense_color: Color = Color(0.45, 1.0, 0.88)
## Look of the last defence: "spirit" (guardian wisp) or "royal_guard" (charging rider).
@export var last_defense_style: StringName = &"spirit"
## Look of the base on the left of the field: "grove" or "castle".
@export var base_style: StringName = &"grove"

@export_group("Army")
## Every defender the faction can ever field, in card order.
@export var units: Array[UnitData] = []
## Units available before any unlock (the rest are earned in the campaign).
@export var starting_units: Array[UnitData] = []
## How many cards the player takes into a battle.
@export_range(1, 10) var deck_size: int = 6
## Permanent upgrades bought between battles (see [UpgradeData]).
@export var upgrades: Array[UpgradeData] = []
## Every enemy type the faction sends when it attacks.
@export var enemies: Array[EnemyData] = []


func get_unit(unit_id: StringName) -> UnitData:
	for unit in units:
		if unit != null and unit.unit_id == unit_id:
			return unit
	return null


func get_enemy(enemy_id: StringName) -> EnemyData:
	for enemy in enemies:
		if enemy != null and enemy.enemy_id == enemy_id:
			return enemy
	return null


## Returns a list of human-readable problems; an empty list means valid.
## Also validates every unit of the faction.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var label := String(faction_id) if faction_id != &"" else resource_path
	if faction_id == &"":
		errors.append("%s: faction_id is empty" % label)
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if is_playable and units.is_empty():
		errors.append("%s: a playable faction needs at least one unit" % label)
	if is_playable and economy == null:
		errors.append("%s: a playable faction needs an economy" % label)
	var upgrade_ids := {}
	for upgrade in upgrades:
		if upgrade == null:
			errors.append("%s: empty upgrade slot" % label)
			continue
		if upgrade_ids.has(upgrade.upgrade_id):
			errors.append("%s: duplicate upgrade '%s'" % [label, upgrade.upgrade_id])
		upgrade_ids[upgrade.upgrade_id] = true
		if upgrade.unit != null and not units.has(upgrade.unit):
			errors.append("%s: upgrade '%s' targets a unit outside the roster" % [label, upgrade.upgrade_id])
		errors.append_array(upgrade.validate())
	if economy != null:
		errors.append_array(economy.validate())
	if is_playable and last_defense_name.is_empty():
		errors.append("%s: a playable faction needs a last defence" % label)
	if last_defense_speed <= 0.0:
		errors.append("%s: last_defense_speed must be positive" % label)
	if not LastDefense.STYLES.has(last_defense_style):
		errors.append("%s: unknown last_defense_style '%s'" % [label, last_defense_style])
	if not BattlefieldBackground.BASE_STYLES.has(base_style):
		errors.append("%s: unknown base_style '%s'" % [label, base_style])
	for unit in starting_units:
		if unit == null or not units.has(unit):
			errors.append("%s: starting units must be part of units" % label)
	if is_playable and starting_units.is_empty():
		errors.append("%s: a playable faction needs starting units" % label)
	var seen := {}
	for unit in units:
		if unit == null:
			errors.append("%s: units contains an empty entry" % label)
			continue
		if seen.has(unit.unit_id):
			errors.append("%s: duplicate unit '%s'" % [label, unit.unit_id])
		seen[unit.unit_id] = true
		errors.append_array(unit.validate())
	var seen_enemies := {}
	for enemy in enemies:
		if enemy == null:
			errors.append("%s: enemies contains an empty entry" % label)
			continue
		if seen_enemies.has(enemy.enemy_id):
			errors.append("%s: duplicate enemy '%s'" % [label, enemy.enemy_id])
		seen_enemies[enemy.enemy_id] = true
		errors.append_array(enemy.validate())
	return errors
