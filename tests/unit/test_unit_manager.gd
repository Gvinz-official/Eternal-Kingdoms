extends TestCase
## Placement and removal checks (GDD sections 4.2 and 17).

const NOVICE_PATH := "res://resources/units/elves/forest_novice.tres"

var grid: GridManager
var units: UnitManager
var novice: UnitData


func before_each() -> void:
	novice = load(NOVICE_PATH)
	grid = GridManager.new()
	add_child(grid)
	units = UnitManager.new()
	units.grid = grid
	add_child(units)


func after_each() -> void:
	units.free()
	grid.free()


func test_unit_can_be_placed_on_every_cell() -> void:
	for cell in grid.get_all_cells():
		var defender := units.place_unit(novice, cell)
		assert_not_null(defender, "cell %s" % cell)
	assert_eq(units.get_units().size(), 45)
	assert_eq(grid.get_occupied_cells().size(), 45)


func test_placed_unit_is_set_up_from_data() -> void:
	var defender := units.place_unit(novice, Vector2i(3, 1))
	assert_eq(defender.data, novice)
	assert_eq(defender.cell, Vector2i(3, 1))
	assert_almost_eq(defender.health.current_health, novice.health)
	assert_eq(defender.position, grid.cell_to_local(Vector2i(3, 1)))
	assert_eq(units.get_unit_at(Vector2i(3, 1)), defender)


func test_two_units_cannot_share_a_cell() -> void:
	var failures: Array = []
	units.placement_failed.connect(func(r: int, c: Vector2i) -> void: failures.append([r, c]))
	assert_not_null(units.place_unit(novice, Vector2i(2, 2)))
	assert_null(units.place_unit(novice, Vector2i(2, 2)))
	assert_eq(units.get_units().size(), 1)
	assert_eq(failures, [[UnitManager.PlacementResult.CELL_OCCUPIED, Vector2i(2, 2)]])


func test_units_cannot_be_placed_outside_the_field() -> void:
	for cell in [Vector2i(-1, 0), Vector2i(9, 2), Vector2i(4, 5), GridManager.INVALID_CELL]:
		assert_eq(units.can_place(novice, cell), UnitManager.PlacementResult.OUT_OF_FIELD)
		assert_null(units.place_unit(novice, cell))
	assert_eq(units.get_units().size(), 0)


func test_blocked_cell_and_missing_unit_are_rejected() -> void:
	grid.set_blocked(Vector2i(1, 1), true)
	assert_eq(units.can_place(novice, Vector2i(1, 1)), UnitManager.PlacementResult.CELL_BLOCKED)
	assert_eq(units.can_place(null, Vector2i(0, 0)), UnitManager.PlacementResult.NO_UNIT)


func test_invalid_data_is_rejected() -> void:
	var broken := novice.duplicate() as UnitData
	broken.unit_role = &"dancer"
	assert_eq(units.can_place(broken, Vector2i(0, 0)), UnitManager.PlacementResult.INVALID_DATA)
	assert_null(units.place_unit(broken, Vector2i(0, 0)))


func test_removing_a_unit_frees_its_cell() -> void:
	var removed: Array = []
	units.unit_removed.connect(func(d: Defender, c: Vector2i) -> void: removed.append(c))
	units.place_unit(novice, Vector2i(5, 4))
	assert_true(units.remove_unit_at(Vector2i(5, 4)))
	assert_true(grid.is_free(Vector2i(5, 4)))
	assert_false(units.remove_unit_at(Vector2i(5, 4)), "nothing left to remove")
	await wait_frames(1)
	assert_eq(units.get_units().size(), 0)
	assert_eq(removed, [Vector2i(5, 4)], "unit_removed must fire exactly once")
	assert_not_null(units.place_unit(novice, Vector2i(5, 4)), "cell can be reused")


func test_dead_unit_is_removed_and_frees_its_cell() -> void:
	var removed: Array = []
	units.unit_removed.connect(func(d: Defender, c: Vector2i) -> void: removed.append(c))
	var defender := units.place_unit(novice, Vector2i(0, 3))
	defender.health.take_damage(novice.health + 10.0)
	assert_true(grid.is_free(Vector2i(0, 3)), "cell is freed immediately on death")
	await simulate(Combatant.DEATH_DURATION + 0.1)
	assert_false(is_instance_valid(defender), "dead defender is deleted after its death animation")
	assert_eq(removed.size(), 1)


func test_unit_freed_elsewhere_still_releases_its_cell() -> void:
	var defender := units.place_unit(novice, Vector2i(7, 0))
	defender.free()
	assert_true(grid.is_free(Vector2i(7, 0)))


func test_clear_units_empties_the_field() -> void:
	units.place_unit(novice, Vector2i(0, 0))
	units.place_unit(novice, Vector2i(1, 1))
	units.clear_units()
	assert_eq(grid.get_occupied_cells().size(), 0)
