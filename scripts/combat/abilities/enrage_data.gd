class_name EnrageData
extends AbilityData
## Below a share of its health the owner flies into a permanent rage.

@export_range(0.05, 1.0) var health_threshold: float = 0.5
## Should have no duration (lasts until death).
@export var effect: StatusEffectData


func create_component() -> CombatantComponent:
	var component := Enrage.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if effect == null:
		return PackedStringArray(["%s: enrage has no effect" % label])
	return effect.validate(label)
