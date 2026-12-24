extends TestCase
## Russian and English must contain the same keys, and runtime switching
## must work (GDD section 19).

const LOCALIZATION_DIR := "res://localization/"


func after_each() -> void:
	GameManager.set_locale("en")


func test_ru_and_en_have_identical_keys() -> void:
	var en := _read_keys("en.csv")
	var ru := _read_keys("ru.csv")
	assert_true(en.size() > 0)
	for key in en:
		assert_true(ru.has(key), "missing in ru.csv: %s" % key)
	for key in ru:
		assert_true(en.has(key), "missing in en.csv: %s" % key)


func test_data_text_keys_exist_in_localization() -> void:
	var en := _read_keys("en.csv")
	for faction in FactionManager.get_factions():
		assert_true(en.has(faction.display_name), faction.display_name)
		assert_true(en.has(faction.description), faction.description)
		for unit in faction.units:
			assert_true(en.has(unit.display_name), unit.display_name)
			assert_true(en.has(unit.description), unit.description)


func test_language_switches_at_runtime() -> void:
	assert_eq(GameManager.set_locale("ru_RU"), "ru")
	assert_eq(tr("MENU_PLAY"), "Играть")
	assert_eq(GameManager.cycle_locale(), "en")
	assert_eq(tr("MENU_PLAY"), "Play")


func test_unsupported_locale_falls_back_to_english() -> void:
	assert_eq(GameManager.set_locale("de_DE"), "en")


func _read_keys(file_name: String) -> Dictionary:
	var keys := {}
	var file := FileAccess.open(LOCALIZATION_DIR + file_name, FileAccess.READ)
	if file == null:
		fail("cannot open %s" % file_name)
		return keys
	file.get_csv_line()  # header
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() >= 2 and not line[0].is_empty():
			if keys.has(line[0]):
				fail("duplicate key %s in %s" % [line[0], file_name])
			keys[line[0]] = line[1]
	return keys
