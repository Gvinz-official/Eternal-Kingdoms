extends TestCase
## The Blood Hills territory: rocky cells that take room from the defence,
## the hills battlefield, the Blood Moon Warlock (a ranged boss with a
## telegraphed blood rain) and the five levels that capture the territory.

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const WARLOCK := "res://resources/enemies/orcs/bosses/orc_blood_warlock.tres"
const LEVEL_DIR := "res://resources/levels/blood_hills/"

var battle: Battle
var elves: FactionData
var orcs: FactionData


func before_each() -> void:
	elves = FactionManager.get_faction(&"elves")
	orcs = load(ORCS)
	await _start(load(LEVEL_DIR + "blood_hills_1.tres"))


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()


func _start(level: LevelData) -> void:
	if is_instance_valid(battle):
		battle.free()
	battle = load(BATTLE).instantiate()
	battle.level = level
	battle.auto_start_waves = false
	add_child(battle)
	battle.combat.rng.seed = 77
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(elves.get_unit(id), cell)


func _spawn_at(data: EnemyData, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(data, lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


func _warlock(column := 7.4) -> BossController:
	return _spawn_at(load(WARLOCK), 2, column) as BossController


# --- Rocky cells -----------------------------------------------------------------

func test_rocks_of_the_level_block_placement() -> void:
	var level := battle.level
	assert_false(level.blocked_cells.is_empty(), "the level has rocks")
	for cell in level.blocked_cells:
		assert_true(battle.grid.is_blocked(cell), "%s is rocky" % cell)
		assert_null(_place(&"forest_novice", cell), "nothing stands on a rock")
		assert_false(battle.grid.is_free(cell))
	var free_cells := 0
	for cell in battle.grid.get_all_cells():
		if battle.grid.is_free(cell):
			free_cells += 1
	assert_eq(free_cells, 45 - level.blocked_cells.size(), "every other cell stays usable")


func test_enemies_walk_past_rocks() -> void:
	var rock := battle.level.blocked_cells[0]
	var orc := _spawn_at(orcs.get_enemy(&"orc_warrior"), rock.y, rock.x + 1.2)
	var elapsed := 0.0
	while is_instance_valid(orc) and battle.combat.lane_x(orc) > rock.x * battle.grid.cell_size.x and elapsed < 30.0:
		await simulate(1.0)
		elapsed += 1.0
	assert_true(is_instance_valid(orc) and orc.is_alive(), "nothing on the rock fights it")
	assert_true(elapsed < 30.0, "a rock is scenery for the orcs, not a wall")


func test_invalid_rock_layouts_are_reported() -> void:
	var level := (battle.level.duplicate() as LevelData)
	level.blocked_cells = [Vector2i(9, 0)]
	assert_false(level.validate().is_empty(), "outside the field")
	level.blocked_cells = [Vector2i(3, 1), Vector2i(3, 1)]
	assert_false(level.validate().is_empty(), "listed twice")
	level.blocked_cells = [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4)]
	assert_false(level.validate().is_empty(), "a fully blocked column")


func test_hills_battlefield_theme() -> void:
	var theme := battle.level.battlefield_theme
	assert_eq(theme.terrain_style, "hills")
	assert_eq(battle.background.blocked_cells, battle.level.blocked_cells, "boulders are drawn on the rocks")


# --- Blood Moon Warlock --------------------------------------------------------------

func test_warlock_is_a_ranged_boss_with_its_own_stages() -> void:
	var data: BossData = load(WARLOCK)
	assert_empty(data.validate())
	assert_eq(data.attack_type, &"ranged")
	assert_true(data.rain_damage > 0.0)
	var rain_stage := false
	for phase in data.phases:
		rain_stage = rain_stage or phase.enables_rain
		assert_false(phase.enables_slam, "no ground slam: it fights from afar")
	assert_true(rain_stage, "a stage calls the blood rain")


func test_warlock_stops_at_range_and_shoots() -> void:
	var guardian := _place(&"grove_guardian", Vector2i(2, 2))
	var boss := _warlock()
	await simulate(20.0)
	var gap := (battle.combat.lane_x(boss) - battle.combat.lane_x(guardian)) / battle.grid.cell_size.x
	assert_true(gap > 2.5, "keeps its distance (%.1f cells)" % gap)
	assert_true(guardian.health.current_health < guardian.health.max_health, "bolts reach the guardian")


func test_blood_rain_marks_the_densest_group_then_strikes_it() -> void:
	var cluster: Array[Defender] = []
	for cell in [Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]:
		cluster.append(_place(&"rune_sorcerer", cell))
	var beside := _place(&"rune_sorcerer", Vector2i(2, 2))
	var lonely := _place(&"rune_sorcerer", Vector2i(4, 0))
	var far := _place(&"forest_novice", Vector2i(5, 4))
	var boss := _warlock(8.4)
	var marked: Array[Vector2] = []
	var struck: Array = []
	boss.rain_marked.connect(func(c: Vector2) -> void: marked.append(c))
	boss.rained.connect(func(hit: Array[Combatant]) -> void: struck.append(hit))
	boss.health.take_damage(boss.health.max_health * 0.3)  # first stage: rain
	assert_true(boss.is_rain_enabled())
	while marked.is_empty():
		await simulate(0.2)
	var health_before := []
	for d in cluster:
		health_before.append(d.health.current_health)
	assert_true(struck.is_empty(), "a warning first")
	assert_true(boss.is_rain_pending())
	await simulate(load(WARLOCK).rain_warning + 0.2)
	assert_eq(struck.size(), 1, "then exactly one strike")
	var hit: Array = struck[0]
	assert_eq(hit.size(), 3, "the whole column of three lanes")
	assert_false(hit.has(beside), "the next column is spared")
	for i in cluster.size():
		assert_true(cluster[i].health.current_health < health_before[i], "hit: %s" % cluster[i].cell)
		assert_true(cluster[i].status.has(&"blood_curse"), "cursed: %s" % cluster[i].cell)
	assert_false(hit.has(lonely), "a lone unit further along is spared")
	assert_false(hit.has(far), "units elsewhere are spared")


func test_blood_curse_weakens_attacks_and_wears_off() -> void:
	var sorcerer := _place(&"rune_sorcerer", Vector2i(1, 2))
	var curse: StatusEffectData = load("res://resources/effects/blood_curse.tres")
	battle.combat.apply_effect(sorcerer, curse)
	assert_almost_eq(sorcerer.get_stat_multiplier(&"damage"), curse.damage_mult, 0.001)
	await simulate(curse.duration + 0.5)
	assert_false(sorcerer.status.has(&"blood_curse"))


func test_blood_rain_drains_life_into_the_warlock() -> void:
	for cell in [Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]:
		_place(&"grove_guardian", cell)
	var boss := _warlock(8.4)
	boss.health.take_damage(boss.health.max_health * 0.3)
	var drained := [0.0]
	boss.rained.connect(func(_hit: Array[Combatant]) -> void: drained[0] = boss.health.current_health)
	var before := [0.0]
	boss.rain_marked.connect(func(_c: Vector2) -> void: before[0] = boss.health.current_health)
	var elapsed := 0.0
	while drained[0] == 0.0 and elapsed < 10.0:
		await simulate(0.2)
		elapsed += 0.2
	assert_true(drained[0] > before[0], "the boss heals from the strike (%.0f -> %.0f)" % [before[0], drained[0]])


func test_a_marked_strike_lands_even_if_the_warlock_is_stunned() -> void:
	_place(&"grove_guardian", Vector2i(2, 2))
	var boss := _warlock(8.4)
	boss.health.take_damage(boss.health.max_health * 0.3)
	var struck := [0]
	boss.rained.connect(func(_hit: Array[Combatant]) -> void: struck[0] += 1)
	while not boss.is_rain_pending():
		await simulate(0.2)
	battle.combat.apply_effect(boss, load("res://resources/effects/stunned.tres"))
	await simulate(load(WARLOCK).rain_warning + 0.2)
	assert_eq(struck[0], 1, "the player saw the mark: the strike is fair and certain")


func test_no_rain_without_targets_or_before_its_stage() -> void:
	var boss := _warlock(8.4)
	await simulate(4.0)
	assert_false(boss.is_rain_enabled(), "opening stage: bolts only")
	boss.health.take_damage(boss.health.max_health * 0.3)
	await simulate(4.0)
	assert_false(boss.is_rain_pending(), "nothing to strike on an empty field")


func test_frenzy_stage_calls_berserkers_and_speeds_up() -> void:
	var boss := _warlock(8.0)
	var before := battle.enemies.get_enemies().size()
	boss.health.take_damage(boss.health.max_health * 0.65)
	await wait_frames(1)
	assert_eq(boss.phase, 2, "both stages entered")
	assert_true(boss.get_stat_multiplier(&"attack_speed") > 1.3, "blood frenzy")
	assert_eq(battle.enemies.get_enemies().size(), before + 2 + 3, "two shamans, then three berserkers")


func test_last_defence_throws_the_warlock_back_instead_of_killing_it() -> void:
	var boss := _warlock(0.2)
	var hp := boss.health.current_health
	boss.take_last_defense_hit()
	assert_true(boss.is_alive())
	assert_true(boss.health.current_health < hp)


# --- Levels and campaign -------------------------------------------------------------

func test_five_levels_with_rocks_and_the_warlock_at_the_end() -> void:
	var territory := WorldMapManager.get_territory(&"blood_hills")
	assert_eq(territory.levels.size(), 5)
	assert_false(territory.coming_soon)
	assert_empty(territory.validate())
	var types: Array[StringName] = []
	for i in 5:
		var level: LevelData = territory.levels[i]
		assert_empty(level.validate(), String(level.level_id))
		assert_false(level.blocked_cells.is_empty(), "%s has rocks" % level.level_id)
		assert_eq(level.battlefield_theme.terrain_style, "hills")
		types.append(level.level_type)
		for w in level.waves.size():
			for entry in level.waves[w].entries:
				if entry.enemy is BossData:
					assert_eq(i, 4, "the boss only in the last level")
					assert_eq(w, level.waves.size() - 1, "and only in its final wave")
					assert_eq(entry.enemy.enemy_id, &"orc_blood_warlock")
	assert_eq(types, [&"normal", &"normal", &"challenge", &"assault", &"boss"] as Array[StringName])


func test_blood_hills_are_harder_than_the_forest_edge() -> void:
	var forest := WorldMapManager.get_territory(&"forest_edge")
	var hills := WorldMapManager.get_territory(&"blood_hills")
	for i in 5:
		assert_true(hills.levels[i].get_total_enemy_count() >= forest.levels[i].get_total_enemy_count(),
			"level %d brings at least as many orcs" % (i + 1))


func test_boss_level_can_be_won_by_a_full_defence() -> void:
	await _start(load(LEVEL_DIR + "blood_hills_5.tres"))
	battle.waves.rng.seed = 9
	battle.combat.rng.seed = 9
	var columns := [&"high_archmage", &"moon_seer", &"rune_sorcerer", &"frost_seer", &"rune_sorcerer",
		&"sun_priestess", &"grove_guardian", &"grove_guardian"]
	for lane in GridManager.ROWS:
		for column in columns.size():
			var cell := Vector2i(column, lane)
			if not battle.grid.is_blocked(cell):
				_place(columns[column], cell)
	var boss_seen := [false]
	battle.enemies.enemy_spawned.connect(func(e: Enemy) -> void:
		boss_seen[0] = boss_seen[0] or e is BossController)
	var breaches: Array[String] = []
	battle.base.base_breached.connect(func(e: Enemy) -> void:
		breaches.append("%s lane %d at %.0f hp" % [e.data.enemy_id, e.lane, e.health.current_health]))
	battle.base.last_defense_activated.connect(func(lane: int) -> void:
		breaches.append("defence %d at %.0f s" % [lane, battle.waves.get_elapsed() if battle.waves.has_method("get_elapsed") else -1.0]))
	var elapsed := 0.0
	battle.waves.start(battle.level)
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 700.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	assert_true(boss_seen[0], "the warlock came")
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left %s" % [
		elapsed, battle.base.get_ready_count(), breaches])
