extends TestCase
## Campaign, progression and saves (GDD sections 7, 10, 15, 17 "Сохранения").

const PROGRESSION := "res://scripts/progression/progression_manager.gd"
const WORLD_MAP := "res://scripts/progression/world_map_manager.gd"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const SAVE := "user://test_progression_unit.cfg"

var progression: Node
var world: Node
var campaign: CampaignData
var elves: FactionData


func before_each() -> void:
	SaveManager.new(SAVE).delete()
	if FileAccess.file_exists(SAVE + ".corrupt"):
		DirAccess.remove_absolute(SAVE + ".corrupt")
	campaign = load(CAMPAIGN)
	elves = FactionManager.get_faction(&"elves")
	progression = _new_progression()
	world = load(WORLD_MAP).new()
	world.progression = progression
	world.campaign = campaign
	add_child(world)


func after_each() -> void:
	progression.free()
	world.free()
	SaveManager.new(SAVE).delete()
	ProgressionManager.reset_progress()
	GameManager.current_deck.clear()
	GameManager.current_territory = null


func _new_progression() -> Node:
	var node: Node = load(PROGRESSION).new()
	node.configure(SAVE)
	add_child(node)
	return node


func _territory(id: StringName) -> TerritoryData:
	return campaign.get_territory(id)


func _win(level_index: int) -> RewardResult:
	return progression.complete_level(_territory(&"forest_edge").levels[level_index], campaign)


# --- Campaign data -----------------------------------------------------------

func test_campaign_is_valid_and_starts_from_home() -> void:
	assert_empty(campaign.validate())
	assert_eq(world.get_status(_territory(&"heartwood")), TerritoryData.Status.CAPTURED, "home")
	assert_eq(world.get_status(_territory(&"forest_edge")), TerritoryData.Status.AVAILABLE, "next to home")
	assert_eq(world.get_status(_territory(&"blood_hills")), TerritoryData.Status.LOCKED, "far away")
	assert_eq(_territory(&"forest_edge").levels.size(), 5, "five levels")
	var types: Array = _territory(&"forest_edge").levels.map(func(l: LevelData) -> StringName: return l.level_type)
	assert_eq(types, [&"normal", &"normal", &"challenge", &"assault", &"boss"], "structure from the GDD")


func test_campaign_validation_reports_broken_links() -> void:
	var broken := campaign.duplicate() as CampaignData
	var territory := (_territory(&"forest_edge").duplicate() as TerritoryData)
	territory.linked_territories = [&"nowhere"]
	broken.territories = [_territory(&"heartwood"), territory]
	assert_false(broken.validate().is_empty())


# --- Levels and capture --------------------------------------------------------

func test_levels_open_one_after_another() -> void:
	var edge := _territory(&"forest_edge")
	assert_true(world.is_level_available(edge, 0))
	assert_false(world.is_level_available(edge, 1), "level 2 waits for level 1")
	_win(0)
	assert_eq(world.get_status(edge), TerritoryData.Status.IN_PROGRESS)
	assert_true(world.is_level_available(edge, 0), "won levels can be replayed")
	assert_true(world.is_level_available(edge, 1))
	assert_false(world.is_level_available(edge, 2))
	assert_eq(world.get_next_level_index(edge), 1)


func test_first_victory_rewards_and_unlocks_once() -> void:
	var first := _win(0)
	assert_true(first.first_victory)
	assert_eq(first.gold, 50)
	assert_eq(first.unlocked_units.size(), 1)
	assert_eq(first.unlocked_units[0].unit_id, &"frost_seer")
	assert_true(progression.is_unit_unlocked(elves, elves.get_unit(&"frost_seer")))
	var again := _win(0)
	assert_false(again.first_victory)
	assert_eq(again.gold, 10, "a replay pays 20% of the gold")
	assert_eq(again.marks, 0)
	assert_true(again.unlocked_units.is_empty(), "nothing unlocked twice")
	assert_eq(progression.get_gold(), 60)


func test_last_level_captures_the_territory_and_opens_the_way() -> void:
	for i in 4:
		assert_null(_win(i).captured_territory, "level %d does not capture yet" % (i + 1))
	var gold_before: int = progression.get_gold()
	var result := _win(4)
	assert_eq(result.captured_territory, _territory(&"forest_edge"))
	assert_eq(result.gold, 150 + 200, "level reward + capture reward")
	assert_eq(result.marks, 2 + 3)
	assert_eq(progression.get_gold(), gold_before + 350)
	assert_eq(world.get_status(_territory(&"forest_edge")), TerritoryData.Status.CAPTURED)
	assert_eq(result.opened_territories, [_territory(&"blood_hills"), _territory(&"barrow_downs")])
	assert_eq(world.get_status(_territory(&"blood_hills")), TerritoryData.Status.AVAILABLE)
	assert_true(world.can_enter(_territory(&"blood_hills")), "the next territory can be played")
	assert_eq(world.get_status(_territory(&"ashen_wastes")), TerritoryData.Status.LOCKED,
		"lands beyond the next territory stay closed")
	assert_null(_win(4).captured_territory, "captured only once")


func test_units_unlock_through_the_campaign() -> void:
	var ids: Array = progression.get_unlocked_units(elves).map(func(u: UnitData) -> StringName: return u.unit_id)
	assert_eq(ids, [&"forest_novice", &"rune_sorcerer"], "starting units")
	for i in 4:
		_win(i)
	assert_eq(progression.get_unlocked_units(elves).size(), 8, "all eight before the boss")


# --- Saves ----------------------------------------------------------------------

func test_progress_survives_a_restart() -> void:
	progression.set_faction(&"elves")
	_win(0)
	_win(1)
	progression.set_locale("en")
	var restarted := _new_progression()
	assert_eq(restarted.get_faction_id(), &"elves")
	assert_true(restarted.is_level_completed(&"forest_edge_1"))
	assert_true(restarted.is_level_completed(&"forest_edge_2"))
	assert_false(restarted.is_level_completed(&"forest_edge_3"))
	assert_eq(restarted.get_gold(), 110)
	assert_eq(restarted.get_unlocked_units(elves).size(), 4)
	assert_eq(restarted.get_locale(), "en", "settings are saved")
	restarted.free()


func test_captured_territories_are_not_lost() -> void:
	for i in 5:
		_win(i)
	var restarted := _new_progression()
	assert_true(restarted.is_territory_captured(&"forest_edge"))
	world.progression = restarted
	assert_eq(world.get_status(_territory(&"blood_hills")), TerritoryData.Status.AVAILABLE)
	restarted.free()


func test_damaged_save_does_not_crash_and_starts_fresh() -> void:
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_string("[[[ this is not a save \u0000\u0001 ]]]\ngold = ???")
	file.close()
	var restarted := _new_progression()
	assert_true(restarted.was_save_corrupt())
	assert_eq(restarted.get_gold(), 0)
	assert_false(restarted.is_level_completed(&"forest_edge_1"))
	assert_true(FileAccess.file_exists(SAVE + ".corrupt"), "the damaged file is kept aside")
	restarted.set_faction(&"elves")
	var again := _new_progression()
	assert_false(again.was_save_corrupt(), "the next save is healthy")
	assert_eq(again.get_faction_id(), &"elves")
	restarted.free()
	again.free()


func test_wrong_values_in_a_save_are_sanitized() -> void:
	var config := ConfigFile.new()
	config.set_value("meta", "version", 1)
	config.set_value("progress", "gold", "a lot")
	config.set_value("progress", "marks", -40)
	config.set_value("progress", "completed_levels", 17)
	config.set_value("progress", "unlocked_units", PackedStringArray(["frost_seer", "no_such_unit", "", "frost_seer"]))
	config.set_value("settings", "locale", 5)
	config.save(SAVE)
	var restarted := _new_progression()
	assert_false(restarted.was_save_corrupt(), "a readable file is kept")
	assert_eq(restarted.get_gold(), 0)
	assert_eq(restarted.get_marks(), 0, "no negative currency")
	assert_eq(restarted.get_completed_level_count(), 0)
	assert_eq(restarted.get_locale(), "")
	var ids: Array = restarted.get_unlocked_units(elves).map(func(u: UnitData) -> StringName: return u.unit_id)
	assert_eq(ids, [&"forest_novice", &"rune_sorcerer", &"frost_seer"], "unknown ids are ignored")
	restarted.free()


func test_reset_keeps_the_language() -> void:
	progression.set_locale("ru")
	_win(0)
	progression.reset_progress()
	assert_eq(progression.get_gold(), 0)
	assert_false(progression.is_level_completed(&"forest_edge_1"))
	assert_eq(progression.get_locale(), "ru")


func test_language_choice_is_remembered() -> void:
	GameManager.set_locale("en")
	assert_eq(ProgressionManager.get_locale(), "en")
	GameManager.set_locale("ru")
	assert_eq(ProgressionManager.get_locale(), "ru")


# --- Battle integration -------------------------------------------------------

func _battle(level: LevelData) -> Battle:
	var battle: Battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.level = level
	battle.auto_start_waves = false
	add_child(battle)
	return battle


func test_campaign_victory_is_recorded_with_rewards_on_screen() -> void:
	var battle := _battle(_territory(&"forest_edge").levels[0])
	await wait_frames(1)
	battle._finish(Battle.Outcome.VICTORY)
	assert_true(ProgressionManager.is_level_completed(&"forest_edge_1"))
	assert_not_null(battle.reward)
	assert_true(battle.hud.get_rewards_text().contains("50"), battle.hud.get_rewards_text())
	assert_true(battle.hud.get_rewards_text().contains(tr("UNIT_FROST_SEER_NAME")))
	get_tree().paused = false
	battle.free()


func test_defeat_and_foreign_levels_record_nothing() -> void:
	var battle := _battle(_territory(&"forest_edge").levels[0])
	await wait_frames(1)
	battle._finish(Battle.Outcome.DEFEAT)
	assert_false(ProgressionManager.is_level_completed(&"forest_edge_1"))
	get_tree().paused = false
	battle.free()
	var custom := (_territory(&"forest_edge").levels[0].duplicate() as LevelData)
	battle = _battle(custom)
	await wait_frames(1)
	battle._finish(Battle.Outcome.VICTORY)
	assert_eq(ProgressionManager.get_completed_level_count(), 0, "a level outside the campaign")
	get_tree().paused = false
	battle.free()


func test_battle_uses_the_chosen_deck() -> void:
	GameManager.current_deck = [elves.get_unit(&"forest_novice"), elves.get_unit(&"moon_seer")]
	var battle := _battle(_territory(&"forest_edge").levels[0])
	await wait_frames(1)
	var ids: Array = battle.hud.get_cards().map(func(c: UnitCard) -> StringName: return c.unit.unit_id)
	assert_eq(ids, [&"forest_novice", &"moon_seer"])
	battle.free()


# --- Screens ------------------------------------------------------------------

func test_unit_select_offers_unlocked_units_up_to_the_deck_size() -> void:
	GameManager.current_level = _territory(&"forest_edge").levels[0]
	var screen: Control = load("res://scenes/menus/unit_select.tscn").instantiate()
	add_child(screen)
	await wait_frames(1)
	assert_eq(screen.get_cards().size(), 8, "the whole roster is shown")
	assert_eq(screen.deck.size(), 2, "both starting units preselected")
	var archmage := elves.get_unit(&"high_archmage")
	assert_false(screen.toggle_unit(archmage), "a locked unit cannot be taken")
	for card: UnitCard in screen.get_cards():
		assert_eq(card.disabled, not ProgressionManager.is_unit_unlocked(elves, card.unit))
	screen.free()
	for i in 4:
		ProgressionManager.complete_level(_territory(&"forest_edge").levels[i], campaign)
	screen = load("res://scenes/menus/unit_select.tscn").instantiate()
	add_child(screen)
	await wait_frames(1)
	assert_eq(screen.deck.size(), 6, "deck size of the elves")
	var outside: UnitData = null
	for unit in elves.units:
		if not screen.deck.has(unit):
			outside = unit
	assert_false(screen.toggle_unit(outside), "no seventh card")
	assert_true(screen.toggle_unit(screen.deck[0]), "a card can be put back")
	assert_true(screen.toggle_unit(outside), "and swapped for another")
	screen.free()


func test_world_map_shows_territories_and_level_order() -> void:
	var screen: Control = load("res://scenes/world_map/world_map.tscn").instantiate()
	add_child(screen)
	await wait_frames(2)
	for id in [&"heartwood", &"forest_edge", &"blood_hills", &"ashen_wastes"]:
		assert_not_null(screen.get_territory_node(id), String(id))
	assert_eq(screen.get_territory_node(&"blood_hills").status, TerritoryData.Status.LOCKED)
	assert_true(screen.is_panel_open(), "opens on the territory to capture")
	assert_eq(screen.selected, WorldMapManager.get_territory(&"forest_edge"))
	var buttons: Array[Button] = screen.get_level_buttons()
	assert_eq(buttons.size(), 5)
	assert_false(buttons[0].disabled)
	for i in range(1, 5):
		assert_true(buttons[i].disabled, "level %d is locked" % (i + 1))
	screen.select_territory(WorldMapManager.get_territory(&"blood_hills"))
	await wait_frames(1)
	for button: Button in screen.get_level_buttons():
		assert_true(button.disabled, "a locked territory cannot be played yet")
	screen.select_territory(WorldMapManager.get_territory(&"ashen_wastes"))
	await wait_frames(1)
	assert_eq(screen.get_level_buttons().size(), 5)
	for button: Button in screen.get_level_buttons():
		assert_true(button.disabled, "the far territory opens only after the hills")
	screen.free()


func test_faction_screen_offers_only_finished_factions() -> void:
	var screen: Control = load("res://scenes/menus/faction_select.tscn").instantiate()
	add_child(screen)
	await wait_frames(1)
	var cards: Array[FactionCard] = screen.get_cards()
	assert_eq(cards.size(), FactionManager.get_factions().size())
	for card in cards:
		assert_eq(card.disabled, not card.faction.is_playable, String(card.faction.faction_id))
	screen.free()


# --- Full player journey with real scene changes --------------------------------

func _scene_after_change() -> Node:
	await wait_frames(3)
	return get_tree().current_scene


func test_first_run_journey_from_menu_to_reward_and_back() -> void:
	GameManager.current_territory = null
	GameManager.current_level = null
	GameManager.goto_main_menu()
	var scene := await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_MAIN_MENU)
	GameManager.start_game()
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_FACTION_SELECT, "first run: choose a faction")
	var elves_card: FactionCard = scene.get_cards().filter(
		func(c: FactionCard) -> bool: return c.faction.faction_id == &"elves")[0]
	elves_card.pressed.emit()
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_WORLD_MAP)
	assert_eq(ProgressionManager.get_faction_id(), &"elves", "the choice is saved")
	scene.get_level_buttons()[0].pressed.emit()
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_UNIT_SELECT)
	scene.start_battle()
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_BATTLE)
	var battle := scene as Battle
	assert_eq(battle.level.level_id, &"forest_edge_1")
	assert_eq(battle.hud.get_cards().size(), 2, "only the chosen starting units")
	battle._finish(Battle.Outcome.VICTORY)
	assert_true(ProgressionManager.is_level_completed(&"forest_edge_1"))
	battle.hud.main_menu_requested.emit()  # "Continue" on the result screen
	get_tree().paused = false
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_WORLD_MAP, "back to the map, not the menu")
	assert_false(scene.get_level_buttons()[1].disabled, "level 2 is open now")
	GameManager.start_game()
	scene = await _scene_after_change()
	assert_eq(scene.scene_file_path, GameManager.SCENE_WORLD_MAP, "next runs go straight to the map")
	scene.free()
