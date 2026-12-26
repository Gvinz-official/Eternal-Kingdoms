class_name RaiseDead
extends CombatantComponent
## Runtime of RaiseDeadData: listens for enemy deaths and raises a corpse on
## the nearest free cell at or behind (left of) where the enemy fell.

signal raised(summon: Defender)

var data: RaiseDeadData
var _combat: CombatManager
var _raised: Array[Defender] = []


func configure(_stats: CombatantData) -> void:  # override
	var unit := get_combatant()
	if unit != null and unit.combat != null:
		_combat = unit.combat
		_combat.combatant_died.connect(_on_combatant_died)


func stop() -> void:  # override
	if _combat != null and _combat.combatant_died.is_connected(_on_combatant_died):
		_combat.combatant_died.disconnect(_on_combatant_died)


func get_raised() -> Array[Defender]:
	# Untyped loop variable: a destroyed corpse is checked before any typed use.
	var alive: Array[Defender] = []
	for summon in _raised:
		if is_instance_valid(summon) and summon.is_alive():
			alive.append(summon)
	_raised = alive
	return _raised


func _on_combatant_died(combatant: Combatant) -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_alive() or not combatant is Enemy or combatant is BossController:
		return
	if absi(combatant.lane - unit.lane) > data.lane_radius or get_raised().size() >= data.max_active:
		return
	var x := _combat.lane_x(combatant)
	if absf(x - _combat.lane_x(unit)) > _combat.cells_to_pixels(data.radius_cells):
		return
	var column := clampi(int(x / _combat.grid.cell_size.x), 0, GridManager.COLUMNS - 1)
	# Deferred: deaths arrive in the middle of damage loops.
	_raise.call_deferred(combatant.lane, column)


func _raise(lane: int, column: int) -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_alive() or get_raised().size() >= data.max_active:
		return
	for step in 3:
		var cell := Vector2i(column - step, lane)
		if cell.x < 0:
			break
		var summon := _combat.summon_defender(data.unit, cell)
		if summon == null:
			continue
		if data.lifetime > 0.0:
			summon.add_child(Lifetime.create(data.lifetime))
		_raised.append(summon)
		_combat.spawn_effect(VisualEffect.Kind.SUMMON, summon.global_position, Color(0.55, 1.0, 0.7))
		unit.visual.play_attack()
		raised.emit(summon)
		return
