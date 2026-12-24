class_name MeleeAttack
extends AttackBehavior
## Hits the defender directly blocking the combatant's way.
## Enemies use [method has_target] to know they must stop walking.


func _find_target() -> Combatant:
	var unit := get_combatant()
	return unit.combat.find_blocking_defender(unit, range_cells)


func _perform_attack(target_unit: Combatant) -> void:
	var unit := get_combatant()
	unit.combat.deal_damage(target_unit, make_payload())
	unit.visual.play_attack()
