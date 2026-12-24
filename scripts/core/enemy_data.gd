class_name EnemyData
extends CombatantData
## Static description of an enemy type. Values live in res://resources/enemies/.

const ATTACK_TYPES: Array[StringName] = [&"melee", &"ranged"]

@export var enemy_id: StringName

@export_group("Movement")
## Walking speed in grid cells per second.
@export var move_speed: float = 0.22

@export_group("Behaviour")
@export var attack_type: StringName = &"melee"

@export_group("Rewards")
## Battle resource granted to the player when this enemy is destroyed.
@export var reward: int = 25


## Returns a list of human-readable problems; an empty list means valid.
func validate() -> PackedStringArray:
	var label := String(enemy_id) if enemy_id != &"" else resource_path
	var errors := validate_common(label)
	if enemy_id == &"":
		errors.append("%s: enemy_id is empty" % label)
	if move_speed <= 0.0:
		errors.append("%s: move_speed must be positive" % label)
	if not ATTACK_TYPES.has(attack_type):
		errors.append("%s: unknown attack_type '%s'" % [label, attack_type])
	if reward < 0:
		errors.append("%s: reward must not be negative" % label)
	return errors
