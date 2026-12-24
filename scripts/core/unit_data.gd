class_name UnitData
extends CombatantData
## Static description of a player-controlled defender unit.
##
## All gameplay values live in .tres files under res://resources/units/ and are
## never hardcoded in scripts. Shared combat stats come from [CombatantData].

## Allowed values for [member unit_role] (see docs/GDD.md, "Unit behaviours").
const ROLES: Array[StringName] = [
	&"ranged", &"melee", &"tank", &"support",
	&"economy", &"summoner", &"control", &"area_damage",
]

@export var unit_id: StringName

@export_group("Deployment")
## Price in the faction's battle resource.
@export var resource_cost: int = 50
## Card recharge time in seconds after a successful placement.
@export var cooldown: float = 5.0

@export_group("Behaviour")
@export var unit_role: StringName


## Returns a list of human-readable problems; an empty list means valid.
func validate() -> PackedStringArray:
	var label := String(unit_id) if unit_id != &"" else resource_path
	var errors := validate_common(label)
	if unit_id == &"":
		errors.append("%s: unit_id is empty" % label)
	if resource_cost < 0:
		errors.append("%s: resource_cost must not be negative" % label)
	if cooldown < 0.0:
		errors.append("%s: cooldown must not be negative" % label)
	if not ROLES.has(unit_role):
		errors.append("%s: unknown unit_role '%s'" % [label, unit_role])
	return errors
