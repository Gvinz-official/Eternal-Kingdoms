class_name OnHitEffectData
extends AbilityData
## Every attack applies a status effect to the target it hits (frost, stun).

@export var effect: StatusEffectData
@export_range(0.0, 1.0) var chance: float = 1.0


func create_component() -> CombatantComponent:
	var component := OnHitEffectAbility.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if effect == null:
		return PackedStringArray(["%s: on-hit ability has no effect" % label])
	return effect.validate(label)
