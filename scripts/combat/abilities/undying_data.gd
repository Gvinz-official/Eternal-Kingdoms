class_name UndyingData
extends AbilityData
## The first blow that would destroy the owner leaves it standing: the bones
## pull back together with part of its health (the undead skeleton warrior).

@export_range(0.1, 1.0) var revive_health_ratio: float = 0.5
@export_range(1, 3) var charges: int = 1


func create_component() -> CombatantComponent:
	var component := Undying.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	return PackedStringArray() if revive_health_ratio > 0.0 and charges > 0 \
		else PackedStringArray(["%s: undying needs a positive health ratio and charges" % label])
