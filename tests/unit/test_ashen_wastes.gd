extends TestCase
## The Ashen Wastes territory: burning (damage over time), lava fissures
## that erupt under defenders and orcs alike, the wasteland battlefield and
## the Ash Forge Lord with his flame breath.

const BATTLE := "res://scenes/battle/battle.tscn"
const ORCS := "res://resources/factions/orcs.tres"
const FORGE_LORD := "res://resources/enemies/orcs/bosses/orc_forge_lord.tres"
const BURNING := "res://resources/effects/burning.tres"
const LEVEL_DIR := "res://resources/levels/ashen_wastes/"

var battle: Battle
var elves: FactionData
var orcs: FactionData


func before_each() -> void:
	elves = FactionManager.get_faction(&"elves")
	orcs = load(ORCS)
	await _start(load(LEVEL_DIR + "ashen_wastes_1.tres"))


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
	battle.combat.rng.seed = 31
	battle.sky_drops.config = null
	await wait_frames(1)


func _place(id: StringName, cell: Vector2i) -> Defender:
	return battle.units.place_unit(elves.get_unit(id), cell)


func _spawn_at(data: EnemyData, lane: int, column: float) -> Enemy:
	var enemy := battle.enemies.spawn_enemy(data, lane)
	enemy.global_position.x = battle.grid.to_global(Vector2((column + 0.5) * battle.grid.cell_size.x, 0)).x
	return enemy


## Makes one fissure erupt in about [param seconds].
func _prime(cell: Vector2i, seconds: float) -> void:
	var i := battle.fissures.cells.find(cell)
	battle.fissures._timers[i] = seconds


# --- Burning ---------------------------------------------------------------------------

func test_burning_deals_damage_every_second_then_ends() -> void:
	var sorcerer := _place(&"rune_sorcerer", Vector2i(0, 0))
	var burning: StatusEffectData = load(BURNING)
	assert_empty(burning.validate("burning"))
	var hp := sorcerer.health.current_health
	battle.combat.apply_effect(sorcerer, burning)
	await simulate(burning.duration + 1.0)
	assert_almost_eq(hp - sorcerer.health.current_health, burning.damage_per_second * burning.duration, 0.5,
		"one tick a second for the whole duration")
	assert_false(sorcerer.status.has(&"burning"))


func test_burning_can_finish_a_unit_without_errors() -> void:
	var novice := _place(&"forest_novice", Vector2i(0, 0))
	novice.health.take_damage(novice.health.current_health - 5.0)
	battle.combat.apply_effect(novice, load(BURNING))
	await simulate(2.0)
	assert_false(is_instance_valid(novice) and novice.is_alive(), "the last tick kills")


func test_invalid_damage_over_time_is_reported() -> void:
	var effect := (load(BURNING) as StatusEffectData).duplicate() as StatusEffectData
	effect.duration = 0.0
	assert_false(effect.validate("x").is_empty(), "endless burning")
	effect.duration = 3.0
	effect.dot_damage_type = &"fire"
	assert_false(effect.validate("x").is_empty(), "unknown damage type")


# --- Lava fissures -----------------------------------------------------------------------

func test_fissures_of_the_level_are_running() -> void:
	var level := battle.level
	assert_false(level.fissure_cells.is_empty())
	assert_eq(battle.fissures.cells, level.fissure_cells)
	for cell in level.fissure_cells:
		assert_true(battle.grid.is_free(cell), "units may stand on a fissure: %s" % cell)
		assert_true(battle.fissures.get_time_left(cell) > level.fissure_interval - 0.5, "no eruption at the start")
	var times := []
	for cell in level.fissure_cells:
		times.append(battle.fissures.get_time_left(cell))
	assert_ne(times[0], times[1], "fissures erupt one after another, not all at once")


func test_a_fissure_warns_then_burns_whoever_stands_on_it() -> void:
	var cell := battle.level.fissure_cells[0]
	var on_it := _place(&"grove_guardian", cell)
	var beside := _place(&"grove_guardian", Vector2i(cell.x - 1, cell.y))
	var orc := _spawn_at(orcs.get_enemy(&"orc_brute"), cell.y, cell.x)
	orc.process_mode = Node.PROCESS_MODE_DISABLED  # keep it on the fissure
	var warned := []
	var erupted := []
	battle.fissures.warned.connect(func(c: Vector2i) -> void: warned.append(c))
	battle.fissures.erupted.connect(func(c: Vector2i, hit: Array[Combatant]) -> void: erupted.append([c, hit]))
	_prime(cell, 2.0)
	await simulate(0.7)
	assert_eq(warned, [cell], "the crack glows first")
	assert_true(battle.fissures.is_warning(cell))
	assert_true(erupted.is_empty())
	var hp_orc := orc.health.current_health
	await simulate(1.6)
	assert_eq(erupted.size(), 1)
	var hit: Array = erupted[0][1]
	assert_true(hit.has(on_it), "the defender on the fissure")
	assert_true(hit.has(orc), "and the orc on it: fissures are traps too")
	assert_false(hit.has(beside), "the neighbour cell is safe")
	assert_true(on_it.status.has(&"burning"))
	assert_true(orc.health.current_health < hp_orc)
	assert_eq(beside.health.current_health, beside.health.max_health)
	assert_true(battle.fissures.get_time_left(cell) > battle.level.fissure_interval - 1.0, "then rests")


func test_fissures_pause_with_the_battle() -> void:
	var cell := battle.level.fissure_cells[0]
	_prime(cell, 1.0)
	battle.set_paused(true)
	await wait_frames(30)
	var left := battle.fissures.get_time_left(cell)
	battle.set_paused(false)
	assert_almost_eq(left, 1.0, 0.001, "no eruption while paused")


func test_invalid_fissure_layouts_are_reported() -> void:
	var level := battle.level.duplicate() as LevelData
	level.fissure_cells = [Vector2i(0, 7)]
	assert_false(level.validate().is_empty(), "outside the field")
	level.fissure_cells = [level.blocked_cells[0]]
	assert_false(level.validate().is_empty(), "on a rock")
	level.fissure_cells = [Vector2i(1, 1)]
	level.fissure_warning = level.fissure_interval
	assert_false(level.validate().is_empty(), "warning as long as the interval")


func test_levels_without_fissures_have_none() -> void:
	await _start(load("res://resources/levels/forest_edge/forest_edge_1.tres"))
	assert_true(battle.fissures.cells.is_empty())
	assert_false(battle.fissures.is_physics_processing())


func test_wasteland_battlefield_theme() -> void:
	assert_eq(battle.level.battlefield_theme.terrain_style, "wasteland")


# --- Ash Forge Lord ------------------------------------------------------------------------

func test_forge_lord_has_its_own_attacks_and_stages() -> void:
	var data: BossData = load(FORGE_LORD)
	assert_empty(data.validate())
	assert_eq(data.attack_type, &"melee")
	var breath := false
	for phase in data.phases:
		breath = breath or phase.enables_breath
		assert_false(phase.enables_rain or phase.enables_slam, "not a copy of the other bosses")
	assert_true(breath)


func test_flame_breath_burns_the_lane_ahead_only() -> void:
	var near := _place(&"rune_sorcerer", Vector2i(5, 2))
	var far := _place(&"rune_sorcerer", Vector2i(1, 2))
	var other_lane := _place(&"rune_sorcerer", Vector2i(5, 1))
	var boss := _spawn_at(load(FORGE_LORD), 2, 7.6) as BossController
	boss.process_mode = Node.PROCESS_MODE_PAUSABLE
	var hits := []
	boss.breathed.connect(func(hit: Array[Combatant]) -> void: hits.append(hit))
	await simulate(3.0)
	assert_true(hits.is_empty(), "no breath before its stage")
	boss.health.take_damage(boss.health.max_health * 0.35)
	assert_true(boss.is_breath_enabled())
	assert_true(boss.status.has(&"forge_armor"), "forge armour in the second stage")
	assert_true(boss.get_armor() > (load(FORGE_LORD) as BossData).armor)
	var elapsed := 0.0
	while hits.is_empty() and elapsed < 6.0:
		await simulate(0.2)
		elapsed += 0.2
	assert_eq(hits.size(), 1)
	var hit: Array = hits[0]
	assert_true(hit.has(near), "the sorcerer in front of it")
	assert_false(hit.has(far), "out of reach")
	assert_false(hit.has(other_lane), "another lane")
	assert_true(near.status.has(&"burning"))


func test_molten_rage_stage() -> void:
	var boss := _spawn_at(load(FORGE_LORD), 2, 8.0) as BossController
	var before := battle.enemies.get_enemies().size()
	boss.health.take_damage(boss.health.max_health * 0.7)
	await wait_frames(1)
	assert_eq(boss.phase, 2)
	assert_true(boss.get_stat_multiplier(&"attack_speed") > 1.3)
	assert_true(boss.get_move_speed() > (load(FORGE_LORD) as BossData).move_speed)
	assert_eq(battle.enemies.get_enemies().size(), before + 2 + 3, "two brutes, then three wolf riders")


# --- Levels and campaign -----------------------------------------------------------------------

func test_five_levels_with_fissures_and_the_forge_lord_at_the_end() -> void:
	var territory := WorldMapManager.get_territory(&"ashen_wastes")
	assert_eq(territory.levels.size(), 5)
	assert_false(territory.coming_soon)
	assert_empty(territory.validate())
	for i in 5:
		var level: LevelData = territory.levels[i]
		assert_empty(level.validate(), String(level.level_id))
		assert_true(level.fissure_cells.size() >= 2, "%s has fissures" % level.level_id)
		assert_eq(level.battlefield_theme.terrain_style, "wasteland")
		for w in level.waves.size():
			for entry in level.waves[w].entries:
				if entry.enemy is BossData:
					assert_eq(i, 4, "the boss only in the last level")
					assert_eq(w, level.waves.size() - 1)
					assert_eq(entry.enemy.enemy_id, &"orc_forge_lord")


func test_ashen_wastes_are_the_hardest_orc_land() -> void:
	var hills := WorldMapManager.get_territory(&"blood_hills")
	var wastes := WorldMapManager.get_territory(&"ashen_wastes")
	assert_true(wastes.difficulty > hills.difficulty)
	for i in 5:
		assert_true(wastes.levels[i].get_total_enemy_count() >= hills.levels[i].get_total_enemy_count(),
			"level %d brings at least as many orcs as in the hills" % (i + 1))


func test_coming_soon_territories_cannot_be_entered() -> void:
	var territory := (WorldMapManager.get_territory(&"ashen_wastes").duplicate() as TerritoryData)
	territory.coming_soon = true
	assert_false(WorldMapManager.can_enter(territory))


func test_boss_level_can_be_won_by_a_full_defence() -> void:
	await _start(load(LEVEL_DIR + "ashen_wastes_5.tres"))
	battle.waves.rng.seed = 13
	battle.combat.rng.seed = 13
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
		breaches.append("%s lane %d" % [e.data.enemy_id, e.lane]))
	var elapsed := 0.0
	battle.waves.start(battle.level)
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < 700.0:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	assert_true(boss_seen[0], "the forge lord came")
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s, %d defences left %s" % [
		elapsed, battle.base.get_ready_count(), breaches])
