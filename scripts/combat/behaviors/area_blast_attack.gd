class_name AreaBlastAttack
extends AttackBehavior
## Strikes every enemy within range in the owner's lane and the lanes around
## it at once (the High Archmage's arcane storm).

## Lanes above and below the owner's lane that are also struck.
@export_range(0, 4) var lane_radius: int = 1
@export var effect_color: Color = Color(0.85, 0.6, 1.0)
## A jet of fire rolling forward along the lane (the Flamethrower) instead of
## a pillar on every target.
@export var flame_jet := false
@export var muzzle_offset: Vector2 = Vector2(30, -34)


func _find_target() -> Combatant:
	var targets := _targets()
	return targets[0] if not targets.is_empty() else null


func _perform_attack(_target_unit: Combatant) -> void:
	var unit := get_combatant()
	var payload := make_payload()
	if flame_jet:
		# FLAME rolls left from its origin; a negative size turns it to the right.
		unit.combat.spawn_effect(VisualEffect.Kind.FLAME, unit.global_position + muzzle_offset, effect_color,
			-unit.combat.cells_to_pixels(range_cells))
	for target in _targets():
		if not flame_jet:
			unit.combat.spawn_effect(VisualEffect.Kind.PILLAR, target.global_position, effect_color)
		unit.combat.resolve_hit(target, payload)
	unit.visual.play_attack()


func _targets() -> Array[Combatant]:
	var unit := get_combatant()
	var combat := unit.combat
	var x := combat.lane_x(unit)
	var reach := combat.cells_to_pixels(range_cells)
	var max_x := minf(x + reach, combat.grid.get_field_size().x + CombatManager.VISIBLE_MARGIN)
	var result: Array[Combatant] = []
	for target in combat.find_in_area(get_target_team(), unit.lane, lane_radius, x + reach * 0.5, reach * 0.5):
		var target_x := combat.lane_x(target)
		if target_x >= x - CombatManager.BODY_RADIUS and target_x <= max_x:
			result.append(target)
	return result
