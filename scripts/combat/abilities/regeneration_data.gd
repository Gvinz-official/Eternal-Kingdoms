class_name RegenerationData
extends AbilityData
## Slowly restores the owner's health (the Grove Guardian's living bark).

@export var health_per_second: float = 5.0


func create_component() -> CombatantComponent:
	var component := Regeneration.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if health_per_second <= 0.0:
		return PackedStringArray(["%s: health_per_second must be positive" % label])
	return PackedStringArray()
