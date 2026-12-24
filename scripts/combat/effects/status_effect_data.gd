class_name StatusEffectData
extends Resource
## A timed state applied to a combatant: slow, stun, weakness, rage, war
## drums... Effects only scale stats; the systems that read those stats
## (movement, attacks, damage) do not know which effect changed them.

## Effects with the same id do not stack: a new one refreshes the old one.
@export var effect_id: StringName
## Seconds; 0 or less means "until removed" (auras keep refreshing it).
@export var duration: float = 3.0

@export_group("Multipliers")
@export var move_speed_mult: float = 1.0
@export var attack_speed_mult: float = 1.0
@export var damage_mult: float = 1.0

@export_group("Defence")
## Added to armour (negative values weaken the target).
@export var armor_bonus: float = 0.0

@export_group("Source")
## The effect ends as soon as the combatant that applied it dies
## (auras, war cries). Effects of finished hits (slow) do not need this.
@export var ends_with_source: bool = false

@export_group("Presentation")
## Tint of the affected figure; the strongest-priority effect wins.
@export var tint: Color = Color(1, 1, 1, 1)
@export var tint_priority: int = 0


func get_multiplier(stat: StringName) -> float:
	match stat:
		&"move_speed":
			return move_speed_mult
		&"attack_speed":
			return attack_speed_mult
		&"damage":
			return damage_mult
	return 1.0


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if effect_id == &"":
		errors.append("%s: effect_id is empty" % label)
	if move_speed_mult < 0.0 or attack_speed_mult < 0.0 or damage_mult < 0.0:
		errors.append("%s: effect multipliers must not be negative" % label)
	return errors
