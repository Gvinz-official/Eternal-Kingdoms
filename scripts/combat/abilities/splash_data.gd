class_name SplashData
extends AbilityData
## Hits also damage the other enemies of the lane around the impact point.

## Radius around the impact, in cells.
@export var radius_cells: float = 0.8
## Share of the hit's damage dealt to the others.
@export_range(0.0, 1.0) var damage_ratio: float = 0.6


func create_component() -> CombatantComponent:
	var component := SplashAbility.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	if radius_cells <= 0.0 or damage_ratio <= 0.0:
		return PackedStringArray(["%s: splash radius and ratio must be positive" % label])
	return PackedStringArray()
