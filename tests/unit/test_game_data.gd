extends TestCase
## Every game data resource must pass validation (GDD section 14).

const CATALOG_PATH := "res://resources/factions/faction_catalog.tres"
const UNITS_DIR := "res://resources/units/"


func test_faction_catalog_is_valid() -> void:
	var catalog := load(CATALOG_PATH) as FactionCatalog
	assert_not_null(catalog)
	assert_empty(catalog.validate())
	assert_true(catalog.factions.size() >= 1)


func test_every_unit_resource_is_valid_and_spawns_a_defender() -> void:
	var paths := _find_resources(UNITS_DIR)
	assert_true(paths.size() >= 1, "at least one unit resource exists")
	for path in paths:
		var unit := load(path) as UnitData
		assert_not_null(unit, path)
		if unit == null:
			continue
		assert_empty(unit.validate(), path)
		var instance := unit.character_scene.instantiate()
		assert_true(instance is Defender, "%s: character_scene root must be a Defender" % path)
		instance.free()


func test_elves_are_playable_and_start_with_the_forest_novice() -> void:
	var elves := FactionManager.get_faction(&"elves")
	assert_not_null(elves)
	assert_true(elves.is_playable)
	var novice := elves.get_unit(&"forest_novice")
	assert_not_null(novice)
	assert_eq(novice.resource_cost, 50, "matches the GDD prototype value")


func test_validation_reports_broken_unit() -> void:
	var unit := UnitData.new()
	unit.health = -1.0
	unit.unit_role = &"nonsense"
	var errors := unit.validate()
	assert_true(errors.size() >= 4, "; ".join(errors))


func test_validation_reports_duplicate_units_in_faction() -> void:
	var novice: UnitData = load("res://resources/units/elves/forest_novice.tres")
	var faction := FactionData.new()
	faction.faction_id = &"test"
	faction.display_name = "X"
	faction.is_playable = true
	faction.units = [novice, novice]
	assert_false(faction.validate().is_empty())


func test_faction_manager_selects_only_playable_factions() -> void:
	assert_eq(FactionManager.get_selected_faction().faction_id, &"elves")
	assert_false(FactionManager.select_faction(&"does_not_exist"))
	assert_eq(FactionManager.get_selected_faction().faction_id, &"elves")


func _find_resources(dir_path: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in ResourceLoader.list_directory(dir_path):
		if file.ends_with("/"):
			found.append_array(_find_resources(dir_path + file))
		elif file.ends_with(".tres") or file.ends_with(".res"):
			found.append(dir_path + file)
	return found
