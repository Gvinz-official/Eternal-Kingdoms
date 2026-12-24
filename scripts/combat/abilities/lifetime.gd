class_name Lifetime
extends CombatantComponent
## Ends its owner after a fixed time (summoned creatures).

var remaining: float = 10.0


static func create(seconds: float) -> Lifetime:
	var component := Lifetime.new()
	component.name = "Lifetime"
	component.remaining = seconds
	return component


func _physics_process(delta: float) -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_alive():
		return
	remaining -= delta
	if remaining <= 0.0:
		set_physics_process(false)
		unit.kill()
