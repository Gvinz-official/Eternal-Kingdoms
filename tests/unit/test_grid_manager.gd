extends TestCase
## Grid checks from GDD section 17 ("Поле").

var grid: GridManager


func before_each() -> void:
	grid = GridManager.new()
	add_child(grid)


func after_each() -> void:
	grid.free()


func test_grid_has_45_cells_all_inside_and_free() -> void:
	var cells := grid.get_all_cells()
	assert_eq(cells.size(), 45)
	assert_eq(GridManager.ROWS, 5)
	assert_eq(GridManager.COLUMNS, 9)
	for cell in cells:
		assert_true(grid.is_inside(cell), str(cell))
		assert_true(grid.is_free(cell), str(cell))


func test_cells_outside_the_field_are_rejected() -> void:
	for cell in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(9, 0), Vector2i(0, 5), Vector2i(20, 20)]:
		assert_false(grid.is_inside(cell), str(cell))
		assert_false(grid.is_free(cell), str(cell))
		assert_false(grid.occupy(cell, self), str(cell))


func test_cell_and_position_conversion_round_trip() -> void:
	for cell in grid.get_all_cells():
		assert_eq(grid.local_to_cell(grid.cell_to_local(cell)), cell)
	assert_eq(grid.local_to_cell(Vector2(-1, 10)), GridManager.INVALID_CELL)
	assert_eq(grid.local_to_cell(grid.get_field_size() + Vector2.ONE), GridManager.INVALID_CELL)
	# Edges: the last pixel of the field still maps to the last cell.
	assert_eq(grid.local_to_cell(grid.get_field_size() - Vector2(0.5, 0.5)), Vector2i(8, 4))


func test_global_conversion_respects_node_position() -> void:
	grid.position = Vector2(150, 136)
	var cell := Vector2i(3, 2)
	assert_eq(grid.global_to_cell(grid.cell_to_global(cell)), cell)
	assert_eq(grid.global_to_cell(Vector2(10, 10)), GridManager.INVALID_CELL)


func test_a_cell_holds_only_one_occupant() -> void:
	var a := Node.new()
	var b := Node.new()
	assert_true(grid.occupy(Vector2i(2, 2), a))
	assert_false(grid.occupy(Vector2i(2, 2), b), "second occupant must be refused")
	assert_eq(grid.get_occupant(Vector2i(2, 2)), a)
	a.free()
	b.free()


func test_release_only_frees_the_expected_occupant() -> void:
	var a := Node.new()
	var b := Node.new()
	grid.occupy(Vector2i(0, 0), a)
	assert_false(grid.release(Vector2i(0, 0), b))
	assert_true(grid.is_occupied(Vector2i(0, 0)))
	assert_true(grid.release(Vector2i(0, 0), a))
	assert_true(grid.is_free(Vector2i(0, 0)))
	assert_false(grid.release(Vector2i(0, 0)), "releasing an empty cell reports false")
	a.free()
	b.free()


func test_freed_occupant_does_not_keep_the_cell() -> void:
	var a := Node.new()
	grid.occupy(Vector2i(4, 1), a)
	a.free()
	assert_true(grid.is_free(Vector2i(4, 1)))


func test_blocked_cells_cannot_be_used() -> void:
	grid.set_blocked(Vector2i(5, 3), true)
	assert_false(grid.is_free(Vector2i(5, 3)))
	assert_false(grid.occupy(Vector2i(5, 3), self))
	grid.set_blocked(Vector2i(5, 3), false)
	assert_true(grid.is_free(Vector2i(5, 3)))


func test_state_signal_fires_on_changes() -> void:
	var changes: Array[Vector2i] = []
	grid.cell_state_changed.connect(func(c: Vector2i) -> void: changes.append(c))
	var a := Node.new()
	grid.occupy(Vector2i(1, 1), a)
	grid.release(Vector2i(1, 1), a)
	grid.set_blocked(Vector2i(2, 2), true)
	assert_eq(changes.size(), 3)
	a.free()


func test_lane_y_is_the_centre_of_each_row() -> void:
	for row in GridManager.ROWS:
		assert_almost_eq(grid.get_lane_y(row), grid.cell_to_local(Vector2i(0, row)).y)
