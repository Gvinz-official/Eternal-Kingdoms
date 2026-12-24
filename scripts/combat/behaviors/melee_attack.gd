class_name MeleeAttack
extends AttackBehavior
## Hits an opponent in contact. Enemies hit the defender blocking their way
## (and use [method has_target] to know they must stop walking); defenders
## (summoned spirits) hit the enemy right in front of them.


func _find_target() -> Combatant:
	var unit := get_combatant()
	if unit.get_team() == Combatant.Team.DEFENDERS:
		return unit.combat.find_enemy_target(unit, range_cells)
	return unit.combat.find_blocking_defender(unit, range_cells)


func _perform_attack(target_unit: Combatant) -> void:
	var unit := get_combatant()
	unit.combat.resolve_hit(target_unit, make_payload())
	unit.visual.play_attack()
