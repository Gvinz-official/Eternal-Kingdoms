class_name UnitData
extends Resource
## Static description of a player-controlled defender unit.
##
## All gameplay values live in .tres files under res://resources/units/ and are
## never hardcoded in scripts. Text fields hold localization keys, not text.

## Allowed values for [member unit_role] (see docs/GDD.md, "Unit behaviours").
const ROLES: Array[StringName] = [
	&"ranged", &"melee", &"tank", &"support",
	&"economy", &"summoner", &"control", &"area_damage",
]

@export var unit_id: StringName
## Localization key of the unit name.
@export var display_name: String
## Localization key of the unit description.
@export_multiline var description: String

@export_group("Combat")
@export var health: float = 100.0
@export var damage: float = 10.0
## Attacks per second. 0 means the unit does not attack.
@export var attack_speed: float = 1.0
## Attack range measured in grid cells.
@export var attack_range: float = 5.0

@export_group("Deployment")
## Price in the faction's battle resource.
@export var resource_cost: int = 50
## Card recharge time in seconds after a successful placement.
@export var cooldown: float = 5.0

@export_group("Behaviour")
@export var unit_role: StringName
@export var special_ability: StringName

@export_group("Presentation")
@export var icon: Texture2D
@export var character_scene: PackedScene
## Main colour of the procedural placeholder art, used while [member icon]
## and final sprites are not available.
@export var placeholder_tint: Color = Color(0.3, 0.65, 0.4)


## Returns a list of human-readable problems; an empty list means valid.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var label := String(unit_id) if unit_id != &"" else resource_path
	if unit_id == &"":
		errors.append("%s: unit_id is empty" % label)
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if health <= 0.0:
		errors.append("%s: health must be positive" % label)
	if damage < 0.0:
		errors.append("%s: damage must not be negative" % label)
	if attack_speed < 0.0:
		errors.append("%s: attack_speed must not be negative" % label)
	if attack_range < 0.0:
		errors.append("%s: attack_range must not be negative" % label)
	if resource_cost < 0:
		errors.append("%s: resource_cost must not be negative" % label)
	if cooldown < 0.0:
		errors.append("%s: cooldown must not be negative" % label)
	if not ROLES.has(unit_role):
		errors.append("%s: unknown unit_role '%s'" % [label, unit_role])
	if character_scene == null:
		errors.append("%s: character_scene is not set" % label)
	return errors
