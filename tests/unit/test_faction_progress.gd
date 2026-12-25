extends TestCase
## Each playable faction keeps its own campaign progress (save v3).

const SAVE := "user://test_faction_progress.cfg"
const CAMPAIGN := "res://resources/territories/campaign.tres"

var progression: Node
var campaign: CampaignData
var elves: FactionData


func before_each() -> void:
	SaveManager.new(SAVE).delete()
	campaign = load(CAMPAIGN)
	elves = FactionManager.get_faction(&"elves")
	progression = _new_progression()


func after_each() -> void:
	if is_instance_valid(progression):
		progression.free()
	SaveManager.new(SAVE).delete()


func _new_progression() -> Node:
	var node: Node = load("res://scripts/progression/progression_manager.gd").new()
	node.configure(SAVE)
	add_child(node)
	return node


func test_switching_faction_puts_progress_aside_and_restores_it() -> void:
	progression.set_faction(&"elves")
	var first: LevelData = campaign.get_territory(&"forest_edge").levels[0]
	progression.complete_level(first, campaign, elves)
	var gold: int = progression.get_gold()
	assert_true(gold > 0)
	progression.set_faction(&"humans")
	assert_eq(progression.get_gold(), 0, "a new faction starts fresh")
	assert_false(progression.is_level_completed(first.level_id))
	assert_eq(progression.get_faction_completed_count(&"elves"), 1, "the elves' progress is kept aside")
	progression.set_faction(&"elves")
	assert_eq(progression.get_gold(), gold, "the elves' progress comes back")
	assert_true(progression.is_level_completed(first.level_id))


func test_every_faction_progress_survives_a_restart() -> void:
	progression.set_faction(&"elves")
	progression.complete_level(campaign.get_territory(&"forest_edge").levels[0], campaign, elves)
	progression.set_faction(&"humans")
	progression._data.gold = 77
	progression._commit()
	progression.free()
	progression = _new_progression()
	assert_eq(progression.get_faction_id(), &"humans")
	assert_eq(progression.get_gold(), 77)
	assert_eq(progression.get_faction_completed_count(&"elves"), 1, "elves' progress read back")
	progression.set_faction(&"elves")
	assert_eq(progression.get_completed_level_count(), 1)


func test_version_2_save_becomes_the_saved_faction_progress() -> void:
	var file := ConfigFile.new()
	file.set_value("meta", "version", 2)
	file.set_value("progress", "faction", "elves")
	file.set_value("progress", "gold", 300)
	file.set_value("progress", "completed_levels", PackedStringArray(["forest_edge_1"]))
	file.save(SAVE)
	progression.configure(SAVE)
	assert_eq(progression.get_faction_id(), &"elves")
	assert_eq(progression.get_gold(), 300)
	assert_eq(progression.get_completed_level_count(), 1)


func test_damaged_other_faction_section_is_sanitised() -> void:
	var file := ConfigFile.new()
	file.set_value("meta", "version", 3)
	file.set_value("progress", "faction", "elves")
	file.set_value("progress_humans", "gold", "lots")
	file.set_value("progress_humans", "completed_levels", 12)
	file.save(SAVE)
	progression.configure(SAVE)
	progression.set_faction(&"humans")
	assert_eq(progression.get_gold(), 0, "bad gold dropped")
	assert_eq(progression.get_completed_level_count(), 0, "bad level list dropped")


func test_level_unlocks_only_units_of_the_playing_faction() -> void:
	var foreign := UnitData.new()
	foreign.unit_id = &"test_foreign_unit"
	var level: LevelData = (campaign.get_territory(&"forest_edge").levels[0] as LevelData).duplicate()
	level.unlock_units = [elves.get_unit(&"frost_seer"), foreign]
	progression.set_faction(&"elves")
	var result: RewardResult = progression.complete_level(level, campaign, elves)
	assert_eq(result.unlocked_units.size(), 1, "only the elf unit")
	assert_true(result.unlocked_units[0] == elves.get_unit(&"frost_seer"))


func test_main_menu_offers_a_faction_change_once_one_is_chosen() -> void:
	ProgressionManager.reset_progress()
	var menu: Control = (load("res://scenes/menus/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await wait_frames(1)
	assert_false(menu.get_node("%FactionButton").visible, "first run: Play opens the faction screen")
	menu.free()
	ProgressionManager.set_faction(&"humans")
	menu = (load("res://scenes/menus/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await wait_frames(1)
	assert_true(menu.get_node("%FactionButton").visible, "faction change offered")
	menu.free()
	ProgressionManager.reset_progress()
