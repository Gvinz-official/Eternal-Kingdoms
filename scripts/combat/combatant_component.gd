class_name CombatantComponent
extends Node
## Base for behaviour components that live as children of a [Combatant]
## (attacks, resource production, abilities, status effects). The combatant
## configures every component from its data on spawn and stops all of them
## when it dies. Components can also shape attacks and incoming damage
## through the hooks below, so no unit script needs ability-specific code.


func get_combatant() -> Combatant:
	return get_parent() as Combatant


## Reads the values this component needs. Called once by the owner.
func configure(_stats: CombatantData) -> void:
	pass


## Permanently disables the component (the owner died or left the field).
func stop() -> void:
	set_physics_process(false)


## Hook: adjust an attack of the owner before it is launched.
func modify_payload(_payload: AttackPayload) -> void:
	pass


## Hook: absorb part of incoming (already mitigated) damage; returns the rest.
func absorb_damage(amount: float) -> float:
	return amount
