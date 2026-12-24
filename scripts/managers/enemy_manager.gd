class_name EnemyManager
extends Node2D
## EnemyManager: spawns enemies at the right edge of a lane, tracks the
## living ones and reports kills and break-throughs. What a break-through
## means (last defence, defeat) is decided by the battle, not here.

signal enemy_spawned(enemy: Enemy)
signal enemy_killed(enemy: Enemy)
signal enemy_reached_base(enemy: Enemy)

## Distance to the right of the field where enemies appear.
const SPAWN_OFFSET := 70.0

@export var grid: GridManager
@export var combat: CombatManager


func _ready() -> void:
	y_sort_enabled = true


## Spawns an enemy at the right edge of a lane. Returns null if invalid.
func spawn_enemy(enemy_data: EnemyData, lane: int) -> Enemy:
	if enemy_data == null or not enemy_data.validate().is_empty():
		push_error("EnemyManager: invalid enemy data %s" % enemy_data)
		return null
	if lane < 0 or lane >= GridManager.ROWS:
		push_error("EnemyManager: invalid lane %d" % lane)
		return null
	var enemy := enemy_data.character_scene.instantiate() as Enemy
	if enemy == null:
		push_error("EnemyManager: character_scene of '%s' is not an Enemy" % enemy_data.enemy_id)
		return null
	enemy.setup(enemy_data, lane)
	enemy.combat = combat
	var spawn_local := Vector2(grid.get_field_size().x + SPAWN_OFFSET, grid.get_lane_y(lane))
	enemy.position = to_local(grid.to_global(spawn_local))
	enemy.died.connect(func(_c: Combatant) -> void: enemy_killed.emit(enemy))
	enemy.reached_base.connect(enemy_reached_base.emit)
	add_child(enemy)
	enemy_spawned.emit(enemy)
	return enemy


## Removes an enemy without counting it as killed (e.g. it reached the base).
func remove_enemy(enemy: Enemy) -> void:
	if is_instance_valid(enemy) and enemy.get_parent() == self:
		enemy.queue_free()


func get_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for child in get_children():
		var enemy := child as Enemy
		if enemy != null and enemy.is_alive() and not enemy.is_queued_for_deletion():
			result.append(enemy)
	return result


func clear_enemies() -> void:
	for enemy in get_enemies():
		enemy.queue_free()
