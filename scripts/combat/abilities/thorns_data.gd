class_name ThornsData
extends AbilityData
## Hurts attackers in contact: a share of every close-range hit the owner
## takes goes back to the attacker (the Shieldbearer's spiked shield).

## Share of the damage taken that is sent back.
@export_range(0.05, 2.0) var reflect_ratio: float = 0.3
## Only attackers this close (in cells) are hurt: thrown axes and arrows are not.
@export var reach_cells: float = 1.5
@export var damage_type: StringName = &"physical"


func create_component() -> CombatantComponent:
	var component := Thorns.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if reach_cells <= 0.0:
		errors.append("%s: thorns reach_cells must be positive" % label)
	if not [&"physical", &"magic", &"true"].has(damage_type):
		errors.append("%s: thorns damage_type must be physical, magic or true" % label)
	return errors
