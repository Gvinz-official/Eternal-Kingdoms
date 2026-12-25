class_name GridManager
extends Node2D
## GridManager: the 5×9 battle grid (custom cell coordinate system).
##
## Cell coordinates are Vector2i(column, row): column 0 is next to the base
## on the left, column 8 is next to the enemy spawn on the right; row 0 is the
## top lane. The node origin is the top-left corner of cell (0, 0).
## The grid owns cell occupancy and pointer input; it knows nothing about
## units, economy or combat.

## Emitted when the player presses (clicks/taps) a cell inside the field.
signal cell_pressed(cell: Vector2i)
## Emitted when the pointer moves to another cell; INVALID_CELL when it leaves.
signal hovered_cell_changed(cell: Vector2i)
## Emitted when a cell becomes occupied, free, blocked or unblocked.
signal cell_state_changed(cell: Vector2i)

const ROWS := 5
const COLUMNS := 9
const INVALID_CELL := Vector2i(-1, -1)

@export var cell_size: Vector2 = Vector2(104, 112)
## When false the grid ignores pointer input (pause, cutscenes, game over).
@export var input_enabled: bool = true

var hovered_cell: Vector2i = INVALID_CELL

var _occupants: Dictionary = {}  # Vector2i -> Node
var _blocked: Dictionary = {}  # Vector2i -> true
var _fertile: Dictionary = {}  # Vector2i -> production multiplier


# --- Geometry ----------------------------------------------------------------

func is_inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < ROWS


func get_field_size() -> Vector2:
	return Vector2(COLUMNS * cell_size.x, ROWS * cell_size.y)


## Field rectangle in this node's local coordinates.
func get_field_rect() -> Rect2:
	return Rect2(Vector2.ZERO, get_field_size())


## Centre of a cell in local coordinates.
func cell_to_local(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 0.5) * cell_size.x, (cell.y + 0.5) * cell_size.y)


func cell_to_global(cell: Vector2i) -> Vector2:
	return to_global(cell_to_local(cell))


## Returns INVALID_CELL for positions outside the field.
func local_to_cell(local_position: Vector2) -> Vector2i:
	if local_position.x < 0.0 or local_position.y < 0.0:
		return INVALID_CELL
	var cell := Vector2i(
		floori(local_position.x / cell_size.x),
		floori(local_position.y / cell_size.y))
	return cell if is_inside(cell) else INVALID_CELL


func global_to_cell(global_pos: Vector2) -> Vector2i:
	return local_to_cell(to_local(global_pos))


## Local Y coordinate of a lane centre (used by enemies and projectiles).
func get_lane_y(row: int) -> float:
	return (row + 0.5) * cell_size.y


func get_all_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row in ROWS:
		for column in COLUMNS:
			cells.append(Vector2i(column, row))
	return cells


# --- Occupancy ---------------------------------------------------------------

func is_blocked(cell: Vector2i) -> bool:
	return _blocked.has(cell)


## Marks terrain cells where nothing may be placed (water, rocks, ...).
func set_blocked(cell: Vector2i, blocked: bool) -> void:
	if not is_inside(cell):
		return
	if blocked:
		_blocked[cell] = true
	else:
		_blocked.erase(cell)
	cell_state_changed.emit(cell)


## Wheat fields: economy units placed there produce [member fertile_bonus]
## times as much.
func set_fertile(cell: Vector2i, bonus: float) -> void:
	if is_inside(cell):
		_fertile[cell] = bonus


func is_fertile(cell: Vector2i) -> bool:
	return _fertile.has(cell)


## Production multiplier of the cell (1 off the fields).
func get_production_multiplier(cell: Vector2i) -> float:
	return float(_fertile.get(cell, 1.0))


func get_fertile_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	cells.assign(_fertile.keys())
	return cells


func is_occupied(cell: Vector2i) -> bool:
	return get_occupant(cell) != null


func get_occupant(cell: Vector2i) -> Node:
	if not _occupants.has(cell):
		return null
	# Check validity before any typed assignment: the node may have been freed.
	if not is_instance_valid(_occupants[cell]):
		_occupants.erase(cell)
		return null
	return _occupants[cell]


## True if a unit may be placed on the cell.
func is_free(cell: Vector2i) -> bool:
	return is_inside(cell) and not is_blocked(cell) and not is_occupied(cell)


## Claims a free cell for a node. Returns false if the cell is not free.
func occupy(cell: Vector2i, occupant: Node) -> bool:
	if occupant == null or not is_free(cell):
		return false
	_occupants[cell] = occupant
	cell_state_changed.emit(cell)
	return true


## Frees a cell. If [param expected] is given, the cell is only released when
## it is still held by that node (protects against stale callbacks).
func release(cell: Vector2i, expected: Node = null) -> bool:
	if not _occupants.has(cell):
		return false
	if expected != null and _occupants[cell] != expected:
		return false
	_occupants.erase(cell)
	cell_state_changed.emit(cell)
	return true


func get_occupied_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in _occupants.keys():
		if get_occupant(cell) != null:
			cells.append(cell)
	return cells


# --- Input -------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseMotion:
		_update_hover(local_to_cell(make_input_local(event).position))
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
			return
		var cell := local_to_cell(make_input_local(event).position)
		_update_hover(cell)
		if cell != INVALID_CELL:
			get_viewport().set_input_as_handled()
			cell_pressed.emit(cell)


func _update_hover(cell: Vector2i) -> void:
	if cell == hovered_cell:
		return
	hovered_cell = cell
	hovered_cell_changed.emit(cell)


func _notification(what: int) -> void:
	# Touch screens have no hover: forget the cell when the pointer leaves.
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_update_hover(INVALID_CELL)
