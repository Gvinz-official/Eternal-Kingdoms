extends TestCase
## Interface polish: the ornate button and panel frames, the result screen
## (stars, reward chips, unlocked unit cards, defeat tips) and the army
## screen's unit info and enemy preview.

const CAMPAIGN := "res://resources/territories/campaign.tres"

var battle: Battle


func after_each() -> void:
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()


func _battle() -> Battle:
	var campaign: CampaignData = load(CAMPAIGN)
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	battle.faction = FactionManager.get_faction(&"elves")
	battle.level = campaign.get_territory(&"forest_edge").levels[0]
	battle.auto_start_waves = false
	battle.record_progress = false
	add_child(battle)
	return battle


func test_buttons_and_panels_use_the_ornate_frame() -> void:
	var theme: Theme = load("res://assets/ui/theme/main_theme.tres")
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := theme.get_stylebox(state, "Button")
		assert_true(style is OrnateStyleBox, "Button %s" % state)
		assert_true(style.get_minimum_size().y >= 20.0, "keeps its content margins")
	assert_true((theme.get_stylebox("hover", "Button") as OrnateStyleBox).glow_color.a > 0.0, "hover glows")
	assert_true((theme.get_stylebox("pressed", "Button") as OrnateStyleBox).inset, "pressed reads as pushed in")
	assert_true(theme.get_stylebox("panel", "PanelContainer") is OrnateStyleBox)
	var points := OrnateStyleBox.rounded_rect(Rect2(0, 0, 100, 40), 10.0)
	assert_eq(points.size(), 4 * (OrnateStyleBox.SEGMENTS + 1))
	for p in points:
		assert_true(Rect2(0, 0, 100, 40).grow(0.01).has_point(p), "rounded corners stay inside the rect")


func test_victory_stars_follow_the_last_defences_used() -> void:
	_battle()
	await wait_frames(1)
	assert_eq(battle.get_victory_stars(), 3)
	battle.base.get_defense(0).activate()
	assert_eq(battle.get_victory_stars(), 2)
	battle.base.get_defense(1).activate()
	battle.base.get_defense(2).activate()
	assert_eq(battle.get_victory_stars(), 1)


func test_victory_screen_shows_stars_reward_chips_and_new_units() -> void:
	_battle()
	await wait_frames(1)
	var reward := RewardResult.new()
	reward.gold = 80
	reward.marks = 1
	reward.unlocked_units.append(battle.faction.get_unit(&"sun_priestess"))
	battle.hud.show_result(true, reward, 2)
	await wait_frames(2)
	assert_eq(battle.hud.get_result_stars(), 2)
	var chips: HBoxContainer = battle.hud.find_child("RewardChips", true, false)
	var cards: HBoxContainer = battle.hud.find_child("UnlockCards", true, false)
	assert_true(chips.visible and cards.visible)
	assert_eq(chips.get_child_count(), 2, "gold and marks")
	assert_eq(cards.get_child_count(), 1, "one new unit card")
	assert_true(battle.hud.get_rewards_text().contains("80"))
	var banner: ResultBanner = battle.hud.find_child("ResultBanner", true, false)
	assert_true(banner.victory)
	await get_tree().create_timer(1.6).timeout
	assert_eq(banner.get_reveal(), 1.0, "the reveal plays even while the battle is paused")


func test_defeat_screen_gives_a_tip_and_no_rewards() -> void:
	_battle()
	await wait_frames(1)
	battle.hud.show_result(false)
	await wait_frames(1)
	var chips: HBoxContainer = battle.hud.find_child("RewardChips", true, false)
	assert_false(chips.visible)
	assert_eq(battle.hud.get_result_stars(), 0)
	var tip: Label = battle.hud.find_child("RewardsLabel", true, false)
	assert_true(tip.visible)
	assert_false(tip.text.contains("DEFEAT_TIP"), "the tip is translated: " + tip.text)


func test_army_screen_describes_units_and_previews_the_orcs() -> void:
	var campaign: CampaignData = load(CAMPAIGN)
	FactionManager.select_faction(&"elves")
	GameManager.current_level = campaign.get_territory(&"forest_edge").levels[4]
	var screen: Control = load("res://scenes/menus/unit_select.tscn").instantiate()
	add_child(screen)
	await wait_frames(1)
	var enemies: Array = screen.get_level_enemies()
	assert_true(enemies.size() >= 3)
	assert_eq(screen.get_enemy_preview_count(), enemies.size())
	assert_true(enemies.any(func(e: EnemyData) -> bool: return e is BossData), "the boss is in the preview")
	var stats: String = screen.describe_stats(FactionManager.get_faction(&"elves").get_unit(&"rune_sorcerer"))
	assert_true(stats.contains(str(roundi(FactionManager.get_faction(&"elves").get_unit(&"rune_sorcerer").health))))
	screen.free()
