class_name WaveManager
extends Node
## WaveManager: runs the waves of a level from its [LevelData].
##
## For every wave: preparation countdown → spawning on schedule → fight until
## every enemy of the wave is gone → next wave. The level is complete when
## the final wave is cleared. Nothing about wave contents is hardcoded here.

signal wave_preparing(wave_index: int, seconds: float)
signal big_wave_incoming(wave_index: int)
signal wave_started(wave_index: int)
signal wave_cleared(wave_index: int)
signal enemies_remaining_changed(remaining: int)
signal all_waves_completed

enum State { IDLE, PREPARING, SPAWNING, FIGHTING, COMPLETED, STOPPED }

@export var enemies: EnemyManager

var level: LevelData
var state: State = State.IDLE
## Index of the current (or upcoming) wave; -1 before start.
var current_index: int = -1
var rng := RandomNumberGenerator.new()

var _timer: float = 0.0
var _wave_time: float = 0.0
var _schedule: Array[Dictionary] = []  # {time, enemy, lane}, sorted by time
var _alive: Array[Enemy] = []
var _last_lane: int = -1


func _ready() -> void:
	rng.randomize()
	if enemies != null:
		# Every enemy that appears during a wave belongs to it, including
		# reinforcements summoned by a boss: the wave is cleared only when
		# all of them are gone.
		enemies.enemy_spawned.connect(_on_enemy_spawned)


## Starts the level. Returns false if waves are already running or done.
func start(level_data: LevelData) -> bool:
	if state != State.IDLE or level_data == null or level_data.waves.is_empty():
		return false
	level = level_data
	_prepare(0)
	return true


# Leaving the tree means the battle is being torn down (scene change). The
# enemies leave after this node, and must not be counted as cleared waves.
func _exit_tree() -> void:
	if state != State.COMPLETED:
		stop()


## Halts everything (defeat or leaving the battle). Cannot be restarted.
func stop() -> void:
	if state == State.COMPLETED:
		return  # a won level stays won
	state = State.STOPPED
	_schedule.clear()


func get_wave_count() -> int:
	return level.waves.size() if level != null else 0


## 1-based number of the current wave for display (0 before start).
func get_wave_number() -> int:
	return current_index + 1


func get_current_wave() -> WaveData:
	if level == null or current_index < 0 or current_index >= level.waves.size():
		return null
	return level.waves[current_index]


func is_final_wave() -> bool:
	return current_index == get_wave_count() - 1


## Seconds until the upcoming wave starts (0 when not preparing).
func get_time_to_next_wave() -> float:
	return _timer if state == State.PREPARING else 0.0


## Enemies of the current wave not yet spawned plus those still alive.
func get_remaining_enemies() -> int:
	return _schedule.size() + _alive.size()


## Share of the level already completed, 0..1 (for the progress bar).
func get_progress() -> float:
	var count := get_wave_count()
	if count == 0:
		return 0.0
	if state == State.COMPLETED:
		return 1.0
	var done := float(maxi(current_index, 0))
	var wave := get_current_wave()
	if wave != null and (state == State.SPAWNING or state == State.FIGHTING):
		var total := wave.get_enemy_count()
		if total > 0:
			done += 1.0 - float(get_remaining_enemies()) / float(total)
	return clampf(done / count, 0.0, 1.0)


func _prepare(index: int) -> void:
	current_index = index
	state = State.PREPARING
	var wave := level.waves[index]
	_timer = wave.delay_before
	wave_preparing.emit(index, _timer)
	if wave.is_big_wave:
		big_wave_incoming.emit(index)


func _start_wave() -> void:
	state = State.SPAWNING
	_wave_time = 0.0
	_schedule.clear()
	for entry in level.waves[current_index].entries:
		for i in entry.count:
			_schedule.append({
				"time": entry.start_delay + i * entry.spawn_interval,
				"enemy": entry.enemy,
				"lane": _pick_lane(entry.lanes),
			})
	_schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	wave_started.emit(current_index)
	enemies_remaining_changed.emit(get_remaining_enemies())


func _physics_process(delta: float) -> void:
	match state:
		State.PREPARING:
			_timer -= delta
			if _timer <= 0.0:
				_timer = 0.0
				_start_wave()
		State.SPAWNING:
			_wave_time += delta
			while not _schedule.is_empty() and _schedule[0].time <= _wave_time:
				var item: Dictionary = _schedule.pop_front()
				_spawn(item.enemy, item.lane)
			if _schedule.is_empty():
				state = State.FIGHTING
				_check_cleared()


func _spawn(enemy_data: EnemyData, lane: int) -> void:
	var enemy := enemies.spawn_enemy(enemy_data, lane)
	if enemy == null:
		enemies_remaining_changed.emit(get_remaining_enemies())


func _on_enemy_spawned(enemy: Enemy) -> void:
	if state != State.SPAWNING and state != State.FIGHTING:
		return
	if _alive.has(enemy):
		return
	_alive.append(enemy)
	enemy.died.connect(func(_c: Combatant) -> void: _forget(enemy))
	enemy.tree_exiting.connect(_forget.bind(enemy))
	enemies_remaining_changed.emit(get_remaining_enemies())


func _forget(enemy: Enemy) -> void:
	if not _alive.has(enemy):
		return
	_alive.erase(enemy)
	enemies_remaining_changed.emit(get_remaining_enemies())
	if state == State.FIGHTING:
		_check_cleared()


func _check_cleared() -> void:
	if not _alive.is_empty():
		return
	wave_cleared.emit(current_index)
	if is_final_wave():
		state = State.COMPLETED
		all_waves_completed.emit()
	else:
		_prepare(current_index + 1)


# Random lane from the allowed set, avoiding the previous lane when possible
# so a group spreads across the field.
func _pick_lane(allowed: PackedInt32Array) -> int:
	var options: Array[int] = []
	if allowed.is_empty():
		for lane in GridManager.ROWS:
			options.append(lane)
	else:
		for lane in allowed:
			options.append(lane)
	if options.size() > 1 and options.has(_last_lane):
		options.erase(_last_lane)
	_last_lane = options[rng.randi_range(0, options.size() - 1)]
	return _last_lane
