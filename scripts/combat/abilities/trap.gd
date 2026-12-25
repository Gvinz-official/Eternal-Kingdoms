class_name Trap
extends CombatantComponent
## Runtime of a TrapData: waits until armed, then goes off when an enemy
## steps on it (or by itself, for a powder keg). See TrapData.

signal triggered(hit: Array[Combatant])

var data: TrapData
var _arm_left := 0.0
var _rearm_left := 0.0
var _active := true
var _spent := false


func configure(_stats: CombatantData) -> void:  # override
	_arm_left = data.arm_time
	var unit := get_combatant()
	if unit != null:
		unit.concealed = true


func is_armed() -> bool:
	return _arm_left <= 0.0 and not _spent


func stop() -> void:  # override
	_active = false
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if not _active or _spent or unit == null or unit.combat == null or not unit.is_alive():
		return
	if _arm_left > 0.0:
		_arm_left -= delta
		if _arm_left <= 0.0:
			unit.visual.queue_redraw()
			if data.trigger_on_arm:
				_go_off(unit, null)
		return
	_rearm_left = maxf(_rearm_left - delta, 0.0)
	if _rearm_left > 0.0:
		return
	var victim := _victim(unit)
	if victim != null:
		_go_off(unit, victim)


## The first living enemy standing on the trap.
func _victim(unit: Combatant) -> Combatant:
	var x := unit.combat.lane_x(unit)
	var reach := unit.combat.cells_to_pixels(data.trigger_reach_cells)
	for enemy in unit.combat.get_combatants(Combatant.Team.ENEMIES, unit.lane):
		if absf(unit.combat.lane_x(enemy) - x) <= reach:
			return enemy
	return null


func _go_off(unit: Combatant, victim: Combatant) -> void:
	var targets: Array[Combatant] = []
	if data.area_radius_cells > 0.0 or victim == null:
		var radius := unit.combat.cells_to_pixels(maxf(data.area_radius_cells, data.trigger_reach_cells))
		targets = unit.combat.find_in_area(Combatant.Team.ENEMIES, unit.lane, data.area_lane_radius,
			unit.combat.lane_x(unit), radius)
	else:
		targets = [victim]
	var payload := AttackPayload.new()
	# The unit's own damage stat is a multiplier for a trap (1.0 = as set in
	# TrapData), so damage upgrades and curses reach traps too.
	payload.damage = data.damage * maxf(unit.get_stats().damage, 0.0) * unit.get_stat_multiplier(&"damage")
	payload.damage_type = data.damage_type
	payload._source = weakref(unit)
	if data.effect != null:
		payload.add_on_hit_effect(data.effect)
	var hit: Array[Combatant] = []
	for enemy in targets:
		if unit.combat.deal_damage(enemy, payload) != null:
			hit.append(enemy)
	unit.visual.play_attack()
	var blast := data.area_radius_cells > 0.0
	unit.combat.spawn_effect(VisualEffect.Kind.ERUPTION if blast else VisualEffect.Kind.BURST,
		unit.global_position + Vector2(0, -10), unit.data.placeholder_accent,
		unit.combat.cells_to_pixels(data.area_radius_cells) if blast else 28.0)
	triggered.emit(hit)
	if data.single_use:
		_spent = true
		unit.kill()
	else:
		_rearm_left = data.rearm_interval
