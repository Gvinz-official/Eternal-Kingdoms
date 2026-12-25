extends TestCase
## The humans' own campaign: faction homes on the map (Crown Vale and the
## elves' Heartwood), the Border Marches with wheat fields that boost the
## economy, the farmland battlefield and the Wolf Pack Warlord's rush.

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const CAMPAIGN := "res://resources/territories/campaign.tres"
const WARLORD := "res://resources/enemies/orcs/bosses/orc_pack_warlord.tres"
const LEVEL_DIR := "res://resources/levels/border_marches/"
const SAVE := "user://test_border_marches.cfg"

var battle: Battle
var humans: FactionData
var elves: FactionData
var orcs: FactionData
var campaign: CampaignData


func before_each() -> void:
	humans = FactionManager.get_faction(&"humans")
	elves = FactionManager.get_faction(&"elves")
	orcs = load(ORCS)
	campaign = load(CAMPAIGN)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()
	SaveManager.new(SAVE).delete()


func _start(faction: FactionData, level: LevelData) -> void:
	battle = load(BATTLE).instantiate()
	battle.faction = faction
	battle.level = level
	battle.auto_start_waves = false
	battle.apply_upgrades = false
	add_child(battle)
	battle.combat.rng.seed = 41
	battle.sky_drops.config = null
	await wait_frames(1)


func _spawn_at(data: EnemyData, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(data, lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


## A world map with its own progression playing [param faction].
func _world(faction_id: StringName) -> Array:
	SaveManager.new(SAVE).delete()
	var progression: Node = load("res://scripts/progression/progression_manager.gd").new()
	progression.configure(SAVE)
	add_child(progression)
	progression.set_faction(faction_id)
	var world: Node = load("res://scripts/progression/world_map_manager.gd").new()
	world.progression = progression
	world.campaign = campaign
	add_child(world)
	return [progression, world]


# --- Faction homes -----------------------------------------------------------------

func test_each_playable_faction_starts_from_its_own_home() -> void:
	assert_empty(campaign.validate())
	assert_eq(campaign.get_home(&"elves").territory_id, &"heartwood")
	assert_eq(campaign.get_home(&"humans").territory_id, &"crown_vale")
	assert_eq(campaign.get_home(&"").territory_id, &"heartwood", "before a faction is chosen")
	var pair := _world(&"humans")
	var world: Node = pair[1]
	var t := func(id: StringName) -> TerritoryData: return campaign.get_territory(id)
	assert_eq(world.get_status(t.call(&"crown_vale")), TerritoryData.Status.CAPTURED, "humans' home")
	assert_eq(world.get_status(t.call(&"border_marches")), TerritoryData.Status.AVAILABLE, "next to home")
	assert_eq(world.get_status(t.call(&"heartwood")), TerritoryData.Status.LOCKED, "the elves' home")
	assert_true(world.is_foreign_home(t.call(&"heartwood")))
	assert_eq(world.get_status(t.call(&"forest_edge")), TerritoryData.Status.LOCKED, "far from the kingdom")
	assert_false(world.can_enter(t.call(&"heartwood")))
	pair[1].free()
	pair[0].free()
	pair = _world(&"elves")
	world = pair[1]
	assert_eq(world.get_status(t.call(&"heartwood")), TerritoryData.Status.CAPTURED)
	assert_eq(world.get_status(t.call(&"crown_vale")), TerritoryData.Status.LOCKED, "the humans' home")
	assert_eq(world.get_status(t.call(&"border_marches")), TerritoryData.Status.LOCKED, "behind the hills")
	pair[1].free()
	pair[0].free()


func test_marches_lead_the_humans_on_to_the_blood_hills() -> void:
	var pair := _world(&"humans")
	var progression: Node = pair[0]
	var world: Node = pair[1]
	var result: RewardResult
	for level in campaign.get_territory(&"border_marches").levels:
		result = progression.complete_level(level, campaign, humans)
	assert_eq(result.captured_territory.territory_id, &"border_marches")
	var opened: Array = result.opened_territories.map(func(o: TerritoryData) -> StringName: return o.territory_id)
	assert_eq(opened, [&"blood_hills"], "the home is not 'opened' again")
	assert_eq(world.get_status(campaign.get_territory(&"blood_hills")), TerritoryData.Status.AVAILABLE)
	assert_eq(progression.get_unlocked_units(humans).size(), 8, "the marches open every human unit")
	pair[1].free()
	pair[0].free()


func test_a_home_must_be_a_starting_territory_and_unique() -> void:
	var odd := (campaign.get_territory(&"border_marches") as TerritoryData).duplicate()
	odd.home_faction = &"humans"
	assert_false(odd.validate().is_empty(), "a territory to capture cannot be a home")
	var broken := campaign.duplicate()
	var second := (campaign.get_territory(&"crown_vale") as TerritoryData).duplicate()
	second.territory_id = &"crown_vale_2"
	broken.territories = campaign.territories.duplicate()
	broken.territories.append(second)
	assert_false(broken.validate().is_empty(), "two homes for the humans")


func test_map_shows_the_other_faction_home_as_foreign() -> void:
	ProgressionManager.reset_progress()
	ProgressionManager.set_faction(&"humans")
	var screen: Control = (load("res://scenes/world_map/world_map.tscn") as PackedScene).instantiate()
	add_child(screen)
	await wait_frames(2)
	screen.select_territory(campaign.get_territory(&"heartwood"))
	assert_true(screen.get_level_buttons().is_empty())
	var hint := ""
	for child in screen.get_node("%Levels").get_children():
		if child is Label:
			hint = child.text
	assert_true(hint.contains(tr(elves.display_name)), "names the faction whose home it is: %s" % hint)
	assert_eq(screen.get_territory_node(&"heartwood").progress_text, tr("TERRITORY_FOREIGN_SHORT"))
	screen.free()
	ProgressionManager.reset_progress()


# --- Wheat fields -------------------------------------------------------------------

func test_economy_units_produce_more_on_wheat_fields() -> void:
	var level: LevelData = load(LEVEL_DIR + "border_marches_1.tres")
	await _start(humans, level)
	var field: Vector2i = level.fertile_cells[0]
	assert_true(battle.grid.is_fertile(field))
	var plain := Vector2i(3, field.y)
	assert_false(battle.grid.is_fertile(plain))
	var on_field := battle.units.place_unit(humans.get_unit(&"tax_collector"), field)
	var off_field := battle.units.place_unit(humans.get_unit(&"tax_collector"), plain)
	var producer := func(d: Defender) -> ResourceProducer:
		for c in d.get_children():
			if c is ResourceProducer:
				return c
		return null
	var base: int = humans.get_unit(&"tax_collector").production_amount
	assert_eq((producer.call(off_field) as ResourceProducer).get_current_yield(), base)
	assert_eq((producer.call(on_field) as ResourceProducer).get_current_yield(), roundi(base * level.fertile_bonus))
	var amounts: Array[int] = []
	battle.units.resource_produced.connect(func(amount: int, _o: Vector2) -> void: amounts.append(amount))
	(producer.call(on_field) as ResourceProducer)._timer = 0.0
	(producer.call(on_field) as ResourceProducer)._physics_process(0.016)
	assert_eq(amounts, [roundi(base * level.fertile_bonus)] as Array[int], "a field harvest")


func test_fields_also_help_the_elves_and_are_validated() -> void:
	var level: LevelData = load(LEVEL_DIR + "border_marches_2.tres")
	await _start(elves, level)
	var novice := battle.units.place_unit(elves.get_unit(&"forest_novice"), level.fertile_cells[0])
	for c in novice.get_children():
		if c is ResourceProducer:
			assert_true((c as ResourceProducer).multiplier > 1.0, "a novice on wheat")
	var broken := level.duplicate()
	broken.fertile_cells = [level.blocked_cells[0]] as Array[Vector2i]
	assert_false(broken.validate().is_empty(), "no field on a rock")
	broken = level.duplicate()
	broken.fertile_bonus = 1.0
	assert_false(broken.validate().is_empty(), "a field must add something")


# --- Wolf Pack Warlord ---------------------------------------------------------------

func test_warlord_is_a_boss_of_its_own() -> void:
	var data: BossData = load(WARLORD)
	assert_empty(data.validate())
	assert_true(orcs.enemies.has(data), "in the orc roster")
	var rush := false
	for phase in data.phases:
		rush = rush or phase.enables_rush
		assert_false(phase.enables_rain or phase.enables_slam or phase.enables_breath, "not a copy of the others")
	assert_true(rush)
	var broken := data.duplicate()
	broken.rush_damage = 0.0
	assert_false(broken.validate().is_empty(), "a rush needs damage")


func test_rush_leaps_at_the_nearest_defender_and_stuns_it() -> void:
	await _start(humans, load(LEVEL_DIR + "border_marches_5.tres"))
	var near := battle.units.place_unit(humans.get_unit(&"archer"), Vector2i(5, 2))
	var far := battle.units.place_unit(humans.get_unit(&"archer"), Vector2i(1, 2))
	var boss := _spawn_at(load(WARLORD), 2, 8.0) as BossController
	var rushes := []
	boss.rushed.connect(func(target: Combatant, from_x: float) -> void: rushes.append([target, from_x]))
	await simulate(2.0)
	assert_true(rushes.is_empty(), "no rush before the hunt begins")
	boss.health.take_damage(boss.health.max_health * 0.3)
	assert_true(boss.is_rush_enabled())
	var elapsed := 0.0
	while rushes.is_empty() and elapsed < 4.0:
		await simulate(0.1)
		elapsed += 0.1
	assert_eq(rushes.size(), 1)
	assert_true(rushes[0][0] == near, "the nearest defender, not the far one")
	var gap := battle.combat.lane_x(boss) - battle.combat.lane_x(near)
	assert_true(gap < battle.grid.cell_size.x, "landed right in front of it (%.0f px)" % gap)
	assert_true(rushes[0][1] - battle.combat.lane_x(boss) > battle.grid.cell_size.x, "covered the gap")
	assert_true(near.status.has(&"slam_stun"), "stunned")
	assert_true(near.health.current_health < near.health.max_health)
	assert_eq(far.health.current_health, far.health.max_health)


func test_no_rush_when_already_fighting_or_out_of_reach() -> void:
	await _start(humans, load(LEVEL_DIR + "border_marches_5.tres"))
	battle.units.place_unit(humans.get_unit(&"shieldbearer"), Vector2i(0, 1))
	var boss := _spawn_at(load(WARLORD), 1, 8.0) as BossController
	var rushes := []
	boss.rushed.connect(func(target: Combatant, _x: float) -> void: rushes.append(target))
	boss.health.take_damage(boss.health.max_health * 0.3)
	await simulate(2.0)
	assert_true(rushes.is_empty(), "eight cells away is beyond reach")
	assert_null(boss._rush_target())


func test_pack_howl_stage_calls_wolves_and_speeds_the_horde() -> void:
	await _start(humans, load(LEVEL_DIR + "border_marches_5.tres"))
	var boss := _spawn_at(load(WARLORD), 2, 8.0) as BossController
	var orc := _spawn_at(orcs.get_enemy(&"orc_warrior"), 0, 8.0)
	var before := battle.enemies.get_enemies().size()
	boss.health.take_damage(boss.health.max_health * 0.65)
	await wait_frames(1)
	assert_eq(boss.phase, 2)
	assert_eq(battle.enemies.get_enemies().size(), before + 2 + 3, "two, then three wolf riders")
	assert_true(orc.status.has(&"pack_howl"), "the howl reaches the horde")
	assert_true(orc.get_move_speed() > orc.data.move_speed)


# --- Levels -----------------------------------------------------------------------------

func test_five_farmland_levels_with_fields_and_the_warlord_at_the_end() -> void:
	var territory := campaign.get_territory(&"border_marches")
	assert_eq(territory.levels.size(), 5)
	assert_eq(territory.terrain, &"plains")
	for i in 5:
		var level: LevelData = territory.levels[i]
		assert_empty(level.validate(), String(level.level_id))
		assert_true(level.fertile_cells.size() >= 3, "%s has wheat fields" % level.level_id)
		assert_eq(level.battlefield_theme.terrain_style, "plains")
		for w in level.waves.size():
			for entry in level.waves[w].entries:
				if entry.enemy is BossData:
					assert_eq(i, 4, "the boss only in the last level")
					assert_eq(w, level.waves.size() - 1)
					assert_eq(entry.enemy.enemy_id, &"orc_pack_warlord")


func test_humans_can_win_the_warlord_level_with_a_full_defence() -> void:
	await _start(humans, load(LEVEL_DIR + "border_marches_5.tres"))
	battle.waves.rng.seed = 21
	battle.combat.rng.seed = 21
	var columns := [&"tax_collector", &"archer", &"crossbowman", &"standard_bearer", &"archer",
		&"paladin", &"royal_knight", &"shieldbearer"]
	for lane in GridManager.ROWS:
		for column in columns.size():
			var cell := Vector2i(column, lane)
			if not battle.grid.is_blocked(cell):
				battle.units.place_unit(humans.get_unit(columns[column]), cell)
	var elapsed := 0.0
	battle.waves.start(battle.level)
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 700.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left" % [
		elapsed, battle.base.get_ready_count()])


func test_territory_panel_opens_away_from_the_territory() -> void:
	ProgressionManager.reset_progress()
	ProgressionManager.set_faction(&"humans")
	var screen: Control = (load("res://scenes/world_map/world_map.tscn") as PackedScene).instantiate()
	add_child(screen)
	await wait_frames(2)
	screen.select_territory(campaign.get_territory(&"border_marches"))
	await wait_frames(2)
	assert_true(screen.is_panel_on_left(), "the marches are on the right")
	var panel: Control = screen.get_node("%TerritoryPanel")
	var node: Control = screen.get_territory_node(&"border_marches")
	assert_false(panel.get_global_rect().intersects(node.get_global_rect()), "the territory stays visible")
	screen.select_territory(campaign.get_territory(&"heartwood"))
	await wait_frames(2)
	assert_false(screen.is_panel_on_left(), "the elves' forest is on the left")
	screen.free()
	ProgressionManager.reset_progress()
