extends TestCase
## Wave, last-defence and outcome checks (GDD sections 6, 9 and 17 "Волны").

const BATTLE := "res://scenes/battle/battle.tscn"
const ORC := "res://resources/enemies/orcs/orc_warrior.tres"
const THEME := "res://resources/battlefields/elven_glade.tres"
const LEVEL_1 := "res://resources/levels/forest_edge/forest_edge_1.tres"

var battle: Battle
var orc: EnemyData


func before_each() -> void:
	orc = load(ORC)


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(battle):
		battle.free()


## Builds a level: one Array per wave of [count, start_delay, interval, lanes].
func _make_level(waves: Array, delay := 1.0, big_waves: Array = [], enemy: EnemyData = null) -> LevelData:
	var level := LevelData.new()
	level.level_id = &"test_level"
	level.display_name = "LEVEL_FOREST_EDGE_1"
	level.battlefield_theme = load(THEME)
	for i in waves.size():
		var wave := WaveData.new()
		wave.delay_before = delay
		wave.is_big_wave = big_waves.has(i)
		for spec: Array in waves[i]:
			var entry := WaveSpawnEntry.new()
			entry.enemy = enemy if enemy != null else orc
			entry.count = spec[0]
			entry.start_delay = spec[1]
			entry.spawn_interval = spec[2]
			entry.lanes = PackedInt32Array(spec[3]) if spec.size() > 3 else PackedInt32Array()
			wave.entries.append(entry)
		level.waves.append(wave)
	return level


func _start(level: LevelData, auto_start := true) -> void:
	battle = load(BATTLE).instantiate()
	battle.level = level
	battle.auto_start_waves = auto_start
	add_child(battle)
	battle.waves.rng.seed = 7
	battle.sky_drops.config = null  # keep the field quiet
	await wait_frames(1)


func _kill_all_enemies() -> void:
	for enemy in battle.enemies.get_enemies():
		enemy.health.take_damage(1.0e9)


# --- Data --------------------------------------------------------------------

func test_level_one_follows_the_standard_structure() -> void:
	var level: LevelData = load(LEVEL_1)
	assert_empty(level.validate())
	assert_eq(level.waves.size(), 5, "five waves")
	assert_false(level.waves[0].is_big_wave)
	assert_true(level.waves[3].is_big_wave, "wave 4: reinforced assault")
	assert_true(level.waves[4].is_big_wave, "wave 5: final wave")
	for i in range(1, 5):
		assert_true(level.waves[i].get_enemy_count() >= level.waves[i - 1].get_enemy_count(),
			"waves grow")


func test_invalid_level_is_reported() -> void:
	var level := LevelData.new()
	assert_true(level.validate().size() >= 3)
	var bad := _make_level([[[0, 0.0, 1.0, [7]]]])
	assert_true(bad.validate().size() >= 2, "zero count and lane 7 rejected")


# --- Spawning ----------------------------------------------------------------

func test_enemies_spawn_by_configuration() -> void:
	await _start(_make_level([[[3, 0.5, 1.0, [2]]]], 1.0))
	var spawned: Array = []
	battle.enemies.enemy_spawned.connect(func(e: Enemy) -> void: spawned.append(e))
	await simulate(1.2)  # 1 s preparation + 0.5 s start delay not reached yet
	assert_eq(spawned.size(), 0, "nothing before preparation and start delay")
	await simulate(0.5)
	assert_eq(spawned.size(), 1)
	await simulate(2.2)
	assert_eq(spawned.size(), 3, "three enemies one second apart")
	for enemy: Enemy in spawned:
		assert_eq(enemy.lane, 2, "configured lane")
		assert_eq(enemy.data, orc)


func test_random_lanes_spread_groups() -> void:
	await _start(_make_level([[[6, 0.0, 0.2]]], 0.1))
	await simulate(2.0)
	var lanes := {}
	var previous := -1
	for enemy in battle.enemies.get_enemies():
		assert_ne(enemy.lane, previous, "no lane twice in a row")
		previous = enemy.lane
		lanes[enemy.lane] = true
	assert_true(lanes.size() >= 3, "spread over several lanes")


func test_waves_never_restart_or_skip() -> void:
	await _start(_make_level([[[1, 0.0, 1.0]], [[1, 0.0, 1.0]]], 0.5))
	var started: Array = []
	battle.waves.wave_started.connect(func(i: int) -> void: started.append(i))
	assert_false(battle.waves.start(battle.level), "a running level cannot be started again")
	await simulate(1.5)
	assert_eq(started, [0])
	await simulate(3.0)
	assert_eq(started, [0], "next wave waits until the current one is cleared")
	_kill_all_enemies()
	await simulate(1.5)
	assert_eq(started, [0, 1])


func test_preparation_interval_between_waves() -> void:
	await _start(_make_level([[[1, 0.0, 1.0]], [[1, 0.0, 1.0]]], 3.0))
	await simulate(3.5)
	_kill_all_enemies()
	await wait_frames(2)
	assert_eq(battle.waves.state, WaveManager.State.PREPARING)
	assert_almost_eq(battle.waves.get_time_to_next_wave(), 3.0, 0.3)
	assert_eq(battle.waves.get_wave_number(), 2)


func test_final_wave_enemy_does_not_appear_early() -> void:
	var boss := orc.duplicate() as EnemyData
	boss.enemy_id = &"test_final_enemy"
	var level := _make_level([[[2, 0.0, 0.5]], [[2, 0.0, 0.5]]], 0.5)
	level.waves[1].entries[0].enemy = boss
	await _start(level)
	var spawned_ids: Array = []
	battle.enemies.enemy_spawned.connect(func(e: Enemy) -> void: spawned_ids.append(e.data.enemy_id))
	await simulate(3.0)
	assert_false(spawned_ids.has(&"test_final_enemy"), "final enemy absent during wave 1")
	_kill_all_enemies()
	await simulate(2.5)
	assert_true(spawned_ids.has(&"test_final_enemy"), "final enemy arrives with the final wave")


func test_big_wave_is_announced() -> void:
	await _start(_make_level([[[1, 0.0, 1.0]], [[1, 0.0, 1.0]]], 0.5, [1]))
	var warned: Array = []
	battle.waves.big_wave_incoming.connect(func(i: int) -> void: warned.append(i))
	await simulate(1.0)
	_kill_all_enemies()
	await wait_frames(2)
	assert_eq(warned, [1])
	assert_eq(battle.hud.get_banner_text(), tr("FINAL_WAVE_WARNING"), "last big wave = final wave warning")


# --- Outcome -----------------------------------------------------------------

func test_victory_only_after_every_wave_is_cleared() -> void:
	await _start(_make_level([[[2, 0.0, 0.5]], [[2, 0.0, 2.0]]], 0.5))
	await simulate(2.0)
	_kill_all_enemies()
	await simulate(0.5)
	assert_eq(battle.outcome, Battle.Outcome.PLAYING, "wave 1 cleared is not a victory")
	await simulate(1.0)  # wave 2: first enemy out, second due 2 s later
	_kill_all_enemies()
	await simulate(0.3)
	assert_eq(battle.outcome, Battle.Outcome.PLAYING, "final wave not fully spawned yet")
	await simulate(2.0)
	_kill_all_enemies()
	await wait_frames(2)
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)
	assert_true(battle.hud.is_result_visible())
	assert_eq(battle.hud.get_result_title(), "VICTORY_TITLE")
	assert_true(get_tree().paused, "battle frozen on the result screen")


func test_hud_shows_wave_progress() -> void:
	await _start(_make_level([[[2, 0.0, 0.5]], [[2, 0.0, 0.5]]], 0.5))
	await simulate(2.0)
	await wait_frames(1)
	var label := battle.hud.get_node("%WaveLabel") as Label
	assert_eq(label.text, tr("WAVE_COUNTER") % [1, 2])
	assert_eq(battle.waves.get_remaining_enemies(), 2)
	battle.enemies.get_enemies()[0].health.take_damage(1.0e9)
	assert_almost_eq(battle.waves.get_progress(), 0.25, 0.01, "half of wave 1 of 2")


# --- Last defence ------------------------------------------------------------

func test_last_defence_clears_its_lane_once_then_breach_means_defeat() -> void:
	await _start(_make_level([[[1, 0.0, 1.0]]], 100.0), false)
	var a := battle.enemies.spawn_enemy(orc, 3)
	var b := battle.enemies.spawn_enemy(orc, 3)
	var other := battle.enemies.spawn_enemy(orc, 1)
	await wait_frames(1)
	b.position.x -= 400.0  # mid-lane, closer to the base
	assert_true(battle.base.handle_enemy_at_base(a), "ready defence handles the enemy")
	assert_false(battle.base.is_defense_ready(3))
	await simulate(4.0)
	assert_false(is_instance_valid(a) and a.is_alive(), "first enemy destroyed")
	assert_false(is_instance_valid(b) and b.is_alive(), "every enemy on the lane destroyed")
	assert_true(other.is_alive(), "other lanes untouched")
	assert_eq(battle.base.get_defense(3).state, LastDefense.State.USED)
	assert_eq(battle.base.get_ready_count(), 4)
	assert_eq(battle.outcome, Battle.Outcome.PLAYING)

	var c := battle.enemies.spawn_enemy(orc, 3)
	await wait_frames(1)
	assert_false(battle.base.handle_enemy_at_base(c), "no second use in the same level")
	await wait_frames(1)
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT)
	assert_eq(battle.hud.get_result_title(), "DEFEAT_TITLE")


func test_walking_enemy_triggers_the_defence_through_the_battle() -> void:
	await _start(_make_level([[[1, 0.0, 1.0]]], 100.0), false)
	var enemy := battle.enemies.spawn_enemy(orc, 0)
	enemy.position.x = battle.enemies.to_local(battle.grid.to_global(Vector2(15, 0))).x
	await simulate(2.0)
	assert_false(battle.base.is_defense_ready(0))
	assert_eq(battle.outcome, Battle.Outcome.PLAYING)


func test_defeat_stops_the_waves() -> void:
	await _start(_make_level([[[3, 0.0, 5.0]]], 0.2))
	await simulate(0.5)
	for lane in GridManager.ROWS:
		battle.base.get_defense(lane).state = LastDefense.State.USED
	var enemy := battle.enemies.spawn_enemy(orc, 2)
	await wait_frames(1)
	battle.base.handle_enemy_at_base(enemy)
	await wait_frames(1)
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT)
	assert_eq(battle.waves.state, WaveManager.State.STOPPED)
	battle.set_paused(false)
	assert_true(get_tree().paused, "result screen cannot be unpaused by the pause menu")


func test_tearing_down_a_battle_never_decides_the_outcome() -> void:
	await _start(_make_level([[[2, 0.0, 0.2]]], 0.1))
	await simulate(1.0)
	assert_eq(battle.enemies.get_enemies().size(), 2, "final wave fully on the field")
	battle.free()
	await wait_frames(1)
	assert_false(get_tree().paused, "freeing the battle mid-fight did not pause the game")


# --- Full level --------------------------------------------------------------

func _wait_for_outcome(max_game_seconds: float) -> float:
	var elapsed := 0.0
	while battle.outcome == Battle.Outcome.PLAYING and elapsed < max_game_seconds:
		await simulate(5.0, 20.0)
		elapsed += 5.0
	return elapsed


func test_level_one_plays_from_start_to_victory() -> void:
	var level: LevelData = load(LEVEL_1)
	await _start(level)
	var sorcerer := battle.faction.get_unit(&"rune_sorcerer")
	for lane in GridManager.ROWS:
		battle.units.place_unit(sorcerer, Vector2i(0, lane))
		battle.units.place_unit(sorcerer, Vector2i(1, lane))
	var started: Array = []
	battle.waves.wave_started.connect(func(i: int) -> void: started.append(i))
	var elapsed := await _wait_for_outcome(400.0)
	assert_eq(battle.outcome, Battle.Outcome.VICTORY, "won after %.0f s" % elapsed)
	assert_eq(started, [0, 1, 2, 3, 4], "every wave ran once, in order")
	assert_eq(battle.base.get_ready_count(), 5, "no lane needed its last defence")


func test_undefended_level_ends_in_defeat_after_the_last_defences() -> void:
	var level: LevelData = load(LEVEL_1)
	await _start(level)
	var elapsed := await _wait_for_outcome(400.0)
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT, "lost after %.0f s" % elapsed)
	assert_true(battle.base.get_ready_count() < 5, "last defences fired first")
