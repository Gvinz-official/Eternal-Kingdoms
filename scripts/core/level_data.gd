class_name LevelData
extends Resource
## One battle: its terrain and its sequence of waves. The last wave is the
## final one; the level is won once every wave is cleared.

@export var level_id: StringName
## Localization key of the level name.
@export var display_name: String
@export var battlefield_theme: BattlefieldTheme
@export var waves: Array[WaveData] = []


func get_total_enemy_count() -> int:
	var total := 0
	for wave in waves:
		if wave != null:
			total += wave.get_enemy_count()
	return total


func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	var label := String(level_id) if level_id != &"" else resource_path
	if level_id == &"":
		errors.append("%s: level_id is empty" % label)
	if display_name.is_empty():
		errors.append("%s: display_name is empty" % label)
	if battlefield_theme == null:
		errors.append("%s: battlefield_theme is not set" % label)
	if waves.is_empty():
		errors.append("%s: a level needs at least one wave" % label)
	for i in waves.size():
		if waves[i] == null:
			errors.append("%s: wave %d is empty" % [label, i + 1])
		else:
			errors.append_array(waves[i].validate("%s wave %d" % [label, i + 1]))
	return errors
