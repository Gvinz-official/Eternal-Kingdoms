class_name DebugSpawner
extends Node
## Development tool: keys 1–5 spawn the selected enemy on lanes 1–5, Tab
## picks the next enemy type of the roster (bosses included).
## Exists only in debug builds; the WaveManager drives real battles.

signal selection_changed(enemy_data: EnemyData)

@export var enemies: EnemyManager
## Faction whose enemies (and bosses) can be spawned.
@export var enemy_faction: FactionData
@export var enemy_data: EnemyData


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
		return
	if enemy_data == null and enemy_faction != null and not enemy_faction.enemies.is_empty():
		enemy_data = enemy_faction.enemies[0]


func is_enabled() -> bool:
	return OS.is_debug_build() and enemies != null and enemy_data != null


## Selects the next enemy type of the roster.
func select_next() -> void:
	if enemy_faction == null or enemy_faction.enemies.is_empty():
		return
	var index := enemy_faction.enemies.find(enemy_data)
	enemy_data = enemy_faction.enemies[(index + 1) % enemy_faction.enemies.size()]
	selection_changed.emit(enemy_data)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not is_enabled():
		return
	if key.keycode == KEY_TAB:
		select_next()
		get_viewport().set_input_as_handled()
		return
	var lane := key.keycode - KEY_1
	if lane >= 0 and lane < GridManager.ROWS:
		enemies.spawn_enemy(enemy_data, lane)
		get_viewport().set_input_as_handled()
