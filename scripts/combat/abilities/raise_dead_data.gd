class_name RaiseDeadData
extends AbilityData
## When an enemy dies near the owner, its corpse rises as an undead defender
## on a free cell where it fell (the necromancer). Numbers grow with the
## slaughter: the more the line kills, the more it raises.

@export var unit: UnitData
## How close (in cells along the lanes) the death must be.
@export var radius_cells: float = 3.0
@export_range(0, 2) var lane_radius: int = 1
## Seconds a risen corpse lasts (0 = until destroyed).
@export var lifetime: float = 25.0
@export_range(1, 6) var max_active: int = 3


func create_component() -> CombatantComponent:
	var component := RaiseDead.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if unit == null:
		errors.append("%s: raise dead needs a unit to raise" % label)
	if radius_cells <= 0.0 or lifetime < 0.0:
		errors.append("%s: raise dead radius and lifetime invalid" % label)
	return errors
