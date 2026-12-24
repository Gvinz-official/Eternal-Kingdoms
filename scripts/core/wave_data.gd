class_name WaveData
extends Resource
## One wave of a level: which enemies come, when and on which lanes.

## Preparation time before this wave starts (after the previous one is cleared).
@export var delay_before: float = 15.0
## Big waves are announced with a warning before they start.
@export var is_big_wave: bool = false
@export var entries: Array[WaveSpawnEntry] = []


func get_enemy_count() -> int:
	var total := 0
	for entry in entries:
		if entry != null:
			total += entry.count
	return total


func validate(label: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if delay_before < 0.0:
		errors.append("%s: delay_before must not be negative" % label)
	if entries.is_empty():
		errors.append("%s: a wave needs at least one spawn entry" % label)
	for i in entries.size():
		if entries[i] == null:
			errors.append("%s: entry %d is empty" % [label, i])
		else:
			errors.append_array(entries[i].validate("%s entry %d" % [label, i]))
	return errors
