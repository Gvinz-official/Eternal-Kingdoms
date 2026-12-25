extends TestCase
## Permanent upgrades (GDD section 10 "Между сражениями").

const PROGRESSION := "res://scripts/progression/progression_manager.gd"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const BATTLE := "res://scenes/battle/battle.tscn"
const UPGRADES_SCENE := "res://scenes/menus/upgrades.tscn"
const SAVE := "user://test_upgrades_unit.cfg"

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
	ProgressionManager.reset_progress()


func _new_progression() -> Node:
	var node: Node = load(PROGRESSION).new()
	node.configure(SAVE)
	add_child(node)
	return node


func _upgrade(id: StringName) -> UpgradeData:
	for upgrade in elves.upgrades:
		if upgrade.upgrade_id == id:
			return upgrade
	return null


## Wins the whole first territory: 640 gold and 7 marks, every unit unlocked.
func _win_campaign(target: Node) -> void:
	for level in campaign.get_territory(&"forest_edge").levels:
		target.complete_level(level, campaign)


func test_every_elf_unit_has_an_upgrade_and_data_is_valid() -> void:
	assert_empty(elves.validate())
	var covered := {}
	for upgrade in elves.upgrades:
		assert_empty(upgrade.validate())
		if upgrade.unit != null:
			covered[upgrade.unit] = true
	for unit in elves.units:
		assert_true(covered.has(unit), "%s has an upgrade" % unit.unit_id)
	assert_not_null(_upgrade(&"grove_blessing"), "faction-wide upgrade")


func test_invalid_upgrade_is_reported() -> void:
	var bad := UpgradeData.new()
	bad.upgrade_id = &"bad"
	bad.display_name = "X"
	bad.stat = UpgradeData.Stat.DAMAGE
	bad.mark_costs = PackedInt32Array([0])
	assert_true(bad.validate().size() >= 2, "no unit and mismatched costs: %s" % [bad.validate()])
	var healer := UpgradeData.new()
	healer.upgrade_id = &"healer_damage"
	healer.display_name = "X"
	healer.unit = load("res://resources/units/elves/sun_priestess.tres")
	healer.stat = UpgradeData.Stat.DAMAGE
	assert_false(healer.validate().is_empty(), "damage upgrade on a unit without damage")


func test_purchase_rules_pay_once_and_save() -> void:
	var runes := _upgrade(&"sorcerer_runes")
	assert_eq(progression.get_upgrade_state(elves, runes), ProgressionManager.UpgradeState.NOT_ENOUGH_GOLD)
	assert_false(progression.buy_upgrade(elves, runes), "no gold yet")
	assert_eq(progression.get_upgrade_level(runes), 0)
	var frost := _upgrade(&"frost_focus")
	assert_eq(progression.get_upgrade_state(elves, frost), ProgressionManager.UpgradeState.UNIT_LOCKED)

	_win_campaign(progression)
	var gold: int = progression.get_gold()
	var marks: int = progression.get_marks()
	assert_eq([gold, marks], [640, 7], "campaign rewards")
	assert_true(progression.buy_upgrade(elves, runes))
	assert_eq(progression.get_upgrade_level(runes), 1)
	assert_eq(progression.get_gold(), gold - 40, "first level costs 40 gold")
	assert_eq(progression.get_marks(), marks, "and no marks")
	assert_true(progression.buy_upgrade(elves, runes))
	assert_true(progression.buy_upgrade(elves, runes))
	assert_eq(progression.get_gold(), gold - 40 - 90 - 160)
	assert_eq(progression.get_marks(), marks - 1, "last level costs a mark")
	assert_eq(progression.get_upgrade_state(elves, runes), ProgressionManager.UpgradeState.MAXED)
	assert_false(progression.buy_upgrade(elves, runes), "cannot go past the maximum")
	assert_eq(progression.get_gold(), gold - 290, "a refused purchase costs nothing")

	# Marks are checked as well as gold.
	var blessing := _upgrade(&"grove_blessing")
	assert_true(progression.buy_upgrade(elves, blessing))
	assert_true(progression.buy_upgrade(elves, blessing))
	assert_eq(progression.get_marks(), marks - 1 - 3)

	# Everything survives a restart.
	progression.free()
	progression = _new_progression()
	assert_eq(progression.get_upgrade_level(runes), 3, "upgrade level saved")
	assert_eq(progression.get_upgrade_level(blessing), 2)
	assert_eq(progression.get_gold(), gold - 290 - 80 - 160, "spent gold saved")


func test_upgrade_outside_the_faction_cannot_be_bought() -> void:
	_win_campaign(progression)
	var stray := _upgrade(&"sorcerer_runes").duplicate() as UpgradeData
	assert_false(progression.buy_upgrade(elves, stray), "not in the faction's list")


func test_upgraded_unit_is_a_copy_with_better_stats() -> void:
	var sorcerer: UnitData = load("res://resources/units/elves/rune_sorcerer.tres")
	var base_damage := sorcerer.damage
	assert_true(UpgradeData.upgraded_unit(sorcerer, elves.upgrades, {}) == sorcerer, "no upgrade: same unit")
	var upgraded := UpgradeData.upgraded_unit(sorcerer, elves.upgrades, {"sorcerer_runes": 2})
	assert_true(upgraded != sorcerer, "a copy")
	assert_almost_eq(upgraded.damage, base_damage * 1.3, 0.001, "+15 % per level")
	assert_eq(sorcerer.damage, base_damage, "the stored unit is untouched")
	assert_eq(upgraded.unit_id, sorcerer.unit_id)
	# Levels in a save beyond the maximum are clamped.
	var clamped := UpgradeData.upgraded_unit(sorcerer, elves.upgrades, {"sorcerer_runes": 99})
	assert_almost_eq(clamped.damage, base_damage * 1.45, 0.001, "clamped to 3 levels")

	var novice: UnitData = load("res://resources/units/elves/forest_novice.tres")
	var faster := UpgradeData.upgraded_unit(novice, elves.upgrades, {"novice_growth": 3})
	assert_almost_eq(faster.production_interval, novice.production_interval / 1.45, 0.001, "faster production")

	var cut := UpgradeData.new()
	cut.unit = sorcerer
	cut.stat = UpgradeData.Stat.CARD_COOLDOWN
	cut.bonus_per_level = 0.5
	var copy := sorcerer.duplicate() as UnitData
	cut.apply_to_unit(copy, 3)
	assert_almost_eq(copy.cooldown, sorcerer.cooldown * (1.0 - UpgradeData.MAX_COOLDOWN_CUT), 0.001, "cut capped")


func test_battle_uses_bought_upgrades() -> void:
	_win_campaign(ProgressionManager)
	assert_true(ProgressionManager.buy_upgrade(elves, _upgrade(&"sorcerer_runes")))
	assert_true(ProgressionManager.buy_upgrade(elves, _upgrade(&"grove_blessing")))
	var sorcerer := elves.get_unit(&"rune_sorcerer")
	var battle: Battle = load(BATTLE).instantiate()
	battle.faction = elves
	battle.auto_start_waves = false
	battle.deck_units = [elves.get_unit(&"forest_novice"), sorcerer]
	add_child(battle)
	await wait_frames(1)
	var in_battle: UnitData = battle.deck_units[1]
	assert_almost_eq(in_battle.damage, sorcerer.damage * 1.15, 0.001, "upgraded damage in battle")
	assert_true(battle.deck_units[0] == elves.get_unit(&"forest_novice"), "units without upgrades stay as they are")
	assert_eq(battle.resources.get_amount(), elves.economy.starting_amount + 25, "starting energy bonus")
	var defender := battle.deployment.deploy(in_battle, Vector2i(1, 2))
	assert_not_null(defender)
	assert_almost_eq(defender.data.damage, sorcerer.damage * 1.15, 0.001, "placed unit uses the upgrade")
	battle.free()

	# A battle that opts out (balance tools) keeps the base stats.
	battle = load(BATTLE).instantiate()
	battle.faction = elves
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	battle.deck_units = [sorcerer]
	add_child(battle)
	await wait_frames(1)
	assert_true(battle.deck_units[0] == sorcerer, "no upgrades applied")
	assert_eq(battle.resources.get_amount(), elves.economy.starting_amount)
	battle.free()


func test_upgrade_screen_buys_and_refreshes() -> void:
	FactionManager.select_faction(&"elves")
	_win_campaign(ProgressionManager)
	var screen := (load(UPGRADES_SCENE) as PackedScene).instantiate()
	add_child(screen)
	await wait_frames(1)
	var runes := _upgrade(&"sorcerer_runes")
	var button: Button = screen.get_buy_button(runes)
	assert_not_null(button)
	assert_false(button.disabled, "affordable")
	var gold := ProgressionManager.get_gold()
	button.pressed.emit()
	assert_eq(ProgressionManager.get_upgrade_level(runes), 1, "bought through the button")
	assert_eq(ProgressionManager.get_gold(), gold - 40)
	assert_true(String(screen.get_node("%GoldLabel").text).contains(str(gold - 40)), "gold label refreshed")
	for i in 2:
		screen.get_buy_button(runes).pressed.emit()
	assert_true(screen.get_buy_button(runes).disabled, "maxed upgrade cannot be bought")
	assert_eq(screen.get_buy_button(runes).text, tr("UPGRADE_MAXED"))
	screen.free()


func test_base_upgrades_improve_economy_deck_and_last_defense() -> void:
	for id in [&"grove_blessing", &"sky_bounty", &"falling_stars", &"war_council", &"guardian_wrath"]:
		assert_true(_upgrade(id) != null and _upgrade(id).is_base_upgrade(), "%s is a base upgrade" % id)
	assert_false(_upgrade(&"sorcerer_runes").is_base_upgrade(), "unit upgrades are not")
	var levels := {"sky_bounty": 2, "falling_stars": 3, "war_council": 2, "guardian_wrath": 1}
	var economy := UpgradeData.upgraded_economy(elves.economy, elves.upgrades, levels)
	assert_eq(economy.sky_drop_amount, elves.economy.sky_drop_amount + 10, "sky energy +5 per level")
	assert_almost_eq(economy.sky_drop_interval_max, elves.economy.sky_drop_interval_max / 1.36, 0.001,
		"sky drops 12 % faster per level")
	assert_eq(elves.economy.sky_drop_amount, 25, "the stored economy is untouched")
	var bonuses := UpgradeData.base_bonuses(elves.upgrades, levels)
	assert_eq(bonuses.extra_deck_slots, 2)
	assert_almost_eq(bonuses.last_defense_boss_damage, 0.1, 0.001)


func test_war_council_adds_deck_slots_up_to_the_unit_count() -> void:
	_win_campaign(progression)
	assert_eq(progression.get_deck_size(elves), elves.deck_size)
	var council := _upgrade(&"war_council")
	progression._data.gold = 9999
	progression._data.marks = 99
	assert_true(progression.buy_upgrade(elves, council))
	assert_eq(progression.get_deck_size(elves), elves.deck_size + 1)
	assert_true(progression.buy_upgrade(elves, council))
	assert_eq(progression.get_deck_size(elves), mini(elves.deck_size + 2, elves.units.size()),
		"never more cards than the faction has units")


func test_unit_select_uses_the_bought_deck_size() -> void:
	FactionManager.select_faction(&"elves")
	_win_campaign(ProgressionManager)
	ProgressionManager._data.gold = 9999
	ProgressionManager._data.marks = 99
	assert_true(ProgressionManager.buy_upgrade(elves, _upgrade(&"war_council")))
	GameManager.current_level = campaign.get_territory(&"forest_edge").levels[0]
	var screen: Control = (load("res://scenes/menus/unit_select.tscn") as PackedScene).instantiate()
	add_child(screen)
	await wait_frames(1)
	for unit in elves.units:
		if not screen.deck.has(unit):
			screen.toggle_unit(unit)
	assert_eq(screen.deck.size(), elves.deck_size + 1, "one more card than the base deck")
	screen.free()


func test_guardian_wrath_hits_bosses_harder() -> void:
	_win_campaign(ProgressionManager)
	ProgressionManager._data.gold = 9999
	ProgressionManager._data.marks = 99
	assert_true(ProgressionManager.buy_upgrade(elves, _upgrade(&"guardian_wrath")))
	var battle: Battle = load(BATTLE).instantiate()
	battle.faction = elves
	battle.auto_start_waves = false
	add_child(battle)
	await wait_frames(1)
	assert_almost_eq(battle.base.get_defense(2).boss_damage_bonus, 0.1, 0.001, "defences get the bonus")
	var orcs: FactionData = FactionManager.get_faction(&"orcs")
	var boss := battle.enemies.spawn_enemy(orcs.get_enemy(&"orc_chieftain"), 2) as BossController
	await wait_frames(1)
	var max_hp := boss.health.max_health
	boss.take_last_defense_hit(battle.base.get_defense(2).boss_damage_bonus)
	assert_almost_eq(max_hp - boss.health.current_health,
		max_hp * (boss.get_boss_data().last_defense_damage_ratio + 0.1), 1.0, "extra 10 % of max health")
	battle.free()


func test_upgrade_screen_shows_base_and_unit_sections() -> void:
	FactionManager.select_faction(&"elves")
	var screen := (load(UPGRADES_SCENE) as PackedScene).instantiate()
	add_child(screen)
	await wait_frames(1)
	var base_list: GridContainer = screen.get_node("%BaseList")
	var unit_list: GridContainer = screen.get_node("%List")
	assert_eq(base_list.get_child_count(), 5, "five base upgrades")
	assert_eq(unit_list.get_child_count(), elves.upgrades.size() - 5, "unit upgrades below")
	screen.free()
