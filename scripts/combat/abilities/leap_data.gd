class_name LeapData
extends AbilityData
## The first defender that blocks the owner is jumped over (wolf riders).

## Seconds the jump takes.
@export var duration: float = 0.5
## Extra distance past the jumped defender, in cells.
@export var landing_cells: float = 0.45
## Optional effect applied after landing (e.g. slower after the jump).
@export var after_effect: StatusEffectData


func create_component() -> CombatantComponent:
	var component := Leap.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if duration <= 0.0 or landing_cells < 0.0:
		return PackedStringArray(["%s: leap duration/landing are invalid" % label])
	return PackedStringArray()
