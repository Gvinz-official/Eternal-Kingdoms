class_name ShieldData
extends AbilityData
## A shield absorbs incoming damage until broken (shieldbearers).

@export var shield_health: float = 250.0
## Optional effect applied when the shield breaks (e.g. the bearer charges).
@export var broken_effect: StatusEffectData


func create_component() -> CombatantComponent:
	var component := Shield.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if shield_health <= 0.0:
		return PackedStringArray(["%s: shield_health must be positive" % label])
	return PackedStringArray()
