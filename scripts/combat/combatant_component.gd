class_name CombatantComponent
extends Node
## Base for behaviour components that live as children of a [Combatant]
## (attacks, resource production, ...). The combatant configures every
## component from its data on spawn and stops all of them when it dies.


func get_combatant() -> Combatant:
	return get_parent() as Combatant


## Reads the values this component needs. Called once by the owner.
func configure(_stats: CombatantData) -> void:
	pass


## Permanently disables the component (the owner died or left the field).
func stop() -> void:
	set_physics_process(false)
