class_name WaveSpawnEntry
extends Resource
## One group of identical enemies inside a wave.

@export var enemy: EnemyData
@export var count: int = 1
## Seconds after the wave starts before the first enemy of this group.
@export var start_delay: float = 0.0
## Seconds between two enemies of this group.
@export var spawn_interval: float = 3.0
## Allowed lanes (0–4). Empty = any lane, chosen at random.
@export var lanes: PackedInt32Array = PackedInt32Array()


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if enemy == null:
		errors.append("%s: enemy is not set" % label)
	else:
		errors.append_array(enemy.validate())
	if count <= 0:
		errors.append("%s: count must be positive" % label)
	if start_delay < 0.0 or spawn_interval < 0.0:
		errors.append("%s: delays must not be negative" % label)
	for lane in lanes:
		if lane < 0 or lane >= GridManager.ROWS:
			errors.append("%s: invalid lane %d" % [label, lane])
	return errors
