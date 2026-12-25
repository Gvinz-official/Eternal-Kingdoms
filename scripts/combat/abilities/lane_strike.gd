class_name LaneStrike
extends PulseComponent
## Charges along the owner's lane when an enemy is within reach ahead. The
## timer waits (stays at zero) until there is something to charge.

signal struck(hit: Array[Combatant])

var data: LaneStrikeData


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if not _active or unit == null or unit.combat == null or not unit.is_alive():
		return
	_timer = maxf(_timer - delta, 0.0)
	if _timer > 0.0:
		return
	var targets := get_targets(unit)
	if targets.is_empty():
		return
	_timer = _interval
	_strike(unit, targets)


## Enemies of the owner's lane within reach ahead of it.
func get_targets(unit: Combatant) -> Array[Combatant]:
	var result: Array[Combatant] = []
	var x := unit.combat.lane_x(unit)
	var reach := unit.combat.cells_to_pixels(data.reach_cells)
	for enemy in unit.combat.get_combatants(Combatant.Team.ENEMIES, unit.lane):
		var ex := unit.combat.lane_x(enemy)
		if ex >= x - CombatManager.BODY_RADIUS and ex <= x + reach:
			result.append(enemy)
	return result


func _strike(unit: Combatant, targets: Array[Combatant]) -> void:
	var payload := AttackPayload.new()
	payload.damage = data.damage
	payload.damage_type = data.damage_type
	payload._source = weakref(unit)
	if data.effect != null:
		payload.add_on_hit_effect(data.effect)
	var hit: Array[Combatant] = []
	for enemy in targets:
		var info := unit.combat.deal_damage(enemy, payload)
		if info == null:
			continue
		hit.append(enemy)
		if not info.killed and enemy.has_method(&"knock_back"):
			var push := unit.combat.cells_to_pixels(data.knockback_cells)
			enemy.knock_back(push * (0.25 if enemy is BossController else 1.0))
	unit.visual.play_attack()
	unit.combat.spawn_effect(VisualEffect.Kind.CHARGE, unit.global_position + Vector2(0, -30),
		unit.data.placeholder_accent, unit.combat.cells_to_pixels(data.reach_cells))
	struck.emit(hit)
