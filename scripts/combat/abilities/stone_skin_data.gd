class_name StoneSkinData
extends AbilityData
## No single hit hurts the owner more than [member max_damage_per_hit]
## (after armour): the Ironbreaker's runic stone skin. Many small blows still
## wear it down; one huge blow does not.

@export var max_damage_per_hit: float = 40.0


func create_component() -> CombatantComponent:
	var component := StoneSkin.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if max_damage_per_hit <= 0.0:
		errors.append("%s: stone skin max_damage_per_hit must be positive" % label)
	return errors
