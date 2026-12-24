class_name GridOverlay
extends Node2D
## Draws grid feedback on top of the field: cell hover highlight, blocked
## cells and a ghost preview of the selected unit. Pure presentation:
## it reads state from the parent GridManager and never changes it.

const VALID_COLOR := Color(0.55, 1.0, 0.6, 0.22)
const INVALID_COLOR := Color(1.0, 0.3, 0.25, 0.28)
const HOVER_COLOR := Color(1.0, 1.0, 1.0, 0.08)
const BLOCKED_COLOR := Color(0.0, 0.0, 0.0, 0.3)
const GHOST_OPACITY := 0.5

## Unit whose ghost is shown under the pointer (null = no card selected).
var preview_unit: UnitData:
	set(value):
		preview_unit = value
		queue_redraw()

@onready var grid: GridManager = get_parent() as GridManager


func _ready() -> void:
	grid.hovered_cell_changed.connect(func(_cell: Vector2i) -> void: queue_redraw())
	grid.cell_state_changed.connect(func(_cell: Vector2i) -> void: queue_redraw())


func _draw() -> void:
	for cell in grid.get_all_cells():
		if grid.is_blocked(cell):
			draw_rect(_cell_rect(cell), BLOCKED_COLOR)

	var cell := grid.hovered_cell
	if cell == GridManager.INVALID_CELL:
		return
	var rect := _cell_rect(cell)
	if preview_unit == null:
		draw_rect(rect, HOVER_COLOR)
		return
	var valid := grid.is_free(cell)
	draw_rect(rect, VALID_COLOR if valid else INVALID_COLOR)
	draw_rect(rect, Color(VALID_COLOR if valid else INVALID_COLOR, 0.8), false, 2.0)
	if valid:
		var feet := grid.cell_to_local(cell) + Vector2(0, grid.cell_size.y * 0.3)
		PlaceholderArt.draw_figure(self, preview_unit.placeholder_style, feet, 1.0,
			preview_unit.placeholder_tint, preview_unit.placeholder_accent, GHOST_OPACITY)


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * grid.cell_size, grid.cell_size).grow(-3.0)
