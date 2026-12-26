class_name Undying
extends CombatantComponent
## Runtime of UndyingData: absorbs a killing blow down to 1 health, then
## pulls the owner back up to a share of its health.

signal reassembled

var data: UndyingData
var _charges := 0


func configure(_stats: CombatantData) -> void:  # override
	_charges = data.charges


func get_charges() -> int:
	return _charges


func absorb_damage(amount: float) -> float:  # override
	var unit := get_combatant()
	if unit == null or _charges <= 0 or amount < unit.health.current_health:
		return amount
	_charges -= 1
	_reassemble.call_deferred()
	return maxf(unit.health.current_health - 1.0, 0.0)


func _reassemble() -> void:
	var unit := get_combatant()
	if unit == null or not unit.is_alive():
		return
	unit.health.heal(unit.health.max_health * data.revive_health_ratio - unit.health.current_health)
	if unit.combat != null:
		unit.combat.spawn_effect(VisualEffect.Kind.SUMMON, unit.global_position, unit.data.placeholder_accent)
	reassembled.emit()
