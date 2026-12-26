class_name LevelData
extends Resource
## One battle: its terrain and its sequence of waves. The last wave is the
## final one; the level is won once every wave is cleared.

@export var level_id: StringName
## Localization key of the level name.
@export var display_name: String
@export var battlefield_theme: BattlefieldTheme
@export var waves: Array[WaveData] = []
## Rocky cells where nothing can be placed (enemies walk past them).
@export var blocked_cells: Array[Vector2i] = []

@export_group("Fertile fields")
## Wheat fields: an economy unit placed here produces more.
@export var fertile_cells: Array[Vector2i] = []
## Production multiplier of an economy unit on a fertile field.
@export var fertile_bonus: float = 1.5

@export_group("Lava fissures")
## Cells that erupt from time to time, burning whoever stands on them
## (defenders and orcs alike). Units may still be placed there.
@export var fissure_cells: Array[Vector2i] = []
## Seconds between two eruptions of the same fissure.
@export var fissure_interval: float = 14.0
## Seconds of glowing warning before an eruption.
@export var fissure_warning: float = 1.5
@export var fissure_damage: float = 60.0
## Applied to everyone hit (burning).
@export var fissure_effect: StatusEffectData
## Glow of the cracks and of their bursts (lava orange; sulphur gas green).
@export var fissure_color: Color = Color(1.0, 0.45, 0.12)

@export_group("Campaign")
## Kind of stage within a territory (shown on the territory map).
@export var level_type: StringName = &"normal"

@export_group("Rewards")
## Gold for the first victory (replays give a share, see ProgressionManager).
@export var reward_gold: int = 50
## Faction marks for the first victory.
@export var reward_marks: int = 0
## Units unlocked by the first victory.
@export var unlock_units: Array[UnitData] = []


func get_total_enemy_count() -> int:
	var total := 0
	for wave in waves:
		if wave != null:
			total += wave.get_enemy_count()
	return total


const LEVEL_TYPES: Array[StringName] = [&"normal", &"challenge", &"assault", &"boss"]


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
	if not LEVEL_TYPES.has(level_type):
		errors.append("%s: unknown level_type '%s'" % [label, level_type])
	if reward_gold < 0 or reward_marks < 0:
		errors.append("%s: rewards must not be negative" % label)
	var seen := {}
	var per_column := {}
	for cell in blocked_cells:
		if cell.x < 0 or cell.y < 0 or cell.x >= GridManager.COLUMNS or cell.y >= GridManager.ROWS:
			errors.append("%s: blocked cell %s is outside the field" % [label, cell])
		elif seen.has(cell):
			errors.append("%s: blocked cell %s is listed twice" % [label, cell])
		seen[cell] = true
		per_column[cell.x] = int(per_column.get(cell.x, 0)) + 1
	for column: int in per_column:
		if per_column[column] >= GridManager.ROWS:
			errors.append("%s: column %d is fully blocked" % [label, column])
	var fertile_seen := {}
	for cell in fertile_cells:
		if cell.x < 0 or cell.y < 0 or cell.x >= GridManager.COLUMNS or cell.y >= GridManager.ROWS:
			errors.append("%s: fertile field %s is outside the field" % [label, cell])
		elif fertile_seen.has(cell) or seen.has(cell) or fissure_cells.has(cell):
			errors.append("%s: fertile field %s is listed twice or on a rock or fissure" % [label, cell])
		fertile_seen[cell] = true
	if not fertile_cells.is_empty() and fertile_bonus <= 1.0:
		errors.append("%s: fertile_bonus must be above 1" % label)
	var fissures_seen := {}
	for cell in fissure_cells:
		if cell.x < 0 or cell.y < 0 or cell.x >= GridManager.COLUMNS or cell.y >= GridManager.ROWS:
			errors.append("%s: fissure %s is outside the field" % [label, cell])
		elif fissures_seen.has(cell) or seen.has(cell):
			errors.append("%s: fissure %s is listed twice or on a rock" % [label, cell])
		fissures_seen[cell] = true
	if not fissure_cells.is_empty():
		if fissure_interval <= fissure_warning or fissure_warning <= 0.0 or fissure_damage < 0.0:
			errors.append("%s: fissure timing or damage is invalid" % label)
		if fissure_effect != null:
			errors.append_array(fissure_effect.validate(label))
	for unit in unlock_units:
		if unit == null:
			errors.append("%s: empty unlock slot" % label)
	for i in waves.size():
		if waves[i] == null:
			errors.append("%s: wave %d is empty" % [label, i + 1])
		else:
			errors.append_array(waves[i].validate("%s wave %d" % [label, i + 1]))
	return errors
