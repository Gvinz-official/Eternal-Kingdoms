class_name LifestealData
extends AbilityData
## The owner heals itself for a share of the damage it deals (the undead
## ghoul feeding on its prey).

@export_range(0.05, 2.0) var ratio: float = 0.5


func create_component() -> CombatantComponent:
	var component := Lifesteal.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	return PackedStringArray() if ratio > 0.0 else PackedStringArray(["%s: lifesteal ratio must be positive" % label])
