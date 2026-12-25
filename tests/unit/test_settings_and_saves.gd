extends TestCase
## Settings screen, graphics quality and save robustness
## (GDD sections 15 "Сохранения", 17 "Сохранения", 18, 19).

const PROGRESSION := "res://scripts/progression/progression_manager.gd"
const SAVE := "user://test_settings_unit.cfg"

var progression: Node


func before_each() -> void:
	_clean()
	progression = null


func after_each() -> void:
	if is_instance_valid(progression):
		progression.free()
	_clean()
	ProgressionManager.reset_progress()
	ProgressionManager.set_setting("quality", "high")
	ProgressionManager.set_setting("music_volume", 0.6)
	ProgressionManager.set_setting("sfx_volume", 0.8)
	GameManager.set_locale("en", false)


func _clean() -> void:
	for path in [SAVE, SAVE + ".tmp", SAVE + ".corrupt"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _new_progression() -> Node:
	var node: Node = load(PROGRESSION).new()
	node.configure(SAVE)
	add_child(node)
	return node


func _write(sections: Dictionary) -> void:
	var file := ConfigFile.new()
	for section: String in sections:
		for key: String in sections[section]:
			file.set_value(section, key, sections[section][key])
	file.save(SAVE)


# --- Saves -------------------------------------------------------------------

func test_settings_survive_a_restart() -> void:
	progression = _new_progression()
	progression.set_setting("music_volume", 0.25)
	progression.set_setting("sfx_volume", 0.4)
	progression.set_setting("quality", "low")
	progression.set_setting("fullscreen", true)
	progression.set_locale("ru")
	progression.free()
	progression = _new_progression()
	assert_almost_eq(progression.get_music_volume(), 0.25)
	assert_almost_eq(progression.get_sfx_volume(), 0.4)
	assert_eq(progression.get_quality(), "low")
	assert_true(progression.is_fullscreen())
	assert_eq(progression.get_locale(), "ru")


func test_invalid_settings_are_refused() -> void:
	progression = _new_progression()
	progression.set_setting("music_volume", 7.0)
	assert_almost_eq(progression.get_music_volume(), 1.0, 0.0001, "volume clamped")
	progression.set_setting("sfx_volume", -1.0)
	assert_almost_eq(progression.get_sfx_volume(), 0.0, 0.0001, "volume clamped")
	progression.set_setting("quality", "ultra")
	assert_eq(progression.get_quality(), "high", "unknown quality ignored")


func test_version_one_save_is_upgraded() -> void:
	_write({"meta": {"version": 1}, "progress": {"faction": "elves", "gold": 120, "marks": 2,
		"completed_levels": PackedStringArray(["forest_edge_1"])}, "settings": {"locale": "ru"}})
	progression = _new_progression()
	assert_false(progression.was_save_corrupt(), "an old save is not damaged")
	assert_eq(progression.get_gold(), 120, "progress kept")
	assert_true(progression.is_level_completed(&"forest_edge_1"))
	assert_eq(progression.get_locale(), "ru")
	assert_almost_eq(progression.get_music_volume(), SaveManager.default_data().music_volume, 0.0001,
		"new settings get defaults")
	assert_eq(progression.get_quality(), "high")
	var elves := FactionManager.get_faction(&"elves")
	assert_eq(progression.get_upgrade_level(elves.upgrades[0]), 0, "no upgrades yet")
	# Any change writes the new version.
	progression.set_setting("quality", "low")
	var file := ConfigFile.new()
	file.load(SAVE)
	assert_eq(file.get_value("meta", "version"), SaveManager.VERSION, "rewritten as the current version")


func test_newer_save_is_read_as_far_as_known() -> void:
	_write({"meta": {"version": SaveManager.VERSION + 5}, "progress": {"gold": 77, "future_field": [1, 2]},
		"settings": {"quality": "low"}})
	progression = _new_progression()
	assert_false(progression.was_save_corrupt())
	assert_eq(progression.get_gold(), 77)
	assert_eq(progression.get_quality(), "low")


func test_tampered_values_are_sanitised() -> void:
	_write({"meta": {"version": 2}, "progress": {
		"gold": "lots", "marks": -5,
		"upgrades": {"sorcerer_runes": 99, "novice_growth": -2, "frost_focus": "max", 42: 1, "": 2},
		"unlocked_units": ["frost_seer", 5, "", "frost_seer"]},
		"settings": {"music_volume": "loud", "sfx_volume": 3.5, "quality": 7, "fullscreen": "yes"}})
	progression = _new_progression()
	assert_eq(progression.get_gold(), 0, "non-number gold reset")
	assert_eq(progression.get_marks(), 0, "negative marks reset")
	var elves := FactionManager.get_faction(&"elves")
	var runes: UpgradeData
	var growth: UpgradeData
	for upgrade in elves.upgrades:
		if upgrade.upgrade_id == &"sorcerer_runes":
			runes = upgrade
		elif upgrade.upgrade_id == &"novice_growth":
			growth = upgrade
	assert_eq(progression.get_upgrade_level(runes), runes.get_max_level(), "huge level clamped to the maximum")
	assert_eq(progression.get_upgrade_level(growth), 0, "negative level dropped")
	assert_true(progression.is_unit_unlocked(elves, elves.get_unit(&"frost_seer")), "valid id kept once")
	assert_almost_eq(progression.get_music_volume(), SaveManager.default_data().music_volume, 0.0001)
	assert_almost_eq(progression.get_sfx_volume(), 1.0, 0.0001, "volume clamped")
	assert_eq(progression.get_quality(), "high")
	assert_false(progression.is_fullscreen())


func test_interrupted_save_keeps_the_previous_file() -> void:
	progression = _new_progression()
	progression.set_setting("quality", "low")
	# A leftover temporary file from a crash mid-save must not be read.
	var temp := FileAccess.open(SAVE + ".tmp", FileAccess.WRITE)
	temp.store_string("half written")
	temp.close()
	progression.free()
	progression = _new_progression()
	assert_false(progression.was_save_corrupt())
	assert_eq(progression.get_quality(), "low", "the last complete save is used")


func test_reset_keeps_settings() -> void:
	progression = _new_progression()
	progression.set_setting("sfx_volume", 0.3)
	progression.set_locale("ru")
	progression.reset_progress()
	assert_almost_eq(progression.get_sfx_volume(), 0.3, 0.0001)
	assert_eq(progression.get_locale(), "ru")
	assert_eq(progression.get_gold(), 0)


# --- Settings screen and quality ----------------------------------------------

func test_settings_panel_changes_and_saves_settings() -> void:
	var panel := SettingsPanel.open_over(self)
	await wait_frames(1)
	panel.get_music_slider().value = 30
	assert_almost_eq(ProgressionManager.get_music_volume(), 0.3, 0.0001, "music slider saves")
	panel.get_sfx_slider().value = 0
	assert_almost_eq(ProgressionManager.get_sfx_volume(), 0.0, 0.0001)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioManager.BUS_SFX)), "sounds muted")
	panel.get_quality_option().item_selected.emit(1)
	assert_eq(ProgressionManager.get_quality(), "low")
	var ru := SettingsPanel.LANGUAGES.map(func(e: Array) -> String: return e[0]).find("ru")
	panel.get_language_option().item_selected.emit(ru)
	assert_eq(TranslationServer.get_locale(), "ru", "language switches at once")
	assert_eq(ProgressionManager.get_locale(), "ru", "and is saved")
	var closed := [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	panel.close()
	await wait_frames(1)
	assert_true(closed[0])
	assert_false(is_instance_valid(panel), "panel removed")


func test_settings_open_from_menu_and_paused_battle() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await wait_frames(1)
	var panel: SettingsPanel = menu.open_settings()
	assert_true(panel.is_inside_tree())
	panel.close()
	await wait_frames(1)
	menu.free()

	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(1)
	battle.set_paused(true)
	var in_battle: SettingsPanel = battle.hud.open_settings()
	await wait_frames(2)
	assert_true(get_tree().paused, "battle stays paused")
	in_battle.get_music_slider().value = 50
	assert_almost_eq(ProgressionManager.get_music_volume(), 0.5, 0.0001, "panel works while paused")
	in_battle.close()
	battle.set_paused(false)
	battle.free()


func test_low_quality_limits_effects_and_hides_fireflies() -> void:
	var fireflies := Fireflies.new()
	add_child(fireflies)
	var combat := CombatManager.new()
	add_child(combat)
	assert_true(fireflies.visible)
	assert_eq(combat.get_effect_limit(), CombatManager.MAX_ACTIVE_EFFECTS)
	ProgressionManager.set_setting("quality", "low")
	assert_false(fireflies.visible, "fireflies off on weak devices")
	assert_eq(combat.get_effect_limit(), CombatManager.MAX_ACTIVE_EFFECTS_LOW)
	fireflies.free()
	combat.free()
