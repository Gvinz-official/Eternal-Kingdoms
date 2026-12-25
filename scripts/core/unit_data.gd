class_name UnitData
extends CombatantData
## Static description of a player-controlled defender unit.
##
## All gameplay values live in .tres files under res://resources/units/ and are
## never hardcoded in scripts. Shared combat stats come from [CombatantData].

## Allowed values for [member unit_role] (see docs/GDD.md, "Unit behaviours").
const ROLES: Array[StringName] = [
	&"ranged", &"melee", &"tank", &"support",
	&"economy", &"summoner", &"control", &"area_damage", &"trap",
]

@export var unit_id: StringName

@export_group("Deployment")
## Price in the faction's battle resource.
@export var resource_cost: int = 50
## Cost in the faction's second resource (the dwarves' metal), 0 = none.
@export var secondary_cost: int = 0
## Card recharge time in seconds after a successful placement.
@export var cooldown: float = 5.0

@export_group("Behaviour")
@export var unit_role: StringName

@export_group("Economy")
## Resource produced per cycle by a ResourceProducer component (0 = none).
@export var production_amount: int = 0
## Seconds between productions.
@export var production_interval: float = 0.0
## Seconds before the first production after placement.
@export var first_production_delay: float = 0.0
## Each production gives this much more than the last (0: always the same).
@export var production_growth: int = 0
## Ceiling of a growing production (used when production_growth > 0).
@export var production_max: int = 0
## Produces the faction's second resource (metal) instead of the main one.
@export var produces_secondary: bool = false


## Returns a list of human-readable problems; an empty list means valid.
func validate() -> PackedStringArray:
	var label := String(unit_id) if unit_id != &"" else resource_path
	var errors := validate_common(label)
	if unit_id == &"":
		errors.append("%s: unit_id is empty" % label)
	if resource_cost < 0:
		errors.append("%s: resource_cost must not be negative" % label)
	if secondary_cost < 0:
		errors.append("%s: secondary_cost must not be negative" % label)
	if cooldown < 0.0:
		errors.append("%s: cooldown must not be negative" % label)
	if not ROLES.has(unit_role):
		errors.append("%s: unknown unit_role '%s'" % [label, unit_role])
	if production_amount < 0 or production_interval < 0.0 or first_production_delay < 0.0:
		errors.append("%s: production values must not be negative" % label)
	if production_amount > 0 and production_interval <= 0.0:
		errors.append("%s: production_interval must be positive when producing" % label)
	if production_growth < 0:
		errors.append("%s: production_growth must not be negative" % label)
	if production_growth > 0 and production_max < production_amount:
		errors.append("%s: production_max must be at least production_amount when growing" % label)
	if unit_role == &"economy" and production_amount <= 0:
		errors.append("%s: an economy unit must produce resource" % label)
	return errors
