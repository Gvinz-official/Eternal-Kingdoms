class_name Regeneration
extends CombatantComponent
## Heals the owner a little every physics frame while it lives.

var data: RegenerationData


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if unit != null and unit.is_alive():
		unit.health.heal(data.health_per_second * delta)
