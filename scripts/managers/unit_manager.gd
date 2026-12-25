class_name UnitManager
extends Node2D
## UnitManager: validates and performs defender placement and removal.
##
## Defenders are children of this node (y-sorted so lower lanes draw on top).
## The manager keeps the grid occupancy in sync with living defenders.
## Economy checks (cost, card cooldown) are layered on top in Stage 3 by the
## battle controller; this class only answers "can this unit stand here?".

signal unit_placed(defender: Defender, cell: Vector2i)
signal unit_removed(defender: Defender, cell: Vector2i)
signal placement_failed(result: PlacementResult, cell: Vector2i)
## Forwarded from ResourceProducer components of placed defenders.
signal resource_produced(amount: int, origin: Vector2)
signal secondary_produced(amount: int, origin: Vector2)

enum PlacementResult {
	OK,
	NO_UNIT,
	INVALID_DATA,
	OUT_OF_FIELD,
	CELL_BLOCKED,
	CELL_OCCUPIED,
}

@export var grid: GridManager
## Combat coordinator injected into placed defenders (optional in tests).
@export var combat: CombatManager


func _ready() -> void:
	y_sort_enabled = true


func can_place(unit_data: UnitData, cell: Vector2i) -> PlacementResult:
	if unit_data == null:
		return PlacementResult.NO_UNIT
	if not unit_data.validate().is_empty():
		return PlacementResult.INVALID_DATA
	if grid == null or not grid.is_inside(cell):
		return PlacementResult.OUT_OF_FIELD
	if grid.is_blocked(cell):
		return PlacementResult.CELL_BLOCKED
	if grid.is_occupied(cell):
		return PlacementResult.CELL_OCCUPIED
	return PlacementResult.OK


## Places a defender. Returns it, or null (and emits placement_failed).
func place_unit(unit_data: UnitData, cell: Vector2i) -> Defender:
	var result := can_place(unit_data, cell)
	if result != PlacementResult.OK:
		placement_failed.emit(result, cell)
		return null
	var defender := unit_data.character_scene.instantiate() as Defender
	if defender == null:
		push_error("UnitManager: character_scene of '%s' is not a Defender" % unit_data.unit_id)
		placement_failed.emit(PlacementResult.INVALID_DATA, cell)
		return null
	defender.setup(unit_data, cell)
	defender.combat = combat
	defender.position = to_local(grid.cell_to_global(cell))
	grid.occupy(cell, defender)
	for component in defender.get_children():
		if component is ResourceProducer:
			(component as ResourceProducer).multiplier = grid.get_production_multiplier(cell)
			(component as ResourceProducer).resource_produced.connect(resource_produced.emit)
			(component as ResourceProducer).secondary_produced.connect(secondary_produced.emit)
	defender.died.connect(_on_defender_died)
	defender.tree_exiting.connect(_on_defender_exiting.bind(defender, cell))
	add_child(defender)
	unit_placed.emit(defender, cell)
	return defender


## Removes the defender standing on a cell. Returns false if the cell is empty.
func remove_unit_at(cell: Vector2i) -> bool:
	var defender := get_unit_at(cell)
	if defender == null:
		return false
	_release(defender, cell)
	defender.queue_free()
	return true


func get_unit_at(cell: Vector2i) -> Defender:
	if grid == null:
		return null
	return grid.get_occupant(cell) as Defender


func get_units() -> Array[Defender]:
	var result: Array[Defender] = []
	for child in get_children():
		var defender := child as Defender
		if defender != null and not defender.is_queued_for_deletion():
			result.append(defender)
	return result


func clear_units() -> void:
	for defender in get_units():
		remove_unit_at(defender.cell)


func _on_defender_died(combatant: Combatant) -> void:
	var defender := combatant as Defender
	_release(defender, defender.cell)


func _on_defender_exiting(defender: Defender, cell: Vector2i) -> void:
	# Safety net: a defender freed by any other code path still frees its cell.
	_release(defender, cell)


func _release(defender: Defender, cell: Vector2i) -> void:
	if grid != null and grid.release(cell, defender):
		unit_removed.emit(defender, cell)
