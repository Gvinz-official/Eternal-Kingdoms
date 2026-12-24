class_name DebugSpawner
extends Node
## Development tool: keys 1–5 spawn an enemy on lanes 1–5.
## Exists only in debug builds; the WaveManager (Stage 4) drives real battles.

@export var enemies: EnemyManager
@export var enemy_data: EnemyData


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()


func is_enabled() -> bool:
	return OS.is_debug_build() and enemies != null and enemy_data != null


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not is_enabled():
		return
	var lane := key.keycode - KEY_1
	if lane >= 0 and lane < GridManager.ROWS:
		enemies.spawn_enemy(enemy_data, lane)
		get_viewport().set_input_as_handled()
