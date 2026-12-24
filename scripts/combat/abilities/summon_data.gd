class_name SummonData
extends AbilityData
## Periodically calls a temporary defender into a free cell in front of the
## owner (the Spirit Summoner's wolves). Summons vanish when their time is up
## or when the summoner dies.

@export var unit: UnitData
@export var interval: float = 12.0
@export var first_delay: float = 4.0
## Seconds a summon lives; 0 = until killed or its summoner dies.
@export var lifetime: float = 20.0
@export_range(1, 5) var max_active: int = 1
## How many cells to the right are searched for a free cell.
@export_range(1, 8) var search_cells: int = 3


func create_component() -> CombatantComponent:
	var component := Summoner.new()
	component.data = self
	return component


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if unit == null:
		errors.append("%s: summon has no unit" % label)
	if interval <= 0.0 or first_delay < 0.0 or lifetime < 0.0:
		errors.append("%s: summon timings are invalid" % label)
	return errors
